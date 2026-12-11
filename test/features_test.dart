import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:secret_frame/core/api/api.dart';
import 'package:secret_frame/core/game_data.dart';
import 'package:secret_frame/features/catalogue/catalogue.dart';
import 'package:secret_frame/features/catalogue/catalogue_screen.dart';
import 'package:secret_frame/features/decks/decks.dart';
import 'package:secret_frame/features/decks/deck_screen.dart';
import 'package:secret_frame/features/account/session.dart';
import 'package:secret_frame/features/account/login_screen.dart';
import 'package:secret_frame/features/round/round_model.dart';
import 'package:secret_frame/features/round/round_screen.dart';
import 'dart:math';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const a = Persona('a', 'Макима', 'Chainsaw Man'),
      b = Persona('b', 'Юмеко', 'Kakegurui');
  final data = GameData(
      {'a': a, 'b': b}, [const FramePair('p001', 'Mix', 'a', 'b', 'h', 'c')]);
  test('bundled catalogue has 250 unique unordered pairs', () async {
    final d = await GameData.load();
    expect(d.pairs.length, 250);
    expect(
        d.pairs.map((p) => ([p.a, p.b]..sort()).join('|')).toSet().length, 250);
  });
  testWidgets('catalogue opens character details', (t) async {
    await t
        .pumpWidget(MaterialApp(home: CatalogueScreen(FakeCatalogue([a, b]))));
    await t.pumpAndSettle();
    await t.tap(find.text('Макима'));
    await t.pumpAndSettle();
    expect(find.byType(PersonScreen), findsOneWidget);
  });
  testWidgets('private reveal hides before next player', (t) async {
    final m = RoundModel(['One', 'Two', 'Three'], data.pairs.first, 1, false);
    await t.pumpWidget(MaterialApp(home: PlayScreen(m, data.people)));
    expect(find.text(a.name), findsNothing);
    final g = await t.startGesture(t.getCenter(find.byIcon(Icons.fingerprint)));
    await t.pump();
    expect(find.text(a.name), findsOneWidget);
    await g.up();
    await t.pump();
    expect(find.text(a.name), findsNothing);
  });
  testWidgets('empty deck list offers creation', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final m = DeckModel(LocalDecks(prefs), data);
    await t.pumpWidget(MaterialApp(
        home: DecksScreen(m, FakeCatalogue([a, b]), ShuffleRounds(Random(1)))));
    await t.pumpAndSettle();
    expect(find.text('Колода жасау'), findsOneWidget);
  });
  testWidgets('demo sign-in unlocks account gate', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final s = Session(
        DemoAccount(), Api(http.Client()), const FlutterSecureStorage());
    await s.restore();
    await t.pumpWidget(MaterialApp(
        home: ListenableBuilder(
            listenable: s,
            builder: (_, __) =>
                s.signed ? const Text('Open') : LoginScreen(s))));
    await t.tap(find.text('Офлайн ойынды ашу'));
    await t.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    await s.clear();
    await t.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });
  test('deck joins catalogue and custom resource', () async {
    SharedPreferences.setMockInitialValues({});
    final m =
        DeckModel(LocalDecks(await SharedPreferences.getInstance()), data);
    final d = Deck('1', 'Mine', ['p001'], custom: [(b, a)]);
    expect(m.resolve(d).length, 2);
    expect(m.people(d)[m.resolve(d).last.a]?.name, b.name);
  });
}
