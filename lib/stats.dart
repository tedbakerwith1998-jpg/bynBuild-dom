import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'engine.dart';

const _statKeys = [
  'played', 'wins', 'losses', 'streak', 'bestStreak', 'best', 'rounds', 'roundsWon',
  'blocked', 'played_easy', 'played_medium', 'played_pro', 'wins_easy', 'wins_medium',
  'wins_pro',
];

class Settings {
  Level level;
  bool sound;
  bool pass; // two humans on one phone
  int opponents; // 1 or 3 (vs computer)
  Settings(this.level, this.sound, this.pass, this.opponents);

  static Future<Settings> load() async {
    final p = await SharedPreferences.getInstance();
    final i = (p.getInt('level') ?? 1).clamp(0, 2);
    final o = p.getInt('opp') == 3 ? 3 : 1;
    return Settings(Level.values[i], p.getBool('sound') ?? true, p.getBool('pass') ?? false, o);
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('level', level.index);
    await p.setBool('sound', sound);
    await p.setBool('pass', pass);
    await p.setInt('opp', opponents);
  }

  int get players => pass ? 2 : opponents + 1;
}

class Stats {
  final Map<String, int> m;
  Stats(this.m);

  int operator [](String k) => m[k] ?? 0;
  void add(String k, [int v = 1]) => m[k] = this[k] + v;

  static Future<Stats> load() async {
    final p = await SharedPreferences.getInstance();
    return Stats({for (final k in _statKeys) k: p.getInt('st_$k') ?? 0});
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    for (final k in _statKeys) {
      await p.setInt('st_$k', this[k]);
    }
  }

  static Future<void> reset() async {
    final p = await SharedPreferences.getInstance();
    for (final k in _statKeys) {
      await p.remove('st_$k');
    }
  }

  void recordRound(RoundOutcome o) {
    add('rounds');
    if (o.winner == 0) add('roundsWon');
    if (o.blocked) add('blocked');
  }

  void recordGame({required bool won, required int score, required Level level}) {
    add('played');
    add('played_${level.name}');
    if (score > this['best']) m['best'] = score;
    if (won) {
      add('wins');
      add('wins_${level.name}');
      add('streak');
      if (this['streak'] > this['bestStreak']) m['bestStreak'] = this['streak'];
    } else {
      add('losses');
      m['streak'] = 0;
    }
  }
}

class Sfx {
  static const _ch = MethodChannel('domino/sfx');
  static bool enabled = true;

  static Future<void> play(String name) async {
    if (!enabled) return;
    try {
      await _ch.invokeMethod<void>('play', name);
    } catch (_) {
      // no native sound bridge (tests, other platforms): stay silent
    }
  }

  static void haptic(bool strong) {
    if (!enabled) return;
    if (strong) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
  }
}
