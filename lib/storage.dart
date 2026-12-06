import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'engine.dart';

/// A match in progress, kept between app launches.
class SavedGame {
  static const _key = 'saved_game_v2';

  static Future<void> save(DEngine e) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(e.toJson()));
  }

  static Future<DEngine?> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final j = jsonDecode(raw);
      if (j is! Map) return null;
      final e = DEngine.fromJson(Map<String, dynamic>.from(j));
      if (e.hands.length != e.n || e.score.length != e.teams) return null;
      return e;
    } catch (_) {
      await p.remove(_key);
      return null;
    }
  }

  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }
}
