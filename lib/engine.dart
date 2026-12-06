import 'dart:math';

enum Level { easy, medium, pro }

enum DPhase { playing, roundEnd, gameEnd }

enum GameMode { solo, teams, local }

const levelNames = <Level, String>{Level.easy: 'سهل', Level.medium: 'متوسط', Level.pro: 'محترف'};
const targetChoices = <int>[100, 150, 200];

class Tile {
  final int a;
  final int b;
  const Tile(this.a, this.b);

  int get pips => a + b;
  bool get isDouble => a == b;
  bool has(int v) => a == v || b == v;
  int other(int v) => a == v ? b : a;

  List<int> toJson() => [a, b];
  static Tile fromJson(List<dynamic> j) => Tile((j[0] as num).toInt(), (j[1] as num).toInt());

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

  List<int> toJson() => [tile.a, tile.b, l, r];
  static Placed fromJson(List<dynamic> j) => Placed(
      Tile((j[0] as num).toInt(), (j[1] as num).toInt()),
      (j[2] as num).toInt(),
      (j[3] as num).toInt());
}

class Move {
  final Tile tile;
  final int side; // 0 = left end, 1 = right end
  const Move(this.tile, this.side);
}

class RoundOutcome {
  final int winner; // seat that took the round, -1 = tie in a blocked round
  final bool blocked;
  final int points;
  final List<int> pips;
  const RoundOutcome(this.winner, this.blocked, this.points, this.pips);
}

/// What the player picked on the home screen.
class GameConfig {
  final GameMode mode;
  final int opponents; // solo: 1 or 3
  final int locals; // local: 2, 3 or 4
  final Level level;
  final int target; // 100 / 150 / 200
  final bool drawFromYard; // false = block rule, no boneyard draws

  const GameConfig({
    required this.mode,
    this.opponents = 1,
    this.locals = 2,
    this.level = Level.medium,
    this.target = 100,
    this.drawFromYard = true,
  });

  int get players => switch (mode) {
        GameMode.solo => opponents + 1,
        GameMode.teams => 4,
        GameMode.local => locals,
      };

  String get title => switch (mode) {
        GameMode.solo => players == 2 ? 'ضد الكمبيوتر' : 'انت ضد 3',
        GameMode.teams => 'شراكة 2 ضد 2',
        GameMode.local => '$players لاعبين على الموبايل',
      };

  GameConfig copyWith({
    GameMode? mode,
    int? opponents,
    int? locals,
    Level? level,
    int? target,
    bool? drawFromYard,
  }) =>
      GameConfig(
        mode: mode ?? this.mode,
        opponents: opponents ?? this.opponents,
        locals: locals ?? this.locals,
        level: level ?? this.level,
        target: target ?? this.target,
        drawFromYard: drawFromYard ?? this.drawFromYard,
      );

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'opponents': opponents,
        'locals': locals,
        'level': level.name,
        'target': target,
        'draw': drawFromYard,
      };

  static GameConfig fromJson(Map<String, dynamic> j) => GameConfig(
        mode: GameMode.values.firstWhere((m) => m.name == j['mode'], orElse: () => GameMode.solo),
        opponents: (j['opponents'] as num?)?.toInt() == 3 ? 3 : 1,
        locals: ((j['locals'] as num?)?.toInt() ?? 2).clamp(2, 4),
        level: Level.values.firstWhere((l) => l.name == j['level'], orElse: () => Level.medium),
        target: (j['target'] as num?)?.toInt() ?? 100,
        drawFromYard: j['draw'] as bool? ?? true,
      );
}

class DEngine {
  final GameConfig cfg;
  final Random rnd;
  final int n;
  final List<int> teamOf;
  final int teams;

  final List<List<Tile>> hands = [];
  final List<Tile> yard = [];
  final List<Placed> board = [];
  final List<Set<int>> voids = [];
  late List<int> score; // one entry per team
  int turn = 0;
  int starter = -1;
  int round = 0;
  int passes = 0;
  DPhase phase = DPhase.playing;
  RoundOutcome? outcome;
  final List<String> fx = [];

