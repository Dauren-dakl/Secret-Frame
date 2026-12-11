import '../../core/language.dart';
import 'package:flutter/material.dart';
import '../../core/game_data.dart';
import '../../core/api/api.dart';
import '../../core/ui.dart';
import '../catalogue/catalogue.dart';
import '../catalogue/catalogue_screen.dart';
import '../round/round_model.dart';
import '../round/round_screen.dart';
import 'decks.dart';
import 'character_picker.dart';

class DeckTab extends StatefulWidget {
  const DeckTab(this.repo, this.data, this.catalogue, this.rounds, {super.key});
  final DeckRepo repo;
  final GameData data;
  final CatalogueRepo catalogue;
  final RoundRepository rounds;
  @override
  State<DeckTab> createState() => _DeckTab();
}

class _DeckTab extends State<DeckTab> {
  late final model = DeckModel(widget.repo, widget.data);

  @override
  void dispose() {
    model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) =>
      DecksScreen(model, widget.catalogue, widget.rounds);
}

class DecksScreen extends StatefulWidget {
  const DecksScreen(this.model, this.catalogue, this.rounds, {super.key});
  final DeckModel model;
  final CatalogueRepo catalogue;
  final RoundRepository rounds;
  @override
  State<DecksScreen> createState() => _DecksScreen();
}

class _DecksScreen extends State<DecksScreen> {
  @override
  void initState() {
    super.initState();
    widget.model.run();
  }

  @override
  Widget build(BuildContext c) {
    final m = widget.model;
    return Scaffold(
        appBar: AppBar(title: Text(tr('Менің колодаларым'))),
        body: ListenableBuilder(
            listenable: m,
            builder: (_, __) => AdaptiveList([
                  OutlinedButton(
                      onPressed: () =>
                          open(c, CatalogueScreen(widget.catalogue)),
                      child: Text(tr('Кейіпкерлер каталогы'))),
                  if (m.busy) const LinearProgressIndicator(),
                  if (m.error != null)
                    ListTile(
                        title: Text(m.error?.message ?? ''),
                        trailing: TextButton(
                            onPressed: () => m.run(),
                            child: Text(tr('Қайталау')))),
                  if (m.items.isEmpty && !m.busy && m.error == null)
                    Text(tr(
                        'Бірінші колодаңа екі кейіпкерден басталатын жұп қос.')),
                  FilledButton(
                      onPressed: m.busy
                          ? null
                          : () => open(c, EditDeck(m, widget.catalogue)),
                      child: Text(tr('Колода жасау'))),
                  for (final d in m.error is OfflineError ? <Deck>[] : m.items)
                    Card(
                        child: ListTile(
                            title: Text(d.title),
                            subtitle:
                                Text(tr('{0} жұп', [m.resolve(d).length])),
                            onTap: () => open(
                                c,
                                DeckDetail(
                                    d.id, m, widget.catalogue, widget.rounds))))
                ])));
  }
}

class DeckDetail extends StatelessWidget {
  const DeckDetail(this.id, this.m, this.catalogue, this.rounds, {super.key});
  final String id;
  final DeckModel m;
  final CatalogueRepo catalogue;
  final RoundRepository rounds;
  @override
  Widget build(BuildContext c) => ListenableBuilder(
      listenable: m,
      builder: (_, __) {
        final d = m.items.where((x) => x.id == id).firstOrNull;
        if (d == null)
          return Scaffold(
              appBar: AppBar(), body: Text(tr('Колода өшірілді. Артқа орал.')));
        final pairs = m.resolve(d), people = m.people(d);
        return Scaffold(
            appBar: AppBar(title: Text(d.title)),
            body: AdaptiveList([
              FilledButton(
                  onPressed: m.busy || pairs.isEmpty
                      ? null
                      : () =>
                          open(c, SetupScreen(d.title, pairs, people, rounds)),
                  child: Text(tr('Ойнау'))),
              OutlinedButton(
                  onPressed: m.busy
                      ? null
                      : () => open(c, EditDeck(m, catalogue, deck: d)),
                  child: Text(tr('Өзгерту'))),
              TextButton(
                  onPressed: m.busy
                      ? null
                      : () async {
                          if (await confirm(c, tr('Колода өшірілсін бе?'))) {
                            final ok = await m.remove(id);
                            if (c.mounted && ok) Navigator.pop(c);
                          }
                        },
                  child: Text(tr('Өшіру'))),
              if (m.error != null) Text(m.error?.message ?? ''),
              for (final p in pairs)
                ListTile(
                    title: Text(
                        '${people[p.a]?.name ?? 'Белгісіз'} ↔ ${people[p.b]?.name ?? 'Белгісіз'}'))
            ]));
      });
}

