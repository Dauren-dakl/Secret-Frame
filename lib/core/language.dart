import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const languageNames = {'kk': 'Қазақша', 'ru': 'Русский', 'en': 'English'};
final gameLanguage = ValueNotifier<String>('kk');
Map<String, dynamic> _strings = {};
Future<void> loadLanguage(SharedPreferences prefs) async {
  _strings = jsonDecode(await rootBundle.loadString('assets/languages.json'))
      as Map<String, dynamic>;
  final saved = prefs.getString('language');
  gameLanguage.value =
      saved != null && languageNames.containsKey(saved) ? saved : 'kk';
}

String tr(String key, [List<Object?> args = const []]) {
  final row = _strings[key];
  final lang = gameLanguage.value;
  final text =
      lang == 'kk' || row == null ? key : row[lang == 'ru' ? 0 : 1] as String;
  return text.replaceAllMapped(RegExp(r'\{(\d+)\}'), (match) {
    final index = int.tryParse(match.group(1) ?? '');
    return index != null && index < args.length
        ? '${args[index]}'
        : match.group(0) ?? '';
  });
}

class LanguageMenu extends StatelessWidget {
  const LanguageMenu({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
      valueListenable: gameLanguage,
      builder: (_, current, __) => ListTile(
          leading: const Icon(Icons.language),
          title: Text(tr('Тіл')),
          trailing: DropdownButton<String>(
              value: current,
              items: [
                for (final entry in languageNames.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value))
              ],
              onChanged: (value) async {
                if (value == null) return;
                gameLanguage.value = value;
                await (await SharedPreferences.getInstance())
                    .setString('language', value);
              })));
}
