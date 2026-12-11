import '../../core/language.dart';
import 'package:flutter/foundation.dart';
import 'dart:developer' as dev;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/api/api.dart';
import '../../core/env.dart';

abstract interface class AccountRepo {
  Future<String> enter(String user, String password, bool register);
  Future<void> logout();
}

class DemoAccount implements AccountRepo {
  @override
  Future<String> enter(String u, String p, bool r) async => 'demo-session';
  @override
  Future<void> logout() async {}
}

class LiveAccount implements AccountRepo {
  LiveAccount(this.api);
  final Api api;
  @override
  Future<String> enter(String u, String p, bool r) async {
    final j = await api.call(
        Uri.parse('${Env.backend}/${r ? 'register' : 'login'}'),
        method: 'POST',
        body: {'name': u, 'password': p});
    if (j is! Map || j['token'] is! String) {
      dev.log('Missing string token', name: 'account.parse');
      throw const DataError();
    }
    return j['token'] as String;
  }

  @override
  Future<void> logout() async {
    await api.call(Uri.parse('${Env.backend}/logout'),
        method: 'POST', authenticated: true);
  }
}

class Session extends ChangeNotifier {
  Session(this.repo, this.api, this.store);
  final AccountRepo repo;
  final Api api;
  final FlutterSecureStorage store;
  String get key => 'session:${Env.fake}:${Env.backend}';
  bool busy = false;
  String? error;
  bool get signed => api.token != null;
  Future<void> restore() async {
    api.token = await store.read(key: key);
    api.onExpired = clear;
  }

  Future<void> enter(String u, String p, bool r) async {
    if (busy) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final t = await repo.enter(u, p, r);
      await store.write(key: key, value: t);
      api.token = t;
    } on ApiError catch (e) {
      error = e is SessionError
          ? tr('Аты немесе құпиясөзі сәйкес емес.')
          : e.message;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> clear() async {
    api.token = null;
    await store.delete(key: key);
    notifyListeners();
  }

  Future<void> exit() async {
    if (busy) return;
    busy = true;
    notifyListeners();
    try {
      await repo.logout();
    } on ApiError catch (e) {
      dev.log('Remote logout unavailable: ${e.runtimeType}',
          name: 'account.session');
    } finally {
      await clear();
      busy = false;
      notifyListeners();
    }
  }
}
