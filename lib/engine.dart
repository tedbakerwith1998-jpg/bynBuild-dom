import 'dart:math';

enum Level { easy, medium, pro }

enum DPhase { playing, roundEnd, gameEnd }

const targetScore = 100;
const levelNames = {Level.easy: 'سهل', Level.medium: 'متوسط', Level.pro: 'محترف'};

class Tile {
  final int a;
  final int b;
  const Tile(this.a, this.b);

  int get pips => a + b;
  bool get isDouble => a == b;
  bool has(int v) => a == v || b == v;
  int other(int v) => a == v ? b : a;

  @override
  bool operator ==(Object other) => other is Tile && other.a == a && other.b == b;

  @override
  int get hashCode => a * 7 + b;

  @override
  String toString() => '$a|$b';
}

List<Tile> fullSet() => [
      for (var i = 0; i <= 6; i++)
        for (var j = i; j <= 6; j++) Tile(i, j),
    ];

/// A tile on the board with the value on its left and right side.
class Placed {
  final Tile tile;
  final int l;
  final int r;
  const Placed(this.tile, this.l, this.r);
}

class Move {
  final Tile tile;
  final int side; // 0 = left end, 1 = right end
  const Move(this.tile, this.side);
}

class RoundOutcome {
  final int winner; // -1 = tie in a blocked round
  final bool blocked;
  final int points;
  final List<int> pips;
  const RoundOutcome(this.winner, this.blocked, this.points, this.pips);
}

class DEngine {
  final Random rnd;
  final int n;
  final List<Level> levels;
  DEngine(this.n, {Random? r, Level level = Level.medium})
      : rnd = r ?? Random(),
        levels = List.filled(n, level);

  final List<List<Tile>> hands = [];
  final List<Tile> yard = [];
  final List<Placed> board = [];
  final List<Set<int>> voids = [];
  late List<int> score = List.filled(n, 0);
  int turn = 0;
  int starter = -1;
  int round = 0;
  int passes = 0;
  DPhase phase = DPhase.playing;
  RoundOutcome? outcome;
  String msg = '';
  final List<String> fx = [];

  int? get leftEnd => board.isEmpty ? null : board.first.l;
  int? get rightEnd => board.isEmpty ? null : board.last.r;

  int handPips(int p) => hands[p].fold(0, (a, t) => a + t.pips);

  void newGame() {
    score = List.filled(n, 0);
    round = 0;
    starter = -1;
    _deal();
  }

  void nextRound() => _deal();

  void _deal() {
    final set = fullSet()..shuffle(rnd);
    final per = n == 2 ? 7 : 5;
    hands.clear();
    voids.clear();
    for (var p = 0; p < n; p++) {
      hands.add(set.sublist(p * per, p * per + per));
      voids.add(<int>{});
    }
    yard
      ..clear()
      ..addAll(set.sublist(n * per));
    board.clear();
    passes = 0;
    round++;
    outcome = null;
    if (starter < 0) {
      // First round: whoever holds the highest double starts, else the highest tile.
      var best = -1;
      var who = 0;
      for (var p = 0; p < n; p++) {
        for (final t in hands[p]) {
          final int k = (t.isDouble ? 100 : 0) + t.pips * 10 + max(t.a, t.b);
          if (k > best) {
            best = k;
            who = p;
          }
        }
      }
      starter = who;
    } else {
      starter = (starter + 1) % n;
    }
    turn = starter;
    phase = DPhase.playing;
    msg = '';
  }

  List<Move> legalMoves(int p) {
    if (board.isEmpty) return [for (final t in hands[p]) Move(t, 1)];
    final l = leftEnd!;
    final r = rightEnd!;
    final out = <Move>[];
    for (final t in hands[p]) {
      if (t.has(l)) out.add(Move(t, 0));
      if (t.has(r)) out.add(Move(t, 1));
    }
    return out;
  }

  bool canDraw(int p) => legalMoves(p).isEmpty && yard.isNotEmpty;
  bool mustPass(int p) => legalMoves(p).isEmpty && yard.isEmpty;

