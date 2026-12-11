import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:secret_frame/core/game_data.dart';
import 'package:secret_frame/features/catalogue/catalogue.dart';
import 'package:secret_frame/features/decks/decks.dart';
import 'package:secret_frame/features/decks/deck_screen.dart';
import 'package:secret_frame/features/round/round_model.dart';

void main() {
  testWidgets(
      'two original characters survive saving and can be dealt in a round',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalDecks(await SharedPreferences.getInstance());
    final model = DeckModel(store, GameData({}, []));
    await t.pumpWidget(MaterialApp(
        home: DecksScreen(model, FakeCatalogue([]), ShuffleRounds(Random(1)))));
    await t.pumpAndSettle();
    await t.tap(find.text('Колода жасау'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'My stories');
    await t.tap(find.text('Жұп қосу'));
    await t.pumpAndSettle();
    for (final name in ['Ari', 'Aru']) {
      await t.enterText(find.byType(TextField).at(0), name);
      await t.enterText(find.byType(TextField).at(1), 'My universe');
      await t.tap(find.text('Кейіпкерді қосу'));
      await t.pumpAndSettle();
    }
    await t.tap(find.text('Сақтау · 1 жұп'));
    await t.pumpAndSettle();
    final deck = (await store.list()).single;
    final pair = model.resolve(deck).single;
    expect(deck.title, 'My stories');
    expect(model.people(deck)[pair.a]?.name, 'Ari');
    expect(model.people(deck)[pair.b]?.name, 'Aru');
    expect(pair.a, isNot(pair.b));
  });
}
