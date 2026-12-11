import 'core/language.dart';
import 'dart:math';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/api/api.dart';
import 'core/env.dart';
import 'core/game_data.dart';
import 'core/ui.dart';
import 'core/frame_style.dart';
import 'features/account/login_screen.dart';
import 'features/account/session.dart';
import 'features/account/profile.dart';
import 'features/catalogue/catalogue.dart';

import 'features/decks/decks.dart';
import 'features/decks/deck_screen.dart';
import 'features/round/round_model.dart';
import 'features/round/round_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final data = await GameData.load();
  final prefs = await SharedPreferences.getInstance();
  await loadLanguage(prefs);
  final api = Api.live();
  final session = Session(Env.fake ? DemoAccount() : LiveAccount(api), api,
      const FlutterSecureStorage());
  await session.restore();
  final catalogue =
      Env.fake ? FakeCatalogue(data.people.values) : JikanCatalogue(api);
  runApp(FrameApp(data, prefs, session, catalogue,
      Env.fake ? LocalDecks(prefs) : HttpDecks(api)));
}

class FrameApp extends StatefulWidget {
  const FrameApp(
      this.data, this.prefs, this.session, this.catalogue, this.decks,
      {super.key});
  final GameData data;
  final SharedPreferences prefs;
  final Session session;
  final CatalogueRepo catalogue;
  final DeckRepo decks;
  @override
  State<FrameApp> createState() => _FrameApp();
}

class _FrameApp extends State<FrameApp> {
  int tab = 0;

  final rounds = ShuffleRounds(Env.fake ? Random(2026) : Random.secure());
  late bool dark = widget.prefs.getBool('dark') ?? false;
  @override
  Widget build(BuildContext c) => ListenableBuilder(
      listenable: Listenable.merge([widget.session, gameLanguage]),
      builder: (_, __) => MaterialApp(
          key: ValueKey(widget.session.signed),
          debugShowCheckedModeBanner: false,
          title: 'Secret Frame',
          locale: Locale(gameLanguage.value),
          supportedLocales: const [Locale('kk'), Locale('ru'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: frameTheme(Brightness.light),
          darkTheme: frameTheme(Brightness.dark),
          builder: (_, child) =>
              FrameBackdrop(child: child ?? const SizedBox.shrink()),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          home: widget.session.signed
              ? Scaffold(
                  body: switch (tab) {
                    0 => Home(widget.data, rounds),
                    1 => DeckTab(
                        widget.decks, widget.data, widget.catalogue, rounds),
                    2 => PlayerProfile(widget.prefs),
                    _ => SettingsPage(dark, (value) async {
                        await widget.prefs.setBool('dark', value);
                        if (mounted) setState(() => dark = value);
                      }, widget.session)
                  },
                  bottomNavigationBar: NavigationBar(
                      selectedIndex: tab,
                      onDestinationSelected: (index) =>
                          setState(() => tab = index),
                      destinations: [
                        for (final item in [
                          ('Басты бет', Icons.sports_esports_outlined),
                          ('Колодалар', Icons.style_outlined),
                          ('Профиль', Icons.person_outline),
                          ('Баптаулар', Icons.settings_outlined)
                        ])
                          NavigationDestination(
                              icon: Icon(item.$2), label: tr(item.$1))
                      ]))
              : LoginScreen(widget.session)));
}

class Home extends StatelessWidget {
  const Home(this.data, this.rounds, {super.key});
  final GameData data;
  final RoundRepository rounds;
  @override
  Widget build(BuildContext c) => Scaffold(
      appBar: AppBar(title: Text(tr('Басты бет'))),
      body: AdaptiveList([
        countsCard(c),
        for (final name in ['Naruto Only', 'Anime Mix'])
          Card(
              child: ListTile(
                  contentPadding: const EdgeInsets.all(18),
                  leading: ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: Image.asset(
                          name == 'Naruto Only'
                              ? 'assets/characters/037.webp'
                              : 'assets/characters/059.webp',
                          width: 48,
                          height: 56,
                          fit: BoxFit.contain)),
                  title: Text(tr(name)),
                  subtitle: Text(tr('{0} жұп · 3–8 ойыншы',
                      [data.pairs.where((p) => p.deck == name).length])),
                  trailing: const Icon(Icons.play_arrow),
                  onTap: () => open(
                      c,
                      SetupScreen(
                          name,
                          data.pairs.where((p) => p.deck == name).toList(),
                          data.people,
                          rounds)))),
      ]));

  Widget countsCard(BuildContext c) => Card(
      child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Row(children: [
            for (final (label, count, icon) in [
              (
                'Колодалар',
                data.pairs.map((p) => p.deck).toSet().length,
                Icons.style_outlined
              ),
              ('Жұптар', data.pairs.length, Icons.link),
              ('Кейіпкерлер', data.people.length, Icons.person_outline),
            ])
              Expanded(
                  child: Column(children: [
                Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    children: [
                      Icon(icon,
                          size: 18, color: Theme.of(c).colorScheme.primary),
                      Text('$count', style: Theme.of(c).textTheme.titleLarge)
                    ]),
                Text(tr(label),
                    textAlign: TextAlign.center,
                    style: Theme.of(c).textTheme.labelMedium)
              ]))
          ])));
}

class SettingsPage extends StatefulWidget {
  const SettingsPage(this.dark, this.change, this.session, {super.key});
  final bool dark;
  final Future<void> Function(bool) change;
  final Session session;
  @override
  State<SettingsPage> createState() => _Settings();
}

class _Settings extends State<SettingsPage> {
  late bool dark = widget.dark;
  @override
  Widget build(BuildContext c) => Scaffold(
      appBar: AppBar(title: Text(tr('Баптаулар'))),
      body: ListView(children: [
        const LanguageMenu(),
        SwitchListTile(
            title: Text(tr('Қараңғы тақырып')),
            value: dark,
            onChanged: (v) async {
              await widget.change(v);
              if (mounted) setState(() => dark = v);
            }),
        ListTile(
            title: Text(tr('Ойын туралы')),
            onTap: () => open(c, const AboutFrame())),
        ListTile(
            title: Text(tr('Аккаунттан шығу')),
            onTap: widget.session.busy
                ? null
                : () async {
                    if (await confirm(c, tr('Аккаунттан шығасың ба?')))
                      await widget.session.exit();
                  })
      ]));
}

class AboutFrame extends StatelessWidget {
  const AboutFrame({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
      appBar: AppBar(title: const Text('Secret Frame')),
      body: ListView(children: [
        FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (_, s) => ListTile(
                title: Text(tr('Нұсқа')),
                subtitle: Text(s.hasData
                    ? '${s.data?.version} (${s.data?.buildNumber})'
                    : '…'))),
        ListTile(
            title: Text(tr('Режим')),
            subtitle: Text(kReleaseMode
                ? 'release'
                : kProfileMode
                    ? 'profile'
                    : 'debug')),
        ListTile(title: Text(tr('Орта')), subtitle: Text(Env.name)),
        ListTile(
            title: Text(tr('Каталог / колодалар')),
            subtitle: Text(Env.fake
                ? tr('Offline · bundled')
                : 'api.jikan.moe · ${Env.backend}')),
        ListTile(
            title: Text(tr('Лицензиялар')),
            onTap: () =>
                showLicensePage(context: c, applicationName: 'Secret Frame'))
      ]));
}