  DEngine(this.cfg, {Random? r})
      : rnd = r ?? Random(),
        n = cfg.players,
        teamOf = cfg.mode == GameMode.teams
            ? const [0, 1, 0, 1]
            : List<int>.generate(cfg.players, (i) => i),
        teams = cfg.mode == GameMode.teams ? 2 : cfg.players;

  int? get leftEnd => board.isEmpty ? null : board.first.l;
  int? get rightEnd => board.isEmpty ? null : board.last.r;

  int handPips(int p) => hands[p].fold(0, (a, t) => a + t.pips);

  int teamScore(int p) => score[teamOf[p]];

  bool sameTeam(int a, int b) => teamOf[a] == teamOf[b];

  void newGame() {
    score = List<int>.filled(teams, 0);
    round = 0;
    starter = -1;
    _deal();
  }

  void nextRound() => _deal();

  void _deal() {
    final set = fullSet()..shuffle(rnd);
    final per = n == 4 ? 5 : 7;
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

  bool canDraw(int p) => cfg.drawFromYard && legalMoves(p).isEmpty && yard.isNotEmpty;

  bool mustPass(int p) => legalMoves(p).isEmpty && (yard.isEmpty || !cfg.drawFromYard);

  /// The two open values after playing [m].
  List<int> endsAfter(Move m) {
    final t = m.tile;
    if (board.isEmpty) return [t.a, t.b];
    if (m.side == 1) return [leftEnd!, t.other(rightEnd!)];
    return [t.other(leftEnd!), rightEnd!];
  }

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
    if (board.isNotEmpty) voids[p].addAll([leftEnd!, rightEnd!]);
    passes++;
    if (passes >= n) {
      _endBlocked();
    } else {
      turn = (turn + 1) % n;
    }
  }

  void _endRound(int winnerSeat, bool blocked) {
    final pips = [for (var p = 0; p < n; p++) handPips(p)];
    final wt = teamOf[winnerSeat];
    var pts = 0;
    for (var p = 0; p < n; p++) {
      if (teamOf[p] != wt) pts += pips[p];
    }
    score[wt] += pts;
    outcome = RoundOutcome(winnerSeat, blocked, pts, pips);
    phase = score[wt] >= cfg.target ? DPhase.gameEnd : DPhase.roundEnd;
  }

  void _endBlocked() {
    final pips = [for (var p = 0; p < n; p++) handPips(p)];
    final teamPips = List<int>.filled(teams, 0);
    for (var p = 0; p < n; p++) {
      teamPips[teamOf[p]] += pips[p];
    }
    final low = teamPips.reduce(min);
    final lows = [for (var t = 0; t < teams; t++) if (teamPips[t] == low) t];
    fx.add('block');
    if (lows.length > 1) {
      outcome = RoundOutcome(-1, true, 0, pips);
      phase = DPhase.roundEnd;
      return;
    }
    final wt = lows.first;
    var seat = -1;
    var best = 1 << 30;
    for (var p = 0; p < n; p++) {
      if (teamOf[p] == wt && pips[p] < best) {
        best = pips[p];
        seat = p;
      }
    }
    _endRound(seat, true);
  }

  // ---------------- AI ----------------

  /// One AI action for the current player: play, draw or pass.
  void aiAct() {
    final p = turn;
    final moves = legalMoves(p);
    if (moves.isEmpty) {
      if (canDraw(p)) {
        draw(p);
      } else {
        pass(p);
      }
      return;
    }
    final m = chooseMove(p);
    if (m == null) return;
    play(p, m.tile, m.side);
  }

