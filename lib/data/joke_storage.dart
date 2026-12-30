import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Локальные пользовательские данные библиотеки анекдотов.
/// История хранит только ID и текст, без даты и категории.
class JokeStorage {
  JokeStorage({SharedPreferencesAsync? preferences})
      : _preferences = preferences ?? SharedPreferencesAsync();

  static const _historyKey = 'joke_history_v1';
  static const _likedKey = 'joke_liked_v1';
  static const _shownKey = 'joke_shown_cycle_v1';

  final SharedPreferencesAsync _preferences;

  Future<List<String>> loadHistory() async =>
      _readTextList(_historyKey);

  Future<List<String>> loadLiked() async =>
      _readTextList(_likedKey);

  Future<Set<String>> loadShownIds() async {
    final values = await _readTextList(_shownKey);
    return values.toSet();
  }

  Future<List<String>> _readTextList(String key) async {
    final raw = await _preferences.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded.whereType<String>().toList();
    } on FormatException {
      return [];
    }
  }

  Future<void> _writeTextList(String key, List<String> values) =>
      _preferences.setString(key, jsonEncode(values));

  Future<void> addToHistory(String jokeText) async {
    final history = await loadHistory();
    if (!history.contains(jokeText)) {
      history.insert(0, jokeText);
      await _writeTextList(_historyKey, history);
    }
  }

  Future<void> clearHistory() => _preferences.remove(_historyKey);

  Future<void> setLiked(String jokeText, bool liked) async {
    final values = await loadLiked();
    values.remove(jokeText);
    if (liked) values.insert(0, jokeText);
    await _writeTextList(_likedKey, values);
  }

  Future<void> markShown(String jokeId) async {
    final values = await loadShownIds();
    if (values.add(jokeId)) {
      await _writeTextList(_shownKey, values.toList());
    }
  }

  Future<void> startNextCycle() =>
      _preferences.remove(_shownKey);
}
