import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'engine.dart';

const _statKeys = [
  'played', 'wins', 'losses', 'streak', 'bestStreak', 'best', 'rounds', 'roundsWon',
  'blocked', 'played_easy', 'played_medium', 'played_pro', 'wins_easy', 'wins_medium',
  'wins_pro', 'played_teams', 'wins_teams', 'played_local', 'hints',
];

class Settings {
  GameMode mode;
  int opponents; // 1 or 3 (solo)
  int locals; // 2..4 (same phone)
  Level level;
  int target; // 100 / 150 / 200
  bool drawFromYard; // false = block rule
  bool sound;

  Settings({
    this.mode = GameMode.solo,
    this.opponents = 1,
    this.locals = 2,
    this.level = Level.medium,
    this.target = 100,
    this.drawFromYard = true,
    this.sound = true,
  });

  GameConfig get config => GameConfig(
        mode: mode,
        opponents: opponents,
        locals: locals,
        level: level,
        target: target,
        drawFromYard: drawFromYard,
      );

  static Future<Settings> load() async {
    final p = await SharedPreferences.getInstance();
    final i = (p.getInt('level') ?? 1).clamp(0, 2);
    final o = p.getInt('opp') == 3 ? 3 : 1;
    final loc = (p.getInt('locals') ?? 2).clamp(2, 4);
    final mode = GameMode.values[(p.getInt('mode') ?? 0).clamp(0, GameMode.values.length - 1)];
    final target = targetChoices.contains(p.getInt('target')) ? p.getInt('target')! : 100;
    return Settings(
      mode: mode,
      opponents: o,
      locals: loc,
      level: Level.values[i],
      target: target,
      drawFromYard: p.getBool('draw') ?? true,
      sound: p.getBool('sound') ?? true,
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('mode', mode.index);
    await p.setInt('level', level.index);
    await p.setBool('sound', sound);
    await p.setInt('opp', opponents);
    await p.setInt('locals', locals);
    await p.setInt('target', target);
    await p.setBool('draw', drawFromYard);
  }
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

  void recordRound({required bool won, required bool blocked}) {
    add('rounds');
    if (won) add('roundsWon');
    if (blocked) add('blocked');
  }

  void recordGame({required bool won, required int score, required Level level, required GameMode mode}) {
    add('played');
    add('played_${level.name}');
    add('played_${mode.name}');
    if (score > this['best']) m['best'] = score;
    if (won) {
      add('wins');
      add('wins_${level.name}');
      add('wins_${mode.name}');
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
