import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:secret_frame/core/api/api.dart';
import 'package:secret_frame/core/game_data.dart';
import 'package:secret_frame/core/game_history.dart';
import 'package:secret_frame/features/account/profile.dart';
import 'package:secret_frame/features/account/session.dart';
import 'package:secret_frame/features/catalogue/catalogue.dart';
import 'package:secret_frame/features/catalogue/catalogue_screen.dart';
import 'package:secret_frame/features/decks/decks.dart';
import 'package:secret_frame/features/decks/deck_screen.dart';
import 'package:secret_frame/main.dart';
import 'package:secret_frame/features/round/round_model.dart';
import 'package:secret_frame/features/round/round_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first = Persona('a', 'Haku', 'Naruto');
const second = Persona('b', 'Kimimaro', 'Naruto');
const pair = FramePair('p001', 'Demo', 'a', 'b', 'Hook', 'Contrast');
const people = {'a': first, 'b': second};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('auth restores a token, clears it on 401 and clears it on logout',
      () async {
    FlutterSecureStorage.setMockInitialValues({});
    const store = FlutterSecureStorage();
    final api = Api(MockClient((_) async => http.Response('', 401)));
    final account = Session(DemoAccount(), api, store);
    addTearDown(account.dispose);
    await account.restore();
    await account.enter('', '', false);
    expect(account.signed, isTrue);

    final restored = Session(DemoAccount(), api, store);
    addTearDown(restored.dispose);
    await restored.restore();
    expect(restored.signed, isTrue);
    await expectLater(
      api.call(Uri.https('backend.invalid', '/decks'), authenticated: true),
      throwsA(isA<SessionError>()),
    );
    expect(restored.signed, isFalse);
    expect(await store.read(key: restored.key), isNull);
    await restored.enter('', '', false);
    await restored.exit();
    expect(restored.signed, isFalse);
    expect(await store.read(key: restored.key), isNull);
  });

  test(
      'Jikan uses server query and paging, reads stale disk data, then recovers',
      () async {
    final cache = await Directory.systemTemp.createTemp('frame-test-');
    addTearDown(() => cache.delete(recursive: true));
    var online = true;
    final client = MockClient((request) async {
      expect(request.url.path, '/v4/characters');
      expect(request.url.queryParameters['q'], 'Kakashi');
      expect(request.url.queryParameters['page'], '2');
      if (!online) throw const SocketException('offline');
      return http.Response(
          '{"data":[{"mal_id":85,"name":"Kakashi Hatake"}],'
          '"pagination":{"has_next_page":false}}',
          200);
    });
    final repo = JikanCatalogue(Api(client), cacheDirectory: () async => cache);
    expect((await repo.search('Kakashi', 2)).stale, isFalse);
    online = false;
    final stale = await repo.search('Kakashi', 2);
    expect(stale.stale, isTrue);
    expect(stale.items.single.name, 'Kakashi Hatake');
    online = true;
    expect((await repo.search('Kakashi', 2)).stale, isFalse);
  });

  testWidgets('catalogue shows 503 and Retry restores results', (tester) async {
    final repo = RetryCatalogue();
    await tester.pumpWidget(MaterialApp(home: CatalogueScreen(repo)));
    await tester.pumpAndSettle();
    expect(find.textContaining('503'), findsOneWidget);
    await tester.tap(find.text('Қайталау'));
    await tester.pumpAndSettle();
    expect(find.text('Haku'), findsOneWidget);
  });

  testWidgets('obsolete search and disposal do not update listeners',
      (tester) async {
    final repo = PendingCatalogue();
    final model = CatalogueModel(repo);
    var updates = 0;
    model.addListener(() => updates++);
    final firstSearch = model.load();
    model.type('Haku');
    await tester.pump(const Duration(milliseconds: 400));
    expect(repo.requests.length, 2);
    repo.requests[1].complete(const PageResult([first], false));
    await tester.pump();
    repo.requests[0].complete(const PageResult([second], false));
    await firstSearch;
    expect(model.items, [first]);
    final lastSearch = model.load();
    model.dispose();
    final before = updates;
    repo.requests.last.complete(const PageResult([], false));
    await lastSearch;
    expect(updates, before);
  });

  test('decks stay consistent after a successful mutation and survive a reload',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalDecks(prefs);
    final model = DeckModel(repo, GameData(people, [pair]));
    addTearDown(model.dispose);
    await model.run();
    expect(
        await model.save(Deck('test', 'New', ['p001']), create: true), isTrue);
    expect(await model.save(Deck('test', 'Renamed', ['p001']), create: false),
        isTrue);
    final restored = await LocalDecks(prefs).list();
    expect(restored.single.title, 'Renamed');
    expect(model.resolve(restored.single).single.a, 'a');
    expect(await model.remove('test'), isTrue);
    expect(await repo.list(), isEmpty);
  });

  testWidgets('offline deck list shows its error and restores on Retry',
      (tester) async {
    final repo = OfflineDecks();
    final model = DeckModel(repo, GameData(people, [pair]));
    addTearDown(model.dispose);
    await tester.pumpWidget(MaterialApp(
      home: DecksScreen(
          model, FakeCatalogue(people.values), ShuffleRounds(Random(1))),
    ));
    await tester.pumpAndSettle();
    expect(find.text(const OfflineError().message), findsOneWidget);
    expect(find.text('Saved deck'), findsNothing);
    repo.online = true;
    await tester.tap(find.text('Қайталау'));
    await tester.pumpAndSettle();
    expect(find.text('Saved deck'), findsOneWidget);
    expect(find.text(const OfflineError().message), findsNothing);
  });

  testWidgets('catalogue and deck lists switch to two columns at 600 px',
      (tester) async {
    final model =
        DeckModel(OfflineDecks()..online = true, GameData(people, [pair]));
    addTearDown(model.dispose);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    final catalogue = FakeCatalogue(people.values);
    for (final (Widget screen, String label) in [
      (CatalogueScreen(catalogue), 'Haku'),
      (DecksScreen(model, catalogue, ShuffleRounds(Random(1))), 'Saved deck'),
    ]) {
      tester.view.physicalSize = const Size(599, 800);
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pumpAndSettle();
      final tile = find.widgetWithText(ListTile, label);
      final narrow = tester.getSize(tile).width;
      tester.view.physicalSize = const Size(600, 800);
      await tester.pumpAndSettle();
      expect(narrow, greaterThan(500));
      expect(tester.getSize(tile).width, lessThan(300));
    }
  });

  testWidgets('four tabs stay reachable with large text on a compact phone',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final session = Session(DemoAccount(), Api(MockClient((_) async {
      throw StateError('Offline demo must not use HTTP');
    })), const FlutterSecureStorage());
    addTearDown(session.dispose);
    await session.restore();
    await session.enter('', '', false);
    final data = GameData(people, [pair]);
    await tester.pumpWidget(FrameApp(data, prefs, session,
        FakeCatalogue(data.people.values), LocalDecks(prefs)));
    await tester.pumpAndSettle();

    final destinations = find.byType(NavigationDestination);
    expect(destinations, findsNWidgets(4));
    for (var i = 0; i < 4; i++) {
      await tester.tap(destinations.at(i));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  test('repeatable role rotation covers every player without adjacent repeats',
      () {
    const names = ['Dauren', 'Samira', 'Instructor'];
    final one = ShuffleRounds(Random(2026));
    final two = ShuffleRounds(Random(2026));
    final draws = List.generate(9, (_) => one.draw(names, [pair]).odd);
    expect(draws, List.generate(9, (_) => two.draw(names, [pair]).odd));
    for (var turn = 0; turn < draws.length; turn++) {
      if (turn > 0) expect(draws[turn], isNot(draws[turn - 1]));
      if (turn % 3 == 0)
        expect(draws.sublist(turn, turn + 3).toSet().length, 3);
    }
  });

  testWidgets('a finished round adds one expandable history entry',
      (tester) async {
    SharedPreferences.setMockInitialValues({'profile.rounds': 4});
    final prefs = await SharedPreferences.getInstance();
    final model = RoundModel(['Dauren', 'Samira', 'Teacher'], pair, 1, false);
    for (var i = 0; i < 3; i++) {
      model.reveal();
      model.hide();
      model.advance();
    }
    model.startVote();
    await tester.pumpWidget(MaterialApp(home: PlayScreen(model, people)));
    for (final name in ['Samira', 'Teacher', 'Samira']) {
      await tester.tap(find.widgetWithText(OutlinedButton, name));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Растау'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Көпшілік тапты!'), findsOneWidget);
    expect(GameHistory.read(prefs).total, 5);
    expect(GameHistory.read(prefs).entries.single['odd'], 'Samira');

    await tester.pumpWidget(MaterialApp(home: PlayerProfile(prefs)));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Demo'));
    await tester.pumpAndSettle();
    expect(find.text('Haku ↔ Kimimaro'), findsOneWidget);
  });
}

class RetryCatalogue implements CatalogueRepo {
  var firstCall = true;

  @override
  Future<PageResult> search(String query, int page) async {
    if (firstCall) {
      firstCall = false;
      throw const ServerError(503);
    }
    return const PageResult([first], false);
  }
}

class PendingCatalogue implements CatalogueRepo {
  final requests = <Completer<PageResult>>[];

  @override
  Future<PageResult> search(String query, int page) {
    final request = Completer<PageResult>();
    requests.add(request);
    return request.future;
  }
}

class OfflineDecks implements DeckRepo {
  bool online = false;

  @override
  Future<List<Deck>> list() async {
    if (!online) throw const OfflineError();
    return [
      Deck('saved', 'Saved deck', ['p001'])
    ];
  }

  @override
  Future<void> save(Deck deck, bool create) async {}

  @override
  Future<void> remove(String id) async {}
}
