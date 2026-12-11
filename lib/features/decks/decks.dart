import '../../core/language.dart';
import 'dart:convert';
import 'dart:developer' as dev;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api/api.dart';
import '../../core/env.dart';
import '../../core/game_data.dart';

class Deck {
  Deck(this.id, this.title, this.pairIds, {this.custom = const []});
  final String id, title;
  final List<String> pairIds;
  final List<(Persona, Persona)> custom;
  Json toJson() => {
        'id': id,
        'title': title,
        'pairs': pairIds,
        'custom': custom.map((p) => [p.$1.toJson(), p.$2.toJson()]).toList()
      };
  factory Deck.fromJson(Json j) => Deck(j['id'] as String, j['title'] as String,
      (j['pairs'] as List).cast<String>(),
      custom: ((j['custom'] ?? []) as List)
          .map((x) =>
              (Persona.fromJson(x[0] as Json), Persona.fromJson(x[1] as Json)))
          .toList());
}

abstract interface class DeckRepo {
  Future<List<Deck>> list();
  Future<void> save(Deck d, bool create);
  Future<void> remove(String id);
}

class LocalDecks implements DeckRepo {
  LocalDecks(this.prefs);
  final SharedPreferences prefs;
  @override
  Future<List<Deck>> list() async =>
      (jsonDecode(prefs.getString('demo.decks') ?? '[]') as List)
          .cast<Json>()
          .map(Deck.fromJson)
          .toList();
  Future<void> _write(List<Deck> ds) async {
    await prefs.setString(
        'demo.decks', jsonEncode(ds.map((d) => d.toJson()).toList()));
  }

  @override
  Future<void> save(Deck d, bool create) async {
    final ds = await list();
    ds.removeWhere((x) => x.id == d.id);
    await _write([...ds, d]);
  }

  @override
  Future<void> remove(String id) async {
    final ds = await list();
    ds.removeWhere((d) => d.id == id);
    await _write(ds);
  }
}

class HttpDecks implements DeckRepo {
  HttpDecks(this.api);
  final Api api;
  Uri uri([String? id]) => Uri.parse(
      '${Env.backend}/decks${id == null ? '' : '/${Uri.encodeComponent(id)}'}');
  @override
  Future<List<Deck>> list() async {
    final j = await api.call(uri(), authenticated: true);
    try {
      return (j as List).cast<Json>().map(Deck.fromJson).toList();
    } on TypeError catch (e) {
      dev.log('decks fields: $e', name: 'decks.parse');
      throw const DataError();
    }
  }

  @override
  Future<void> save(Deck d, bool create) async {
    await api.call(create ? uri() : uri(d.id),
        method: create ? 'POST' : 'PUT', body: d.toJson(), authenticated: true);
  }

  @override
  Future<void> remove(String id) async {
    await api.call(uri(id), method: 'DELETE', authenticated: true);
  }
}

class DeckModel extends ChangeNotifier {
  DeckModel(this.repo, this.data);
  final DeckRepo repo;
  final GameData data;
  List<Deck> items = [];
  bool busy = false;
  ApiError? error;
  List<FramePair> resolve(Deck d) {
    final ids = d.pairIds.toSet();
    return [
      ...data.pairs.where((p) => ids.contains(p.id)),
      for (final (i, c) in d.custom.indexed)
        FramePair('${d.id}-$i', d.title, c.$1.id, c.$2.id, tr('Авторлық жұп'),
            '${c.$1.name} ↔ ${c.$2.name}')
    ];
  }

  Map<String, Persona> people(Deck d) => {
        ...data.people,
        for (final p in d.custom) p.$1.id: p.$1,
        for (final p in d.custom) p.$2.id: p.$2
      };
  bool _disposed = false;

  Future<bool> run() => _request(() async {
        items = await repo.list();
      });

  Future<bool> save(Deck deck, {required bool create}) => _request(() async {
        await repo.save(deck, create);
        final index = items.indexWhere((item) => item.id == deck.id);
        if (index < 0) {
          items = [...items, deck];
        } else {
          items = [...items]..[index] = deck;
        }
      });

  Future<bool> remove(String id) => _request(() async {
        await repo.remove(id);
        items = items.where((item) => item.id != id).toList();
      });

  Future<bool> _request(Future<void> Function() action) async {
    if (busy || _disposed) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return !_disposed;
    } on ApiError catch (e) {
      error = e;
      return false;
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
