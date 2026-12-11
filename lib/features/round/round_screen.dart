import '../../core/language.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/game_history.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/game_data.dart';
import '../../core/ui.dart';
import 'round_model.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen(this.title, this.pairs, this.people, this.repo,
      {super.key});
  final String title;
  final List<FramePair> pairs;
  final Map<String, Persona> people;
  final RoundRepository repo;
  @override
  State<SetupScreen> createState() => _Setup();
}

class _Setup extends State<SetupScreen> {
  final names = TextEditingController();
  String? error;
  @override
  void dispose() {
    names.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text(tr(widget.title))),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Text(tr('3–8 ойыншы. Әр есімді бөлек жолға жаз.')),
        TextField(
            controller: names,
            minLines: 3,
            maxLines: 8,
            decoration: InputDecoration(
                labelText: tr('Ойыншылар'),
                hintText: 'Самира\nДәурен\nАружан',
                errorText: error)),
        FilledButton(
            onPressed: () {
              final n = names.text.trim().split('\n');
              if (!RoundModel.validNames(n)) {
                setState(
                    () => error = tr('3–8 бөлек, қайталанбайтын есім қажет'));
                return;
              }
              final model = widget.repo.draw(n, widget.pairs);
              open(context,
                  PlayScreen(model, widget.people, deckTitle: widget.title));
            },
            child: Text(tr('Раундты бастау')))
      ]));
}

class PlayScreen extends StatefulWidget {
  const PlayScreen(this.model, this.people, {this.deckTitle, super.key});
  final String? deckTitle;
  final RoundModel model;
  final Map<String, Persona> people;
  @override
  State<PlayScreen> createState() => _Play();
}

class _Play extends State<PlayScreen> with WidgetsBindingObserver {
  RoundModel get m => widget.model;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) m.hide();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    m.dispose();
    super.dispose();
  }

  bool confirming = false;
  Future<void> leave() async {
    if (confirming) return;
    if (m.phase == Phase.result) {
      Navigator.of(context).pop();
      return;
    }
    m.hide();
    confirming = true;
    final exit = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
              title: Text(tr('Раундты тоқтатамыз ба?')),
              content: Text(tr('Осы раунд аяқталып, басты бет ашылады.')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialog, false),
                    child: Text(tr('Ойынды жалғастыру'))),
                FilledButton(
                    onPressed: () => Navigator.pop(dialog, true),
                    child: Text(tr('Ойынды тоқтату'))),
              ],
            ));
    confirming = false;
    if (exit == true && mounted)
      Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: false,
      onPopInvokedWithResult: (done, result) {
        if (!done) leave();
      },
      child: Scaffold(
          appBar: AppBar(title: const Text('Secret Frame'), actions: [
            ListenableBuilder(
                listenable: m,
                builder: (_, __) => m.phase == Phase.result
                    ? const SizedBox.shrink()
                    : IconButton(
                        tooltip: tr('Ойынды тоқтату'),
                        icon: const Icon(Icons.stop_circle_outlined),
                        onPressed: leave))
          ]),
          body: ListenableBuilder(
              listenable: m,
              builder: (_, __) => ListView(
                  padding: const EdgeInsets.all(24),
                  children: switch (m.phase) {
                    Phase.handoff => revealView(),
                    Phase.clues => [
                        Text(tr(
                            'Әркім бір ишара айтсын. Есімді, техниканы немесе сыртқы келбетті атамаңдар.')),
                        FilledButton(
                            onPressed: m.startVote,
                            child: Text(tr('Құпия дауыс беру')))
                      ],
                    Phase.vote => voteView(),
                    Phase.result => resultView(),
                  }))));

  List<Widget> voteView() => [
        Text(tr('Телефонды {0} алсын', [m.players[m.cursor]])),
        Text(tr('Өзгеше карточка кімде?')),
        for (var i = 0; i < m.players.length; i++)
          if (i != m.cursor)
            OutlinedButton(
                onPressed: () => castVote(i), child: Text(m.players[i])),
      ];

  Future<void> castVote(int target) async {
    final voter = m.cursor;
    final ok = await confirm(
        context, tr('{0} үшін дауыс бересің бе?', [m.players[target]]));
    if (!ok || !mounted || voter != m.cursor) return;
    if (!m.vote(target) || m.phase != Phase.result) return;

    final prefs = await SharedPreferences.getInstance();
    await GameHistory.record(prefs, {
      'when': DateTime.now().toUtc().toIso8601String(),
      'deck': widget.deckTitle ?? m.pair.deck,
      'odd': m.players[m.odd],
      'win': m.majorityWon,
      'a': widget.people[m.pair.a]?.toJson(),
      'b': widget.people[m.pair.b]?.toJson(),
    });
  }

  List<Widget> resultView() => [
        Text(
            m.majorityWon ? tr('Көпшілік тапты!') : tr('Жасырын ойыншы жеңді!'),
            style: Theme.of(context).textTheme.headlineMedium),
        Text(tr('Өзгеше карточка: {0}', [m.players[m.odd]])),
        Text(tr('Көпшілікте: {0}', [widget.people[m.majorityCard]?.name])),
        Text(tr('Жұп: {0} ↔ {1}',
            [widget.people[m.pair.a]?.name, widget.people[m.pair.b]?.name])),
        const Divider(),
        Text(m.pair.hook),
        Text(m.pair.contrast),
        FilledButton(onPressed: leave, child: Text(tr('Келесі раунд'))),
      ];

  List<Widget> revealView() {
    final p = widget.people[m.currentCard];
    return [
      Text(tr('Телефонды {0} алсын', [m.players[m.cursor]]),
          style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 24),
      Semantics(
          label: tr('Карточканы басып ұстап тұр'),
          child: Listener(
              onPointerDown: (_) {
                m.reveal();
                HapticFeedback.selectionClick();
              },
              onPointerUp: (_) => m.hide(),
              onPointerCancel: (_) => m.hide(),
              child: Card(
                  child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 20),
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: m.shown && p != null
                              ? [
                                  Face(p),
                                  const SizedBox(height: 8),
                                  Text(p.name,
                                      textAlign: TextAlign.center,
                                      softWrap: true,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium),
                                  const SizedBox(height: 4),
                                  Text(p.series,
                                      textAlign: TextAlign.center,
                                      softWrap: true)
                                ]
                              : [
                                  const SizedBox(height: 44),
                                  const Icon(Icons.fingerprint, size: 60),
                                  Text(tr('Карточканы басып ұстап тұр'),
                                      textAlign: TextAlign.center),
                                  const SizedBox(height: 44)
                                ]))))),
      FilledButton(
          onPressed: m.seen && !m.shown ? m.advance : null,
          child: Text(tr('Көрдім · телефонды беру')))
    ];
  }
}
