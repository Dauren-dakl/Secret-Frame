import 'package:flutter/material.dart';
import '../../core/game_data.dart';
import '../../core/language.dart';
import '../../core/ui.dart';
import '../catalogue/catalogue.dart';
import '../catalogue/catalogue_screen.dart';

class CharacterPicker extends StatefulWidget {
  const CharacterPicker(this.title, this.catalogue, this.saved, {super.key});
  final String title;
  final CatalogueRepo catalogue;
  final List<Persona> saved;
  @override
  State<CharacterPicker> createState() => _CharacterPicker();
}

class _CharacterPicker extends State<CharacterPicker> {
  final name = TextEditingController();
  final series = TextEditingController();
  String? error;
  @override
  void dispose() {
    name.dispose();
    series.dispose();
    super.dispose();
  }

  void create() {
    final n = name.text.trim(), s = series.text.trim();
    if (n.isEmpty || s.isEmpty) {
      setState(() => error = tr('Аты мен әлемін енгіз.'));
      return;
    }
    final existing = widget.saved
        .where((p) =>
            p.name.toLowerCase() == n.toLowerCase() &&
            p.series.toLowerCase() == s.toLowerCase())
        .firstOrNull;
    Navigator.pop(
        context,
        existing ??
            Persona('user-${DateTime.now().microsecondsSinceEpoch}', n, s));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text(tr(widget.title))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(tr('Жаңа кейіпкер'),
            style: Theme.of(context).textTheme.titleLarge),
        TextField(
            controller: name,
            maxLength: 70,
            decoration: InputDecoration(labelText: tr('Кейіпкердің аты'))),
        TextField(
            controller: series,
            maxLength: 70,
            decoration: InputDecoration(
                labelText: tr('Аниме немесе әлем'), errorText: error)),
        FilledButton(onPressed: create, child: Text(tr('Кейіпкерді қосу'))),
        OutlinedButton(
            onPressed: () async {
              final p = await open<Persona>(
                  context, CatalogueScreen(widget.catalogue, pick: true));
              if (context.mounted && p != null) Navigator.pop(context, p);
            },
            child: Text(tr('Кейіпкерлер каталогы'))),
        for (final p in widget.saved)
          ListTile(
              title: Text(p.name),
              subtitle: Text(p.series),
              onTap: () => Navigator.pop(context, p))
      ]));
}
