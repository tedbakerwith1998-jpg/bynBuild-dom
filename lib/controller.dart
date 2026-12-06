import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'engine.dart';
import 'stats.dart';
import 'storage.dart';

class GameController extends ChangeNotifier {
  final Settings settings;
  final Stats stats;
  late final DEngine e;
  Timer? _timer;
  bool disposed = false;
  bool covered = false; // pass-and-play handover screen
  bool recorded = false;
  int _lastTurn = -1;
  Move? hint;

  GameController(this.settings, this.stats, {DEngine? resume}) {
    if (resume != null) {
      e = resume;
    } else {
      e = DEngine(settings.config);
      e.newGame();
    }
    _afterChange();
  }

  bool get local => settings.config.mode == GameMode.local;
  bool get teamMode => settings.config.mode == GameMode.teams;
  int get n => e.n;

  bool isHuman(int p) => local || p == 0;

  /// The seat whose hand is shown at the bottom.
  int get viewer => local ? (e.phase == DPhase.playing ? e.turn : _lastTurn.clamp(0, n - 1)) : 0;

  String nameOf(int p) {
    if (local) return 'لاعب ${p + 1}';
    if (p == 0) return 'انت';
    if (teamMode) return p == 2 ? 'شريكك' : 'خصم ${p == 1 ? 1 : 2}';
    return n == 2 ? 'الكمبيوتر' : 'كمبيوتر $p';
  }

  bool isPartner(int p) => teamMode && p != 0 && e.sameTeam(p, 0);

  bool get myTurn => e.phase == DPhase.playing && isHuman(e.turn) && !covered;

  bool get canHint => myTurn && e.legalMoves(e.turn).isNotEmpty;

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
    hint = null;
    if (e.phase != DPhase.playing) {
      _finishRound();
      SavedGame.clear().catchError((_) {});
    } else if (local && e.turn != _lastTurn && !covered) {
      covered = true;
    }
    if (e.phase == DPhase.playing) {
      SavedGame.save(e).catchError((_) {});
    }
    _lastTurn = e.turn;
    notifyListeners();
    _schedule();
  }

  void _finishRound() {
    final o = e.outcome;
    if (o == null || recorded) return;
    recorded = true;
    final won = o.winner >= 0 && e.sameTeam(o.winner, 0);
    if (!local) {
      stats.recordRound(won: won, blocked: o.blocked);
      if (e.phase == DPhase.gameEnd) {
        stats.recordGame(won: won, score: e.teamScore(0), level: settings.config.level, mode: settings.config.mode);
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

  void askHint() {
    if (!canHint) return;
    hint = e.chooseMove(e.turn, best: true);
    Sfx.haptic(false);
    notifyListeners();
  }

  /// Human readable hint line, empty when there is nothing to suggest.
  String get hintText {
    final h = hint;
    if (h == null) return '';
    final t = h.tile;
    if (e.board.isEmpty) return 'ابدأ بحجر $t';
    final side = h.side == 1 ? 'اليمين' : 'الشمال';
    return 'العب $t على الطرف $side';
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

  Future<void> saveGame() async {
    if (e.phase == DPhase.playing) {
      try {
        await SavedGame.save(e);
      } catch (_) {
        // storage full or unavailable: the match simply is not kept
      }
    }
  }

  @override
  void dispose() {
    disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
