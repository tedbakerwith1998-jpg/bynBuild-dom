import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'controller.dart';
import 'engine.dart';
import 'stats.dart';
import 'tiles.dart';

const gold = Color(0xFFE9B949);
const woodDark = Color(0xFF2B160A);

class GameScreen extends StatefulWidget {
  final Settings settings;
  final Stats stats;
  final DEngine? resume;
  const GameScreen({super.key, required this.settings, required this.stats, this.resume});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GameController c =
      GameController(widget.settings, widget.stats, resume: widget.resume);

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Future<void> _confirmExit() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تخرج من اللعبة؟'),
        content: const Text('المباراة هتتحفظ، وتقدر تكملها من الصفحة الرئيسية في اي وقت.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('كمل لعب')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('اخرج')),
        ],
      ),
    );
    if (ok == true && mounted) {
      await c.saveGame();
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _tapTile(Tile t) async {
    if (!c.myTurn) return;
    final sides = c.sidesFor(t);
    if (sides.isEmpty) {
      Sfx.haptic(true);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(const SnackBar(
            duration: Duration(milliseconds: 1200), content: Text('الحجر ده مينفعش يتلعب دلوقتي')));
      return;
    }
    if (sides.length == 1) {
      c.play(t, sides.first);
      return;
    }
    final l = c.e.leftEnd!;
    final r = c.e.rightEnd!;
    final side = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: const Color(0xFF3A1F0E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('تلعبه على انهي طرف؟',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: _sideBtn(ctx, 'الطرف اليمين', r, 1)),
              const SizedBox(width: 12),
              Expanded(child: _sideBtn(ctx, 'الطرف الشمال', l, 0)),
            ]),
          ]),
        ),
      ),
    );
    if (side != null && mounted) c.play(t, side);
  }

  Widget _sideBtn(BuildContext ctx, String label, int v, int side) => FilledButton(
        style: FilledButton.styleFrom(
            backgroundColor: gold, foregroundColor: woodDark, padding: const EdgeInsets.symmetric(vertical: 16)),
        onPressed: () => Navigator.pop(ctx, side),
        child: Column(children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('$v', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: woodDark,
        body: ListenableBuilder(
          listenable: c,
          builder: (context, _) => Stack(children: [
            const Positioned.fill(child: WoodBackground()),
            SafeArea(
              child: Column(children: [
                _topBar(),
                _scoreRow(),
                Expanded(child: _boardArea()),
                _status(),
                _actions(),
                _hand(),
              ]),
            ),
            if (c.e.phase != DPhase.playing) Positioned.fill(child: _endPanel()),
            if (c.covered) Positioned.fill(child: _cover()),
          ]),
        ),
      ),
    );
  }

  Widget _topBar() => Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
        child: Row(children: [
          IconButton(
              onPressed: _confirmExit,
              icon: const Icon(Icons.arrow_forward_rounded, color: Colors.white)),
          const Expanded(
            child: Text('DOMINO KING',
                textAlign: TextAlign.center,
                style: TextStyle(color: gold, fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: 2)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('جولة ${c.e.round}',
                style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
          ),
        ]),
      );

  Widget _scoreRow() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(children: [
          for (var p = 0; p < c.n; p++) Expanded(child: _chip(p)),
        ]),
      );

  Widget _chip(int p) {
    final active = c.e.phase == DPhase.playing && c.e.turn == p;
    final accent = c.teamMode
        ? (c.e.sameTeam(p, 0) ? const Color(0xFF57D98A) : const Color(0xFFE06C6C))
        : gold;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: active ? const Color(0xFF5B3515) : const Color(0xAA1E0F06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: active ? gold : const Color(0x55E9B949), width: active ? 2 : 1),
        boxShadow: active ? const [BoxShadow(color: Color(0x88E9B949), blurRadius: 12)] : null,
      ),
      child: Column(children: [
        Text(c.nameOf(p),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: active ? accent : Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
        Text('${c.e.teamScore(p)}',
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.view_agenda_outlined, size: 12, color: Colors.white54),
          const SizedBox(width: 3),
          Text('${c.e.hands[p].length}', style: const TextStyle(color: Colors.white60, fontSize: 12)),
        ]),
      ]),
    );
  }

  Widget _boardArea() {
    final b = c.e.board;
    return LayoutBuilder(builder: (context, box) {
      final long = min(46.0, max(30.0, box.maxWidth / 8.6));
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: const Color(0x66143A24),
          border: Border.all(color: const Color(0x55E9B949), width: 1.5),
        ),
        child: b.isEmpty
            ? Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.grid_view_rounded, color: Colors.white24, size: 54),
                  const SizedBox(height: 8),
                  Text(
                      c.e.phase == DPhase.playing
                          ? '${c.nameOf(c.e.turn)} يبدأ الجولة'
                          : '',
                      style: const TextStyle(color: Colors.white54, fontSize: 15)),
                ]),
              )
            : Directionality(
                textDirection: TextDirection.ltr,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(10),
                  child: Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      runAlignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 3,
                      runSpacing: 6,
                      children: [
                        for (var i = 0; i < b.length; i++)
                          _popIn(
                            ValueKey(b[i].tile),
                            TileView(b[i].l, b[i].r,
                                long: long,
                                vertical: b[i].tile.isDouble,
                                glow: i == 0 || i == b.length - 1),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
      );
    });
  }

  Widget _popIn(Key k, Widget child) => TweenAnimationBuilder<double>(
        key: k,
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutBack,
        child: child,
        builder: (context, v, ch) => Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform.scale(scale: 0.4 + 0.6 * v, child: ch),
        ),
      );

  Widget _status() {
    final e = c.e;
    String s;
    if (e.phase != DPhase.playing) {
      s = '';
    } else if (c.myTurn) {
      s = e.legalMoves(e.turn).isNotEmpty
          ? (e.board.isEmpty ? 'دورك: ابدأ بأي حجر' : 'دورك: العب حجر')
          : e.canDraw(e.turn)
              ? 'مفيش حجر ينفع: اسحب من المخزن'
              : 'مفيش حجر ينفع والمخزن فاضي: عدّي';
    } else if (c.covered) {
      s = '';
    } else {
      s = 'الدور على ${c.nameOf(e.turn)}...';
    }
    final ends = e.board.isEmpty ? '' : 'الاطراف:  ${e.leftEnd}  |  ${e.rightEnd}      المخزن: ${e.yard.length}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(children: [
        Text(s, style: const TextStyle(color: gold, fontSize: 15, fontWeight: FontWeight.bold)),
        if (ends.isNotEmpty)
          Text(ends, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        if (c.hintText.isNotEmpty)
          Text('تلميح: ${c.hintText}',
              style: const TextStyle(color: Color(0xFFFFD98A), fontSize: 13, fontWeight: FontWeight.bold)),
      ]),
    );
  }

  Widget _actions() {
    final e = c.e;
    final mine = c.myTurn;
    final canDraw = mine && e.canDraw(e.turn);
    final canPass = mine && e.mustPass(e.turn);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(children: [
        if (e.cfg.drawFromYard) ...[
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor: woodDark,
                  disabledBackgroundColor: const Color(0x33E9B949)),
              onPressed: canDraw ? c.draw : null,
              icon: const Icon(Icons.add_card_rounded),
              label: const Text('اسحب', maxLines: 1),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white, side: const BorderSide(color: Color(0x88E9B949))),
            onPressed: canPass ? c.doPass : null,
            icon: const Icon(Icons.skip_next_rounded),
            label: const Text('عدّي'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFFFD98A),
                side: const BorderSide(color: Color(0x88E9B949))),
            onPressed: c.canHint ? c.askHint : null,
            icon: const Icon(Icons.lightbulb_outline_rounded),
            label: const Text('تلميح'),
          ),
        ),
      ]),
    );
  }

  Widget _hand() {
    final p = c.viewer;
    final hand = [...c.e.hands[p]]..sort((x, y) => x.pips != y.pips ? y.pips - x.pips : y.a - x.a);
    final mine = c.myTurn;
    final playable = mine ? {for (final m in c.e.legalMoves(c.e.turn)) m.tile} : <Tile>{};
    return Container(
      height: 118,
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      decoration: BoxDecoration(
        color: const Color(0xAA1E0F06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x55E9B949)),
      ),
      child: c.covered
          ? const SizedBox.shrink()
          : ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: hand.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final t = hand[i];
                final can = playable.contains(t);
                final hinted = c.hint?.tile == t;
                return _popIn(
                  ValueKey('h${t.a}${t.b}'),
                  GestureDetector(
                    onTap: () => _tapTile(t),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      transform: Matrix4.translationValues(0, can ? -6 : 0, 0),
                      child: TileView(t.a, t.b, long: 84, vertical: true, dim: mine && !can, glow: can || hinted),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _cover() => Container(
        color: const Color(0xF21A0D05),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.phone_android_rounded, color: gold, size: 64),
          const SizedBox(height: 16),
          Text('سلّم الموبايل لـ ${c.nameOf(c.e.turn)}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Text('الاحجار مخفية لحد ما يكون جاهز', style: TextStyle(color: Colors.white60)),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: gold,
                foregroundColor: woodDark,
                padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 14)),
            onPressed: c.reveal,
            child: const Text('انا جاهز', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ]),
      );

  Widget _endPanel() {
    final e = c.e;
    final o = e.outcome!;
    final over = e.phase == DPhase.gameEnd;
    final userWon = !c.local && o.winner >= 0 && c.e.sameTeam(o.winner, 0);
    String title;
    if (over) {
      title = c.local
          ? 'الفايز ${c.nameOf(o.winner)}!'
          : userWon
              ? 'مبروك! كسبت اللعبة'
              : '${c.nameOf(o.winner)} كسب اللعبة';
    } else if (o.winner < 0) {
      title = 'الجولة اتقفلت وتعادل';
    } else if (o.blocked) {
      title = 'الجولة اتقفلت: ${c.nameOf(o.winner)} اقل نقط';
    } else {
      title = '${c.nameOf(o.winner)} خلّص احجاره';
    }
    return Container(
      color: const Color(0xCC000000),
      alignment: Alignment.center,
      child: Stack(alignment: Alignment.center, children: [
        if (userWon || (c.local && over)) const Positioned.fill(child: IgnorePointer(child: Confetti())),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.7, end: 1),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutBack,
          builder: (context, v, ch) => Transform.scale(scale: v, child: ch),
          child: Container(
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF5B3515), Color(0xFF2B160A)]),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: gold, width: 2),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(o.blocked ? Icons.block_rounded : Icons.emoji_events_rounded, color: gold, size: 54),
              const SizedBox(height: 8),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              if (o.winner >= 0)
                Text('+${o.points} نقطة', style: const TextStyle(color: gold, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              for (var p = 0; p < c.n; p++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    Expanded(
                        child: Text(c.nameOf(p),
                            style: TextStyle(
                                color: p == o.winner ? gold : Colors.white70, fontWeight: FontWeight.bold))),
                    Text('باقي ${o.pips[p]} نقطة   ', style: const TextStyle(color: Colors.white54, fontSize: 13)),
                    Text('${e.teamScore(p)}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
                  ]),
                ),
              if (over)
                Text('الهدف ${c.e.cfg.target} نقطة',
                    style: const TextStyle(color: Colors.white38, fontSize: 12)),
              const SizedBox(height: 16),
              Row(children: [
                if (over)
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white, side: const BorderSide(color: Color(0x88E9B949))),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('الرئيسية'),
                    ),
                  ),
                if (over) const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: woodDark),
                    onPressed: c.next,
                    child: Text(over ? 'لعبة جديدة' : 'الجولة الجاية',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}

