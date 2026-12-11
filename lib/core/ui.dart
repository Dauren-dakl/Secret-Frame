import 'language.dart';
import 'package:flutter/material.dart';
import 'game_data.dart';

Future<bool> confirm(BuildContext context, String title) async =>
    await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(title: Text(title), actions: [
              TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: Text(tr('Болдырмау'))),
              FilledButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: Text(tr('Растау')))
            ])) ??
    false;
Future<T?> open<T>(BuildContext c, Widget page) =>
    Navigator.push<T>(c, MaterialPageRoute(builder: (_) => page));

class Face extends StatelessWidget {
  const Face(this.person, {super.key});
  final Persona person;
  @override
  Widget build(BuildContext context) {
    final url = person.image;
    final fallback = Center(
        child: Icon(Icons.person_outline,
            size: 72, color: Theme.of(context).colorScheme.primary));
    return SizedBox(
        height: 200,
        child: url == null
            ? fallback
            : url.startsWith('assets/characters/')
                ? Image.asset(url,
                    fit: BoxFit.contain, errorBuilder: (_, e, s) => fallback)
                : Image.network(url,
                    fit: BoxFit.contain, errorBuilder: (_, e, s) => fallback));
  }
}

class AdaptiveList extends StatelessWidget {
  const AdaptiveList(this.children, {super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (_, box) => SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Wrap(spacing: 12, runSpacing: 12, children: [
            for (final w in children)
              SizedBox(
                  width: box.maxWidth >= 600
                      ? (box.maxWidth - 44) / 2
                      : box.maxWidth - 32,
                  child: w)
          ])));
}
