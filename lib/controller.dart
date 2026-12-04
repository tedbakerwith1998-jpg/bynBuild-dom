import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'engine.dart';
import 'stats.dart';

class GameController extends ChangeNotifier {
  final Settings settings;
  final Stats stats;
  late final DEngine e;
  Timer? _timer;
  bool disposed = false;
  bool covered = false; // pass-and-play handover screen
  bool recorded = false;
  int _lastTurn = -1;

  GameController(this.settings, this.stats) {
    e = DEngine(settings.players, r: Random(), level: settings.level);
    e.newGame();
    _afterChange();
  }

  bool get pass => settings.pass;
  int get n => e.n;

  bool isHuman(int p) => pass || p == 0;

  /// The seat whose hand is shown at the bottom.
  int get viewer => pass ? (e.phase == DPhase.playing ? e.turn : _lastTurn.clamp(0, n - 1)) : 0;

  String nameOf(int p) {
    if (pass) return 'لاعب ${p + 1}';
    if (p == 0) return 'انت';
    return n == 2 ? 'الكمبيوتر' : 'كمبيوتر $p';
  }

  bool get myTurn => e.phase == DPhase.playing && isHuman(e.turn) && !covered;

  void _drain() {
    for (final f in e.fx) {
      if (f == 'place') {
        Sfx.play('place');
        Sfx.haptic(false);
      } else if (f == 'draw') {
        Sfx.play('draw');
        Sfx.haptic(false);
      } else if (f == 'block') {
        Sfx.play('block');
        Sfx.haptic(true);
      }
    }
    e.fx.clear();
  }

  void _afterChange() {
    _drain();
    if (e.phase != DPhase.playing) {
      _finishRound();
    } else if (pass && e.turn != _lastTurn && !covered) {
      covered = true;
    }
    _lastTurn = e.turn;
    notifyListeners();
    _schedule();
  }

  void _finishRound() {
    final o = e.outcome;
    if (o == null || recorded) return;
    recorded = true;
    if (!pass) {
      stats.recordRound(o);
      if (e.phase == DPhase.gameEnd) {
        final won = o.winner == 0;
        stats.recordGame(won: won, score: e.score[0], level: settings.level);
        Sfx.play(won ? 'win' : 'lose');
        Sfx.haptic(true);
      }
      stats.save().catchError((_) {});
    } else if (e.phase == DPhase.gameEnd) {
      Sfx.play('win');
    }
  }

  void _schedule() {
    _timer?.cancel();
    if (disposed || e.phase != DPhase.playing || isHuman(e.turn)) return;
    final p = e.turn;
    _timer = Timer(Duration(milliseconds: 650 + Random().nextInt(450)), () {
      if (disposed || e.phase != DPhase.playing || e.turn != p) return;
      e.aiAct();
      _afterChange();
    });
  }

  void reveal() {
    covered = false;
    notifyListeners();
  }

  List<Move> movesFor(Tile t) => e.legalMoves(e.turn).where((m) => m.tile == t).toList();

  /// Sides that give a different result for tile [t] (one entry when both ends match).
  List<int> sidesFor(Tile t) {
    final ms = movesFor(t);
    if (ms.length == 2 && e.leftEnd == e.rightEnd) return [1];
    return [for (final m in ms) m.side];
  }

  void play(Tile t, int side) {
    if (!myTurn) return;
    if (!e.legalMoves(e.turn).any((m) => m.tile == t && m.side == side)) return;
    e.play(e.turn, t, side);
    _afterChange();
  }

  void draw() {
    if (!myTurn || !e.canDraw(e.turn)) return;
    e.draw(e.turn);
    _afterChange();
  }

  void doPass() {
    if (!myTurn || !e.mustPass(e.turn)) return;
    e.pass(e.turn);
    _afterChange();
  }

  void next() {
    if (e.phase == DPhase.roundEnd) {
      e.nextRound();
    } else if (e.phase == DPhase.gameEnd) {
      e.newGame();
    } else {
      return;
    }
    recorded = false;
    covered = false;
    _lastTurn = -1;
    _afterChange();
  }

  @override
  void dispose() {
    disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