class WoodBackground extends StatelessWidget {
  const WoodBackground({super.key});
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _WoodPainter());
}

class _WoodPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF4A2A12), Color(0xFF2B160A)],
          ).createShader(Offset.zero & size));
    final r = Random(7);
    final p = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = 1.4;
    for (var i = 0; i < 70; i++) {
      final y = r.nextDouble() * size.height;
      final x = r.nextDouble() * size.width;
      canvas.drawLine(Offset(x, y), Offset(x + 60 + r.nextDouble() * 220, y + r.nextDouble() * 4 - 2), p);
    }
    for (var y = 0.0; y < size.height; y += 110) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), Paint()..color = const Color(0x33000000)..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(_WoodPainter old) => false;
}

class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 4))..forward();
  final _r = Random(3);
  late final List<List<double>> _p = [
    for (var i = 0; i < 70; i++) [_r.nextDouble(), _r.nextDouble() * 0.5, 0.5 + _r.nextDouble(), _r.nextDouble() * 6]
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(painter: _ConfettiPainter(_p, _c.value)),
      );
}

class _ConfettiPainter extends CustomPainter {
  final List<List<double>> p;
  final double t;
  _ConfettiPainter(this.p, this.t);
  static const cols = [Color(0xFFE9B949), Color(0xFFD7263D), Color(0xFF2E9E5B), Color(0xFFFFFFFF), Color(0xFF3B82F6)];

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < p.length; i++) {
      final q = p[i];
      final y = (q[1] + t * q[2]) * size.height * 1.1 - 20;
      final x = q[0] * size.width + sin(t * 6 + q[3]) * 18;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * 8 + q[3]);
      canvas.drawRect(const Rect.fromLTWH(-4, -2, 8, 4), Paint()..color = cols[i % cols.length].withValues(alpha: (1 - t * 0.6)));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter o) => o.t != t;
}
