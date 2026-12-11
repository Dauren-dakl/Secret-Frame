import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/language.dart';
import '../../core/game_data.dart';
import '../../core/game_history.dart';

class PlayerProfile extends StatefulWidget {
  const PlayerProfile(this.prefs, {super.key});
  final SharedPreferences prefs;
  @override
  State<PlayerProfile> createState() => _PlayerProfile();
}

class _PlayerProfile extends State<PlayerProfile> {
  late final name =
      TextEditingController(text: widget.prefs.getString('profile.name'));
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final history = GameHistory.read(widget.prefs);
    final formatter = MaterialLocalizations.of(context);
    String date(String iso) {
      final time = DateTime.parse(iso).toLocal();
      return '${formatter.formatMediumDate(time)} · ${formatter.formatTimeOfDay(TimeOfDay.fromDateTime(time))}';
    }

    String characterName(dynamic json) => json is Map<String, dynamic>
        ? Persona.fromJson(json).name
        : tr('Белгісіз');
    return Scaffold(
        appBar: AppBar(title: Text(tr('Профиль'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const CircleAvatar(
              radius: 34, child: Icon(Icons.person_outline, size: 38)),
          const SizedBox(height: 16),
          TextField(
              controller: name,
              maxLength: 50,
              decoration: InputDecoration(labelText: tr('Атың'))),
          FilledButton(
              onPressed: () async {
                await widget.prefs.setString('profile.name', name.text.trim());
                if (context.mounted)
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(tr('Сақталды'))));
              },
              child: Text(tr('Сақтау'))),
          ListTile(
              title: Text(tr('Аяқталған раундтар')),
              trailing: Text('${history.total}')),
          Text(tr('Ойын тарихы'),
              style: Theme.of(context).textTheme.titleLarge),
          if (history.entries.isEmpty)
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                    tr('Алғашқы раундты аяқтағанда нәтиже осында шығады.'))),
          for (final entry in history.entries)
            ExpansionTile(
                title: Text(
                    '${tr(entry['deck'])} · ${tr(entry['win'] ? 'Көпшілік тапты!' : 'Жасырын ойыншы жеңді!')}'),
                subtitle: Text(date(entry['when'])),
                children: [
                  ListTile(
                      title: Text(tr('Өзгеше карточка: {0}', [entry['odd']])),
                      subtitle: Text(
                          "${characterName(entry['a'])} ↔ ${characterName(entry['b'])}"))
                ])
        ]));
  }
}
