import 'dart:math';
import 'package:flutter/foundation.dart';
import '../../core/game_data.dart';

abstract interface class RoundRepository {
  FramePair next(List<FramePair> pairs);
  int nextOdd(List<String> names);
  RoundModel draw(List<String> names, List<FramePair> pairs);
}

class ShuffleRounds implements RoundRepository {
  ShuffleRounds(this.random);
  List<String> _roster = [];
  final Set<String> _assigned = {};
  String? _previous;

  @override
  int nextOdd(List<String> names) {
    final ids = names.map((name) => name.trim().toLowerCase()).toList();
    final roster = [...ids]..sort();
    if (!listEquals(roster, _roster)) {
      _roster = roster;
      _assigned.clear();
      _previous = null;
    }
    if (_assigned.length == ids.length) _assigned.clear();
    final eligible =
        ids.where((id) => !_assigned.contains(id) && id != _previous).toList();
    final chosen = eligible[random.nextInt(eligible.length)];
    _assigned.add(chosen);
    _previous = chosen;
    return ids.indexOf(chosen);
  }

  @override
  RoundModel draw(List<String> names, List<FramePair> pairs) {
    if (!RoundModel.validNames(names))
      throw ArgumentError('3–8 unique names required');
    return RoundModel.draw(names, next(pairs), random, odd: nextOdd(names));
  }

  final Random random;
  final List<String> _seen = [];
  @override
  FramePair next(List<FramePair> pairs) {
    if (pairs.isEmpty) throw StateError('No eligible pairs');
    var rest = pairs.where((p) => !_seen.contains(p.id)).toList();
    if (rest.isEmpty) {
      _seen.removeWhere((id) => pairs.any((p) => p.id == id));
      rest = pairs;
    }
    final p = rest[random.nextInt(rest.length)];
    _seen.add(p.id);
    return p;
  }
}

enum Phase { handoff, clues, vote, result }

class RoundModel extends ChangeNotifier {
  RoundModel(this.players, this.pair, this.odd, this.flip);
  factory RoundModel.draw(List<String> names, FramePair pair, Random rng,
      {required int odd}) {
    if (!validNames(names)) throw ArgumentError('3–8 unique names required');
    return RoundModel(List.unmodifiable(names.map((n) => n.trim())), pair, odd,
        rng.nextBool());
  }
  static bool validNames(List<String> n) =>
      n.length >= 3 &&
      n.length <= 8 &&
      n.every((s) => s.trim().isNotEmpty) &&
      n.map((s) => s.trim().toLowerCase()).toSet().length == n.length;
  final List<String> players;
  final FramePair pair;
  final int odd;
  final bool flip;
  Phase phase = Phase.handoff;
  int cursor = 0;
  bool shown = false, seen = false;
  final List<int> _ballots = [];
  String get currentCard => (cursor == odd) ^ flip ? pair.b : pair.a;
  String get majorityCard => flip ? pair.b : pair.a;
  void reveal() {
    if (phase != Phase.handoff) return;
    shown = true;
    seen = true;
    notifyListeners();
  }

  void hide() {
    if (!shown) return;
    shown = false;
    notifyListeners();
  }

  void advance() {
    if (!seen || shown || phase != Phase.handoff) return;
    seen = false;
    if (++cursor == players.length) {
      cursor = 0;
      phase = Phase.clues;
    }
    notifyListeners();
  }

  void startVote() {
    if (phase != Phase.clues) return;
    phase = Phase.vote;
    notifyListeners();
  }

  bool vote(int target) {
    if (phase != Phase.vote ||
        target < 0 ||
        target >= players.length ||
        target == cursor) return false;
    _ballots.add(target);
    if (++cursor == players.length) {
      phase = Phase.result;
      cursor = 0;
    }
    notifyListeners();
    return true;
  }

  List<int> get counts => List.generate(
      players.length, (i) => _ballots.where((v) => v == i).length);
  bool get majorityWon {
    if (phase != Phase.result) return false;
    final tally = counts;
    final best = tally.reduce(max);
    return tally[odd] == best && tally.where((v) => v == best).length == 1;
  }
}
