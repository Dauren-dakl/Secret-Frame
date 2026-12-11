import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:secret_frame/core/game_data.dart';
import 'package:secret_frame/features/round/round_model.dart';

const p = FramePair('id', 'd', 'A', 'B', 'h', 'c');
const names = ['A', 'B', 'C'];
RoundModel ready() {
  final m = RoundModel(names, p, 0, false);
  for (var i = 0; i < 3; i++) {
    m.reveal();
    m.hide();
    m.advance();
  }
  m.startVote();
  return m;
}

void main() {
  for (final n in [2, 3, 4, 5, 6, 7, 8, 9]) {
    test(
        'player count $n',
        () => expect(RoundModel.validNames(List.generate(n, (i) => 'P$i')),
            n >= 3 && n <= 8));
  }
  test('unique trimmed names',
      () => expect(RoundModel.validNames(['A', ' a ', 'C']), false));
  test('reject empty name',
      () => expect(RoundModel.validNames(['A', ' ', 'C']), false));
  test('cannot advance unseen', () {
    final m = RoundModel(names, p, 1, false)..advance();
    expect(m.cursor, 0);
  });
  test('must hide before handing off', () {
    final m = RoundModel(names, p, 1, false)
      ..reveal()
      ..advance();
    expect(m.cursor, 0);
  });
  for (final flip in [false, true]) {
    test('one distinct card when swap=$flip', () {
      final m = RoundModel(names, p, 1, flip);
      final cards = <String>[];
      for (var i = 0; i < 3; i++) {
        cards.add(m.currentCard);
        m.reveal();
        m.hide();
        m.advance();
      }
      expect(cards[0], cards[2]);
      expect(cards[1], isNot(cards[0]));
      expect(m.phase, Phase.clues);
    });
  }
  test('no self vote', () {
    final m = ready();
    expect(m.vote(0), false);
    expect(m.cursor, 0);
  });
  test('unique plurality', () {
    final m = ready()
      ..vote(1)
      ..vote(0)
      ..vote(0);
    expect(m.majorityWon, true);
  });
  test('three-way tie', () {
    final m = ready()
      ..vote(1)
      ..vote(2)
      ..vote(0);
    expect(m.majorityWon, false);
    expect(m.vote(1), false);
  });
  test('draw without repeat', () {
    final r = ShuffleRounds(Random(42));
    const q = FramePair('q', 'd', 'C', 'D', 'h', 'c');
    expect(r.next([p, q]).id, isNot(r.next([p, q]).id));
  });
}