  /// Best move for a seat. [best] ignores the level and random noise (used for hints).
  Move? chooseMove(int p, {bool best = false}) {
    final moves = legalMoves(p);
    if (moves.isEmpty) return null;
    final lv = cfg.level;
    if (!best && lv == Level.easy && rnd.nextDouble() < 0.7) {
      return moves[rnd.nextInt(moves.length)];
    }
    final strong = best || lv == Level.pro;
    Move bestMove = moves.first;
    var bestScore = -1e18;
    for (final m in moves) {
      final s = strong ? _proScore(p, m) : _basicScore(p, m);
      final jitter = best ? 0.0 : rnd.nextDouble() * 0.01;
      if (s + jitter > bestScore) {
        bestScore = s + jitter;
        bestMove = m;
      }
    }
    return bestMove;
  }

  /// Tiles this seat cannot see: everything not in its hand and not on the board.
  List<Tile> unseenFor(int p) {
    final out = <Tile>[];
    for (final t in fullSet()) {
      if (hands[p].contains(t)) continue;
      if (board.any((b) => b.tile == t)) continue;
      out.add(t);
    }
    return out;
  }

  double _basicScore(int p, Move m) {
    final t = m.tile;
    final rest = [...hands[p]]..remove(t);
    if (rest.isEmpty) return 10000;
    var s = t.pips * 1.0 + (t.isDouble ? 2.5 : 0);
    for (final e in endsAfter(m)) {
      final mine = rest.where((x) => x.has(e)).length;
      s += mine * 1.2;
      if (mine == 0) s -= 1.5;
    }
    return s;
  }

  double _proScore(int p, Move m) {
    final t = m.tile;
    final rest = [...hands[p]]..remove(t);
    if (rest.isEmpty) return 10000;
    final unseen = unseenFor(p);
    var s = t.pips * 0.8;
    final ends = endsAfter(m);
    final next = (p + 1) % n;
    final partnerNext = sameTeam(next, p);
    for (final e in ends) {
      final mine = rest.where((x) => x.has(e)).length;
      final left = unseen.where((x) => x.has(e)).length;
      s += mine * 1.7;
      if (mine == 0) s -= 2.6;
      if (left == 0) s += 1.2; // nobody can play this end any more
      if (!partnerNext) {
        if (voids[next].contains(e)) s += 3.0;
        if (left <= 1 && mine == 0) s += 1.5;
      } else {
        s += left.clamp(0, 4) * 0.35; // leave something the partner may hold
      }
      for (var o = 0; o < n; o++) {
        if (sameTeam(o, p)) continue;
        if (hands[o].length <= 2 && voids[o].contains(e)) s += 1.6;
      }
    }
    if (t.isDouble) s += board.length < 8 ? 1.8 : -1.2;
    return s;
  }

  // ---------------- persistence ----------------

  Map<String, dynamic> toJson() => {
        'cfg': cfg.toJson(),
        'hands': [for (final h in hands) [for (final t in h) t.toJson()]],
        'yard': [for (final t in yard) t.toJson()],
        'board': [for (final b in board) b.toJson()],
        'voids': [for (final v in voids) v.toList()],
        'score': score,
        'turn': turn,
        'starter': starter,
        'round': round,
        'passes': passes,
      };

  static DEngine fromJson(Map<String, dynamic> j) {
    final cfg = GameConfig.fromJson(Map<String, dynamic>.from(j['cfg'] as Map));
    final e = DEngine(cfg);
    e.hands
      ..clear()
      ..addAll([
        for (final h in (j['hands'] as List))
          [for (final t in (h as List)) Tile.fromJson(t as List)]
      ]);
    e.yard
      ..clear()
      ..addAll([for (final t in (j['yard'] as List)) Tile.fromJson(t as List)]);
    e.board
      ..clear()
      ..addAll([for (final b in (j['board'] as List)) Placed.fromJson(b as List)]);
    e.voids
      ..clear()
      ..addAll([
        for (final v in (j['voids'] as List)) <int>{for (final x in (v as List)) (x as num).toInt()}
      ]);
    e.score = [for (final s in (j['score'] as List)) (s as num).toInt()];
    e.turn = (j['turn'] as num).toInt();
    e.starter = (j['starter'] as num).toInt();
    e.round = (j['round'] as num).toInt();
    e.passes = (j['passes'] as num).toInt();
    e.phase = DPhase.playing;
    return e;
  }
}