  void play(int p, Tile t, int side) {
    assert(phase == DPhase.playing && p == turn);
    assert(legalMoves(p).any((m) => m.tile == t && m.side == side));
    hands[p].remove(t);
    if (board.isEmpty) {
      board.add(Placed(t, t.a, t.b));
    } else if (side == 1) {
      final v = rightEnd!;
      board.add(Placed(t, v, t.other(v)));
    } else {
      final v = leftEnd!;
      board.insert(0, Placed(t, t.other(v), v));
    }
    passes = 0;
    fx.add('place');
    if (hands[p].isEmpty) {
      _endRound(p, false);
    } else {
      turn = (turn + 1) % n;
    }
  }

  void draw(int p) {
    assert(phase == DPhase.playing && p == turn && canDraw(p));
    voids[p].addAll([leftEnd!, rightEnd!]);
    hands[p].add(yard.removeLast());
    fx.add('draw');
  }

  void pass(int p) {
    assert(phase == DPhase.playing && p == turn && mustPass(p));
    voids[p].addAll([leftEnd!, rightEnd!]);
    passes++;
    if (passes >= n) {
      _endBlocked();
    } else {
      turn = (turn + 1) % n;
    }
  }

  void _endRound(int w, bool blocked) {
    final pips = [for (var p = 0; p < n; p++) handPips(p)];
    var pts = 0;
    for (var p = 0; p < n; p++) {
      if (p != w) pts += pips[p];
    }
    score[w] += pts;
    outcome = RoundOutcome(w, blocked, pts, pips);
    phase = score[w] >= targetScore ? DPhase.gameEnd : DPhase.roundEnd;
  }

  void _endBlocked() {
    final pips = [for (var p = 0; p < n; p++) handPips(p)];
    final low = pips.reduce(min);
    final lows = [for (var p = 0; p < n; p++) if (pips[p] == low) p];
    fx.add('block');
    if (lows.length > 1) {
      outcome = RoundOutcome(-1, true, 0, pips);
      phase = DPhase.roundEnd;
    } else {
      _endRound(lows.first, true);
      outcome = RoundOutcome(lows.first, true, outcome!.points, pips);
    }
  }

  // ---------------- AI ----------------

  /// One AI action for the current player: play, draw or pass.
  void aiAct() {
    final p = turn;
    final moves = legalMoves(p);
    if (moves.isEmpty) {
      if (yard.isNotEmpty) {
        draw(p);
      } else {
        pass(p);
      }
      return;
    }
    final m = _choose(p, moves);
    play(p, m.tile, m.side);
  }

  Move _choose(int p, List<Move> moves) {
    final lv = levels[p];
    if (lv == Level.easy && rnd.nextDouble() < 0.7) return moves[rnd.nextInt(moves.length)];
    if (board.isEmpty) return _pickFirst(p, moves, lv);
    Move best = moves.first;
    var bs = -1e9;
    for (final m in moves) {
      final s = _score(p, m, lv) + rnd.nextDouble() * 0.01;
      if (s > bs) {
        bs = s;
        best = m;
      }
    }
    return best;
  }

  Move _pickFirst(int p, List<Move> moves, Level lv) {
    Move best = moves.first;
    var bs = -1e9;
    for (final m in moves) {
      final s = _score(p, m, lv) + rnd.nextDouble() * 0.01;
      if (s > bs) {
        bs = s;
        best = m;
      }
    }
    return best;
  }

  double _score(int p, Move m, Level lv) {
    final t = m.tile;
    var s = t.pips * 1.0 + (t.isDouble ? 3 : 0);
    if (lv != Level.pro) return s;
    final rest = [...hands[p]]..remove(t);
    if (rest.isEmpty) return 1000;
    int l, r;
    if (board.isEmpty) {
      l = t.a;
      r = t.b;
    } else if (m.side == 1) {
      l = leftEnd!;
      r = t.other(rightEnd!);
    } else {
      l = t.other(leftEnd!);
      r = rightEnd!;
    }
    final ends = board.isEmpty && t.isDouble ? [l] : [l, r];
    for (final e in ends) {
      s += 1.2 * rest.where((x) => x.has(e)).length;
      var blocksSomeone = false;
      for (var o = 0; o < n; o++) {
        if (o != p && voids[o].contains(e)) blocksSomeone = true;
      }
      if (blocksSomeone) s += 3;
      if (!rest.any((x) => x.has(e))) s -= 1.5;
      var seen = rest.where((x) => x.has(e)).length * 1 + 0;
      for (final pl in board) {
        if (pl.tile.has(e)) seen++;
      }
      if (t.has(e)) seen++;
      if (seen >= 7) s += 2;
    }
    return s;
  }
}
