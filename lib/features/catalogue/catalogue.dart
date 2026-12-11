import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/api/api.dart';
import '../../core/game_data.dart';

class PageResult {
  const PageResult(this.items, this.more, {this.stale = false});
  final List<Persona> items;
  final bool more, stale;
}

abstract interface class CatalogueRepo {
  Future<PageResult> search(String query, int page);
}

class FakeCatalogue implements CatalogueRepo {
  FakeCatalogue(this.people);
  final Iterable<Persona> people;
  @override
  Future<PageResult> search(String query, int page) async {
    final hits = people
        .where((p) => ('${p.name} ${p.series}')
            .toLowerCase()
            .contains(query.toLowerCase()))
        .toList();
    return PageResult(
        hits.skip((page - 1) * 20).take(20).toList(), page * 20 < hits.length);
  }
}

class JikanCatalogue implements CatalogueRepo {
  JikanCatalogue(this.api,
      {this.cacheDirectory = getApplicationSupportDirectory});
  final Api api;
  final Future<Directory> Function() cacheDirectory;
  @override
  Future<PageResult> search(String query, int page) async {
    final dir = await cacheDirectory();
    final k =
        base64Url.encode(utf8.encode('${query.trim().toLowerCase()}|$page'));
    final f = File('${dir.path}/jikan-$k.json');
    try {
      final j = await api.call(Uri.https('api.jikan.moe', '/v4/characters',
          {'q': query, 'page': '$page', 'limit': '20'}));
      final rows = (j['data'] as List)
          .map((x) => Persona(
              'mal:${x['mal_id'] as int}', x['name'] as String, 'Jikan',
              image: x['images']?['jpg']?['image_url'] as String?))
          .toList();
      final more = j['pagination']['has_next_page'] as bool;
      final tmp =
          File('${f.path}.${DateTime.now().microsecondsSinceEpoch}.tmp');
      try {
        await tmp.writeAsString(jsonEncode({
          'items': rows.map((p) => p.toJson()).toList(),
          'more': more,
          'time': DateTime.now().toUtc().toIso8601String()
        }));
        await tmp.rename(f.path);
      } on FileSystemException catch (e) {
        dev.log('Catalogue cache write: $e', name: 'catalogue.cache');
      }
      return PageResult(rows, more);
    } on OfflineError {
      if (!await f.exists()) rethrow;
      try {
        final j = jsonDecode(await f.readAsString());
        return PageResult(
            (j['items'] as List).cast<Json>().map(Persona.fromJson).toList(),
            j['more'] as bool,
            stale: true);
      } on Object catch (e) {
        dev.log('cache fields: $e', name: 'catalogue.cache');
        throw const OfflineError();
      }
    } on TypeError catch (e) {
      dev.log('Jikan data / pagination: $e', name: 'catalogue.parse');
      throw const DataError();
    }
  }
}

class CatalogueModel extends ChangeNotifier {
  CatalogueModel(this.repo);
  final CatalogueRepo repo;
  String query = '';
  int page = 0, _ticket = 0;
  Timer? _timer;
  bool busy = false, more = false, stale = false;
  ApiError? error;
  List<Persona> items = [];
  void type(String value) {
    query = value;
    _ticket++;
    _timer?.cancel();
    items = [];
    page = 0;
    more = false;
    stale = false;
    error = null;
    busy = true;
    notifyListeners();
    _timer = Timer(const Duration(milliseconds: 400), () => load());
  }

  Future<void> load({bool append = false}) async {
    final t = ++_ticket;
    final next = append ? page + 1 : 1;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final res = await repo.search(query, next);
      if (t != _ticket) return;
      items = append ? [...items, ...res.items] : res.items;
      page = next;
      more = res.more;
      stale = res.stale || (append && stale);
    } on ApiError catch (e) {
      if (t == _ticket) error = e;
    } finally {
      if (t == _ticket) {
        busy = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _ticket++;
    _timer?.cancel();
    super.dispose();
  }
}
