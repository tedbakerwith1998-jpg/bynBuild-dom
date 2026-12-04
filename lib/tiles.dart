import 'dart:math';

import 'package:material_ui/material_ui.dart';

const _pipPos = <int, List<Offset>>{
  0: [],
  1: [Offset(.5, .5)],
  2: [Offset(.27, .27), Offset(.73, .73)],
  3: [Offset(.27, .27), Offset(.5, .5), Offset(.73, .73)],
  4: [Offset(.27, .27), Offset(.73, .27), Offset(.27, .73), Offset(.73, .73)],
  5: [Offset(.27, .27), Offset(.73, .27), Offset(.5, .5), Offset(.27, .73), Offset(.73, .73)],
  6: [Offset(.27, .25), Offset(.73, .25), Offset(.27, .5), Offset(.73, .5), Offset(.27, .75), Offset(.73, .75)],
};

class TilePainter extends CustomPainter {
  final int a;
  final int b;
  final bool vertical;
  final bool dim;
  const TilePainter(this.a, this.b, {this.vertical = false, this.dim = false});

  @override
  void paint(Canvas canvas, Size size) {
    var s = size;
    canvas.save();
    if (vertical) {
      canvas.translate(size.width, 0);
      canvas.rotate(pi / 2);
      s = Size(size.height, size.width);
    }
    final rr = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(s.height * 0.2));
    canvas.drawRRect(
        rr.shift(Offset(0, s.height * 0.06)), Paint()..color = const Color(0x66000000));
    canvas.drawRRect(
        rr,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFDF4), Color(0xFFEDE3C8)],
          ).createShader(Offset.zero & s));
    canvas.drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1, s.height * 0.035)
          ..color = const Color(0xFF3A2A18));
    final mid = Paint()
      ..color = const Color(0xFF3A2A18)
      ..strokeWidth = max(1, s.height * 0.04);
    canvas.drawLine(Offset(s.width / 2, s.height * 0.16), Offset(s.width / 2, s.height * 0.84), mid);
    for (var k = 0; k < 2; k++) {
      final v = k == 0 ? a : b;
      final r = s.height * 0.085;
      for (final p in _pipPos[v]!) {
        final c = Offset(k * s.width / 2 + p.dx * s.width / 2, p.dy * s.height);
        canvas.drawCircle(c, r, Paint()..color = v == 0 ? const Color(0x00000000) : const Color(0xFF1B1B1B));
        canvas.drawCircle(c.translate(-r * .3, -r * .3), r * .3, Paint()..color = const Color(0x55FFFFFF));
      }
    }
    if (dim) canvas.drawRRect(rr, Paint()..color = const Color(0x77201008));
    canvas.restore();
  }

  @override
  bool shouldRepaint(TilePainter o) => o.a != a || o.b != b || o.vertical != vertical || o.dim != dim;
}

class TileView extends StatelessWidget {
  final int a;
  final int b;
  final double long;
  final bool vertical;
  final bool dim;
  final bool glow;
  const TileView(this.a, this.b,
      {super.key, required this.long, this.vertical = false, this.dim = false, this.glow = false});

  @override
  Widget build(BuildContext context) {
    final w = vertical ? long / 2 : long;
    final h = vertical ? long : long / 2;
    return Container(
      width: w,
      height: h,
      decoration: glow
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(long * 0.1),
              boxShadow: const [BoxShadow(color: Color(0xCCFFC83D), blurRadius: 10, spreadRadius: 1)])
          : null,
      child: CustomPaint(painter: TilePainter(a, b, vertical: vertical, dim: dim)),
    );
  }
}

class BackTile extends StatelessWidget {
  final double w;
  const BackTile({super.key, this.w = 16});

  @override
  Widget build(BuildContext context) => Container(
        width: w,
        height: w * 2,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(w * .25),
          gradient: const LinearGradient(colors: [Color(0xFF8B5A2B), Color(0xFF5A3716)]),
          border: Border.all(color: const Color(0xFFE9B949), width: 1),
        ),
      );
}
