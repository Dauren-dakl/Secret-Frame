import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class GameHistory {
  static const _key = 'profile.history.v1';
  GameHistory(this.total, this.entries);
  final int total;
  final List<Map<String, dynamic>> entries;

  static GameHistory read(SharedPreferences prefs) {
    final stored = prefs.getString(_key);
    if (stored == null)
      return GameHistory(prefs.getInt('profile.rounds') ?? 0, []);
    final data = jsonDecode(stored) as Map<String, dynamic>;
    return GameHistory(data['total'] as int,
        (data['entries'] as List).cast<Map<String, dynamic>>());
  }

  static Future<void> record(
      SharedPreferences prefs, Map<String, dynamic> round) async {
    final history = read(prefs);
    await prefs.setString(
        _key,
        jsonEncode({
          'total': history.total + 1,
          'entries': [round, ...history.entries]
        }));
  }
}
