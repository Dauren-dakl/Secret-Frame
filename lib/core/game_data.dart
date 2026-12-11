import 'dart:convert';
import 'language.dart';
import 'package:flutter/services.dart';

typedef Json = Map<String, dynamic>;

class Persona {
  const Persona(this.id, this._name, this._series, {this.image});
  factory Persona.fromJson(Json j) =>
      Persona(j['id'] as String, j['name'] as String, j['series'] as String,
          image: j['image'] as String?);
  final String id, _name, _series;
  String get name => id.startsWith('user-') ? _name : tr(_name);
  String get series => id.startsWith('user-') ? _series : tr(_series);
  final String? image;
  Json toJson() => {
        'id': id,
        'name': _name,
        'series': _series,
        if (image != null) 'image': image
      };
}

class FramePair {
  const FramePair(
      this.id, this.deck, this.a, this.b, this._hook, this._contrast);
  factory FramePair.fromJson(Json j) => FramePair(
      j['id'] as String,
      j['deck'] as String,
      j['a'] as String,
      j['b'] as String,
      j['hook'] as String,
      j['contrast'] as String);
  final String id, deck, a, b, _hook, _contrast;
  String get hook => tr(_hook);
  String get contrast => tr(_contrast);
}

class GameData {
  GameData(this.people, this.pairs);
  final Map<String, Persona> people;
  final List<FramePair> pairs;
  static Future<GameData> load() async {
    final j =
        jsonDecode(await rootBundle.loadString('assets/game.json')) as Json;
    final people = (j['characters'] as List).cast<Json>().map(Persona.fromJson);
    return GameData({for (final p in people) p.id: p},
        (j['pairs'] as List).cast<Json>().map(FramePair.fromJson).toList());
  }
}
