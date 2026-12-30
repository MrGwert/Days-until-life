import 'dart:convert';

import 'package:flutter/services.dart';

import 'joke.dart';

class JokeRepository {
  static const String _assetPath = 'assets/jokes/jokes_ru.json';

  Future<List<Joke>> loadAll() async {
    final source = await rootBundle.loadString(_assetPath);
    final decoded = jsonDecode(source);

    if (decoded is! List) {
      throw const FormatException('Файл библиотеки анекдотов должен содержать список.');
    }

    final jokes = decoded
        .map((item) => Joke.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);

    final ids = <String>{};
    for (final joke in jokes) {
      if (!ids.add(joke.id)) {
        throw FormatException('Повторяется ID анекдота: ${joke.id}');
      }
      if (joke.text.trim().isEmpty) {
        throw FormatException('Пустой текст анекдота: ${joke.id}');
      }
    }

    if (jokes.isEmpty) {
      throw const FormatException('Библиотека анекдотов пуста.');
    }

    return jokes;
  }
}