class EditDeck extends StatefulWidget {
  const EditDeck(this.m, this.catalogue, {this.deck, super.key});
  final DeckModel m;
  final CatalogueRepo catalogue;
  final Deck? deck;
  @override
  State<EditDeck> createState() => _Edit();
}

class _Edit extends State<EditDeck> {
  late final title = TextEditingController(text: widget.deck?.title);
  late final ids = {...?widget.deck?.pairIds};
  late final custom = [...?widget.deck?.custom];
  late final deckId =
      widget.deck?.id ?? DateTime.now().microsecondsSinceEpoch.toString();
  String filter = '';
  String? error;
  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  Future<void> addPair() async {
    final saved = <String, Persona>{};
    for (final pair in [...widget.m.items.expand((d) => d.custom), ...custom]) {
      for (final p in [pair.$1, pair.$2]) {
        if (p.id.startsWith('user-')) saved[p.id] = p;
      }
    }
    final a = await open<Persona>(
        context,
        CharacterPicker(
            'Бірінші кейіпкер', widget.catalogue, saved.values.toList()));
    if (a == null || !mounted) return;
    if (a.id.startsWith('user-')) saved[a.id] = a;
    final b = await open<Persona>(
        context,
        CharacterPicker(
            'Екінші кейіпкер', widget.catalogue, saved.values.toList()));
    if (b == null || !mounted) return;
    if (a.id == b.id ||
        custom.any((v) => {v.$1.id, v.$2.id}.containsAll([a.id, b.id]))) {
      setState(() =>
          error = tr('Екі бөлек кейіпкер таңда. Жұп қайталанбауы керек.'));
      return;
    }
    setState(() {
      custom.add((a, b));
      error = null;
    });
  }

  Future<void> save() async {
    if (title.text.trim().isEmpty || ids.isEmpty && custom.isEmpty) {
      setState(() => error = tr('Атау жазып, кемінде бір жұп таңда.'));
      return;
    }
    final d =
        Deck(deckId, title.text.trim(), ids.toList(), custom: List.of(custom));
    final ok = await widget.m.save(d, create: widget.deck == null);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => error = widget.m.error?.message);
    }
  }

  @override
  Widget build(BuildContext c) {
    final m = widget.m;
    final list = m.data.pairs
        .where((p) =>
            ('${p.a} ${p.b} ${m.data.people[p.a]?.name} ${m.data.people[p.b]?.name}')
                .toLowerCase()
                .contains(filter))
        .toList();
    return Scaffold(
        appBar: AppBar(title: Text(tr('Колода редакторы'))),
        body: ListenableBuilder(
            listenable: m,
            builder: (_, __) => ListView(children: [
                  Padding(
                      padding: const EdgeInsets.all(12),
                      child: TextField(
                          controller: title,
                          enabled: !m.busy,
                          maxLength: 80,
                          decoration: InputDecoration(
                              labelText: tr('Атауы'), errorText: error))),
                  OutlinedButton(
                      onPressed: m.busy ? null : addPair,
                      child: Text(tr('Жұп қосу'))),
                  for (final v in custom)
                    ListTile(
                        title: Text('${v.$1.name} ↔ ${v.$2.name}'),
                        trailing: IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: m.busy
                                ? null
                                : () async {
                                    if (await confirm(c,
                                            tr('Жұпты алып тастайсың ба?')) &&
                                        mounted)
                                      setState(() => custom.remove(v));
                                  })),
                  FilledButton(
                      onPressed: m.busy ? null : save,
                      child: Text(tr(
                          'Сақтау · {0} жұп', [ids.length + custom.length]))),
                  TextField(
                      onChanged: (v) =>
                          setState(() => filter = v.toLowerCase()),
                      decoration: InputDecoration(
                          labelText: tr('Дайын жұптарды іздеу'))),
                  for (final p in list.take(50)) pairOption(p),
                  if (list.length > 50)
                    Text(tr('Қалған жұптарды есім бойынша ізде.'))
                ])));
  }

  Widget pairOption(FramePair p) {
    final m = widget.m;
    return CheckboxListTile(
        title:
            Text('${m.data.people[p.a]?.name} ↔ ${m.data.people[p.b]?.name}'),
        value: ids.contains(p.id),
        onChanged: m.busy
            ? null
            : (yes) => setState(() {
                  if (yes == true) {
                    ids.add(p.id);
                  } else {
                    ids.remove(p.id);
                  }
                }));
  }
}
