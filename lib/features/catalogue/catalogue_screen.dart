import '../../core/language.dart';
import 'package:flutter/material.dart';
import '../../core/game_data.dart';
import '../../core/ui.dart';
import 'catalogue.dart';

class CatalogueScreen extends StatefulWidget {
  const CatalogueScreen(this.repo, {this.pick = false, super.key});
  final CatalogueRepo repo;
  final bool pick;
  @override
  State<CatalogueScreen> createState() => _Catalogue();
}

class _Catalogue extends State<CatalogueScreen> {
  late final model = CatalogueModel(widget.repo)..load();
  @override
  void dispose() {
    model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
      appBar: AppBar(
          title:
              Text(widget.pick ? tr('Кейіпкерді таңда') : tr('Кейіпкерлер'))),
      body: Column(children: [
        Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
                maxLength: 60,
                onChanged: model.type,
                decoration:
                    InputDecoration(labelText: tr('Кейіпкерді іздеу')))),
        Expanded(
            child: ListenableBuilder(
                listenable: model,
                builder: (_, __) => AdaptiveList([
                      if (model.stale)
                        ListTile(
                            title: Text(tr('Офлайн · сақталған каталог')),
                            trailing: TextButton(
                                onPressed:
                                    model.busy ? null : () => model.load(),
                                child: Text(tr('Қайталау')))),
                      if (model.error != null)
                        ListTile(
                            title: Text(model.error?.message ?? ''),
                            trailing: TextButton(
                                onPressed: () =>
                                    model.load(append: model.page > 0),
                                child: Text(tr('Қайталау')))),
                      if (model.busy)
                        const Center(child: CircularProgressIndicator()),
                      if (!model.busy &&
                          model.error == null &&
                          model.items.isEmpty)
                        Text(tr('Сәйкестік жоқ. Басқа есім енгіз.')),
                      for (final p in model.items)
                        Card(
                            child: ListTile(
                                title: Text(p.name),
                                subtitle: Text(p.series),
                                onTap: () async {
                                  final selected = await open<Persona>(
                                      c, PersonScreen(p, pick: widget.pick));
                                  if (selected != null && c.mounted)
                                    Navigator.pop(c, selected);
                                })),
                      if (model.more && !model.busy)
                        OutlinedButton(
                            onPressed: () => model.load(append: true),
                            child: Text(tr('Тағы жүктеу')))
                    ])))
      ]));
}

class PersonScreen extends StatelessWidget {
  const PersonScreen(this.p, {this.pick = false, super.key});
  final Persona p;
  final bool pick;
  @override
  Widget build(BuildContext c) => Scaffold(
      appBar: AppBar(title: Text(p.name)),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Face(p),
        Text(p.name, style: Theme.of(c).textTheme.headlineMedium),
        Text(p.series),
        if (pick)
          FilledButton(
              onPressed: () => Navigator.pop(c, p),
              child: Text(tr('Осы кейіпкер')))
      ]));
}
