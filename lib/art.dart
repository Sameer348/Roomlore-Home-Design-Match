import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'game/board.dart';
import 'rooms/iso.dart' show light, dark;
import 'rooms/rooms.dart' show Who;

const ink = Color(0xFF1F3A3D), inkSoft = Color(0xFF4C6467), paper = Color(0xFFFFFBF2), sand = Color(0xFFF3E8D3), leaf = Color(0xFF23795A), coral = Color(0xFFE2604A), gold = Color(0xFFFFC145);

/// Lamp, cushion, plant, mug, paint, clock.
const tileColors = [Color(0xFFFFC02E), Color(0xFFEE5F86), Color(0xFF45AE5F), Color(0xFF3F9BE0), Color(0xFFF2793A), Color(0xFF8A67D0)];
const tileNames = ['lamps', 'cushions', 'plants', 'mugs', 'paint pots', 'clocks'];

Paint fill(Color k) => Paint()..color = k;
Paint line(Color k, double w) => Paint()..color = k..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;

/// A glossy toy-like shape: dark rim, shaded body, soft shine.
void _gloss(Canvas c, Path p, Color k, {double rim = .07}) {
  final b = p.getBounds();
  c.drawPath(p, line(dark(k, .38), rim * 2));
  c.drawPath(p, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [light(k, .38), k, dark(k, .16)], stops: const [0, .5, 1]).createShader(b));
}

Path _rr(double l, double t, double r, double b, double q) => Path()..addRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(q)));
void _shine(Canvas c, double x, double y, double w, double h, [double a = -.5]) {
  c.save();
  c.translate(x, y);
  c.rotate(a);
  c.drawOval(Rect.fromCenter(center: Offset.zero, width: w, height: h), fill(const Color(0xB3FFFFFF)));
  c.restore();
}

/// Tiles are drawn in a box from -1 to 1.
void _kind(Canvas c, int kind) {
  final k = tileColors[kind];
  switch (kind) {
    case 0:
      _gloss(c, _rr(-.1, .2, .1, .7, .05), const Color(0xFFB9713C));
      _gloss(c, _rr(-.42, .6, .42, .8, .1), const Color(0xFFB9713C));
      _gloss(c, Path()..moveTo(-.36, -.76)..lineTo(.36, -.76)..quadraticBezierTo(.42, -.76, .45, -.7)..lineTo(.76, .2)..quadraticBezierTo(.78, .32, .66, .32)..lineTo(-.66, .32)..quadraticBezierTo(-.78, .32, -.76, .2)..lineTo(-.45, -.7)..quadraticBezierTo(-.42, -.76, -.36, -.76)..close(), k);
      c.drawLine(const Offset(-.62, .16), const Offset(.62, .16), line(light(k, .55), .08));
      _shine(c, -.3, -.42, .2, .42, .3);
    case 1:
      _gloss(c, Path()..moveTo(-.72, -.72)..quadraticBezierTo(0, -.46, .72, -.72)..quadraticBezierTo(.46, 0, .72, .72)..quadraticBezierTo(0, .46, -.72, .72)..quadraticBezierTo(-.46, 0, -.72, -.72)..close(), k, rim: .09);
      for (final o in const [Offset(-.24, -.2), Offset(.24, -.2), Offset(0, .02), Offset(-.24, .24), Offset(.24, .24)]) {
        c.drawCircle(o, .065, fill(light(k, .6)));
      }
      _shine(c, -.38, -.42, .3, .13);
    case 2:
      for (final (a, s) in const [(-.95, .85), (.95, .85), (0.0, 1.05)]) {
        c.save();
        c.translate(0, .22);
        c.rotate(a);
        c.scale(s);
        _gloss(c, Path()..cubicTo(.46, -.2, .4, -.8, 0, -.98)..cubicTo(-.4, -.8, -.46, -.2, 0, 0)..close(), a == 0 ? light(k, .12) : k);
        c.drawLine(const Offset(0, -.1), const Offset(0, -.7), line(light(k, .5), .05));
        c.restore();
      }
      _gloss(c, Path()..moveTo(-.46, .2)..lineTo(.46, .2)..lineTo(.34, .8)..lineTo(-.34, .8)..close(), const Color(0xFFDB7C55));
      _gloss(c, _rr(-.52, .12, .52, .32, .06), const Color(0xFFE59067));
    case 3:
      c.drawArc(const Rect.fromLTRB(.24, -.28, .9, .42), -pi / 2, pi, false, line(dark(k, .38), .32));
      c.drawArc(const Rect.fromLTRB(.24, -.28, .9, .42), -pi / 2, pi, false, line(k, .18));
      _gloss(c, Path()..moveTo(-.72, -.5)..lineTo(.5, -.5)..lineTo(.5, .4)..quadraticBezierTo(.48, .74, .12, .74)..lineTo(-.34, .74)..quadraticBezierTo(-.7, .74, -.72, .4)..close(), k);
      c.drawOval(const Rect.fromLTRB(-.72, -.68, .5, -.34), fill(light(k, .6)));
      c.drawOval(const Rect.fromLTRB(-.6, -.62, .38, -.38), fill(const Color(0xFF7A4B32)));
      c.drawPath(Path()..moveTo(-.11, .42)..cubicTo(-.6, .1, -.34, -.22, -.11, .02)..cubicTo(.12, -.22, .38, .1, -.11, .42), fill(paper));
    case 4:
      c.drawArc(const Rect.fromLTRB(-.6, -.95, .6, .25), pi, pi, false, line(const Color(0xFF6D7C84), .09));
      _gloss(c, _rr(-.64, -.42, .64, .78, .14), const Color(0xFFDDE4E6));
      c.drawPath(_rr(-.64, -.02, .64, .5, .02), fill(k));
      _gloss(c, Path()..addOval(const Rect.fromLTRB(-.68, -.6, .68, -.22)), k);
      c.drawPath(Path()..moveTo(-.44, -.3)..lineTo(-.44, .16)..arcToPoint(const Offset(-.2, .16), radius: const Radius.circular(.12), clockwise: false)..lineTo(-.2, -.26)..close(), fill(k));
      _shine(c, -.2, -.45, .4, .1, 0);
    case 5:
      for (final s in const [-1.0, 1.0]) {
        _gloss(c, Path()..addOval(Rect.fromCircle(center: Offset(.42 * s, -.6), radius: .22)), k);
        c.drawLine(Offset(.36 * s, .56), Offset(.5 * s, .78), line(dark(k, .38), .16));
      }
      _gloss(c, Path()..addOval(Rect.fromCircle(center: const Offset(0, .04), radius: .7)), k, rim: .08);
      c.drawCircle(const Offset(0, .04), .5, fill(paper));
      c.drawLine(const Offset(0, .04), const Offset(0, -.28), line(ink, .1));
      c.drawLine(const Offset(0, .04), const Offset(.24, .16), line(ink, .1));
      c.drawCircle(const Offset(0, .04), .07, fill(coral));
  }
}

void _power(Canvas c, Power p) {
  switch (p) {
    case Power.none:
      break;
    case Power.row || Power.col:
      c.save();
      if (p == Power.col) c.rotate(pi / 2);
      // A paint roller with arrows for its direction.
      _gloss(c, _rr(-.5, -.42, .5, .42, .16), const Color(0xFF2FB5A5), rim: .08);
      for (final x in const [-.2, .05, .3]) {
        c.drawLine(Offset(x, -.36), Offset(x, .36), line(const Color(0x66FFFFFF), .07));
      }
      for (final s in const [-1.0, 1.0]) {
        _gloss(c, Path()..addPolygon([Offset(.92 * s, 0), Offset(.6 * s, -.34), Offset(.6 * s, .34)], true), gold);
      }
      c.restore();
    case Power.bomb:
      _gloss(c, Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: .74)), const Color(0xFF3B4A78), rim: .08);
      for (final (n, k) in [coral, gold, const Color(0xFF2FB5A5), const Color(0xFFEE5F86)].indexed) {
        final a = n * pi / 2 + .5;
        c.drawCircle(Offset(cos(a), sin(a)) * .36, .2, fill(k));
      }
      c.drawCircle(Offset.zero, .17, fill(paper));
      _shine(c, -.36, -.46, .32, .14);
    case Power.rainbow:
      // A fan of colour swatches.
      for (var n = 0; n < 6; n++) {
        c.save();
        c.translate(0, .62);
        c.rotate((n - 2.5) * .42);
        _gloss(c, _rr(-.19, -1.32, .19, .1, .09), tileColors[const [3, 2, 0, 4, 1, 5][n]], rim: .05);
        c.restore();
      }
      c.drawCircle(const Offset(0, .56), .15, fill(dark(gold, .4)));
      c.drawCircle(const Offset(0, .56), .1, fill(gold));
  }
}

final _cache = <Object, ui.Picture>{};
ui.Picture _record(Object key, void Function(Canvas) draw) => _cache.putIfAbsent(key, () {
  final r = ui.PictureRecorder();
  draw(Canvas(r));
  return r.endRecording();
});

/// Draws a tile centred on [o] with half-width [s].
void drawTile(Canvas c, Offset o, double s, int kind, Power power, {double sx = 1, double sy = 1, double turn = 0}) {
  c.save();
  c.translate(o.dx, o.dy);
  if (turn != 0) c.rotate(turn);
  c.scale(s * sx, s * sy);
  c.drawPicture(_record((kind, power), (c) => power == Power.none ? _kind(c, kind) : _power(c, power)));
  c.restore();
}

void drawBox(Canvas c, Offset o, double s, int hits) {
  c.save();
  c.translate(o.dx, o.dy);
  c.scale(s);
  c.drawPicture(_record('box$hits', (c) {
    const k = Color(0xFFD9A268);
    _gloss(c, _rr(-.86, -.86, .86, .86, .14), k);
    c.drawPath(_rr(-.86, -.86, .86, -.36, .14), fill(light(k, .22)));
    c.drawRect(const Rect.fromLTRB(-.22, -.86, .22, .86), fill(const Color(0xFFF4DDB2)));
    c.drawLine(const Offset(-.84, -.36), const Offset(.84, -.36), line(dark(k, .25), .06));
    if (hits > 1) {
      for (final s in const [-1.0, 1.0]) {
        c.drawLine(Offset(-.84 * s, -.84), Offset(.84 * s, .84), line(dark(k, .5), .24));
        c.drawLine(Offset(-.84 * s, -.84), Offset(.84 * s, .84), line(const Color(0xFF9FB3BC), .15));
      }
      c.drawCircle(Offset.zero, .2, fill(gold));
    } else {
      for (final x in const [.42, .6]) {
        c.drawPath(Path()..moveTo(x, .66)..lineTo(x, .28)..moveTo(x - .08, .38)..lineTo(x, .26)..lineTo(x + .08, .38), line(dark(k, .4), .05));
      }
    }
  }));
  c.restore();
}

void drawDust(Canvas c, Offset o, double s, int hits) {
  c.save();
  c.translate(o.dx, o.dy);
  c.scale(s);
  c.drawPicture(_record('dust$hits', (c) {
    c.drawPath(_rr(-.96, -.96, .96, .96, .22), fill(hits > 1 ? const Color(0xFF8C7B70) : const Color(0xFFBDAE9F)));
    final r = Random(hits);
    for (var n = 0; n < 10; n++) {
      c.drawCircle(Offset(r.nextDouble() * 1.5 - .75, r.nextDouble() * 1.5 - .75), .07 + r.nextDouble() * .15, fill(const Color(0x33FFFFFF)));
    }
    c.drawArc(const Rect.fromLTRB(-1.3, -1.3, -.2, -.2), 0, pi / 2, false, line(const Color(0x88FFFFFF), .04));
    c.drawArc(const Rect.fromLTRB(-1.6, -1.6, .1, .1), 0, pi / 2, false, line(const Color(0x88FFFFFF), .04));
  }));
  c.restore();
}

void drawTape(Canvas c, Offset o, double s) {
  c.save();
  c.translate(o.dx, o.dy);
  c.scale(s);
  c.drawPicture(_record('tape', (c) {
    for (final a in const [pi / 4, -pi / 4]) {
      c.save();
      c.rotate(a);
      final strip = _rr(-1.12, -.17, 1.12, .17, .03);
      c.drawPath(strip.shift(const Offset(0, .04)), fill(const Color(0x44000000)));
      c.drawPath(strip, fill(const Color(0xE6F3D9A0)));
      for (var x = -1.0; x < 1.1; x += .22) {
        c.drawLine(Offset(x, -.13), Offset(x + .1, .13), line(const Color(0x66B98A45), .04));
      }
      c.restore();
    }
  }));
  c.restore();
}

/// Small pictures for goals and prices.
class Mini extends StatelessWidget {
  const Mini.goal(this.goal, this.kind, {super.key, this.size = 34}) : coin = false;
  const Mini.coin({super.key, this.size = 24}) : goal = GoalType.tile, kind = 0, coin = true;
  final GoalType goal;
  final int kind;
  final bool coin;
  final double size;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _MiniPaint(this));
}

class _MiniPaint extends CustomPainter {
  const _MiniPaint(this.m);
  final Mini m;
  @override
  void paint(Canvas c, Size z) {
    final o = z.center(Offset.zero), s = z.width / 2;
    if (m.coin) return drawCoin(c, o, s);
    switch (m.goal) {
      case GoalType.tile:
        drawTile(c, o, s, m.kind, Power.none);
      case GoalType.box:
        drawBox(c, o, s, 1);
      case GoalType.dust:
        drawDust(c, o, s, 1);
    }
  }

  @override
  bool shouldRepaint(_MiniPaint o) => o.m.kind != m.kind || o.m.goal != m.goal;
}

void drawCoin(Canvas c, Offset o, double s) {
  c.save();
  c.translate(o.dx, o.dy);
  c.scale(s);
  c.drawPicture(_record('coin', (c) {
    _gloss(c, Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: .84)), gold, rim: .07);
    c.drawCircle(Offset.zero, .62, line(dark(gold, .22), .07));
    // A little house.
    c.drawPath(Path()..addPolygon(const [Offset(0, -.44), Offset(.44, -.04), Offset(.3, -.04), Offset(.3, .36), Offset(-.3, .36), Offset(-.3, -.04), Offset(-.44, -.04)], true), fill(dark(gold, .34)));
    c.drawRect(const Rect.fromLTRB(-.09, .06, .09, .36), fill(gold));
  }));
  c.restore();
}

/// Mira and Theo, from the chest up, in a box from (-1, -1.3) to (1, 1).
void drawPerson(Canvas c, Who who, {bool blink = false}) {
  final mira = who == Who.mira;
  final skin = mira ? const Color(0xFFB97850) : const Color(0xFFF3C39F), hair = mira ? const Color(0xFF33232E) : const Color(0xFFB5562C), top = mira ? const Color(0xFFF7F0E2) : const Color(0xFF3F8F78);
  // Hair behind the head.
  if (mira) {
    for (final (x, y, r) in const [(-.52, -.52, .34), (.52, -.52, .34), (-.62, -.12, .32), (.62, -.12, .32), (-.5, .2, .28), (.5, .2, .28), (0.0, -.8, .42), (-.32, -.76, .34), (.32, -.76, .34)]) {
      c.drawCircle(Offset(x, y), r, fill(hair));
    }
    c.drawCircle(const Offset(.12, -1.14), .24, fill(hair));
  }
  // Shoulders.
  c.drawPath(Path()..moveTo(-.95, 1)..cubicTo(-.95, .56, -.6, .46, -.26, .42)..lineTo(.26, .42)..cubicTo(.6, .46, .95, .56, .95, 1)..close(), fill(top));
  if (mira) {
    c.drawPath(_rr(-.42, .66, .42, 1.02, .08), fill(const Color(0xFFE8A92F)));
    for (final s in const [-1.0, 1.0]) {
      c.drawLine(Offset(.34 * s, .74), Offset(.44 * s, .47), line(const Color(0xFFE8A92F), .14));
      c.drawCircle(Offset(.34 * s, .75), .05, fill(paper));
    }
  } else {
    for (var y = .62; y < 1; y += .13) {
      c.drawLine(Offset(-.8, y + .05), Offset(.8, y + .05), line(const Color(0xFF57A78F), .035));
    }
    c.drawPath(Path()..moveTo(-.3, .42)..quadraticBezierTo(0, .7, .3, .42), line(const Color(0xFF2F7460), .13));
  }
  // Neck and head.
  c.drawPath(Path()..moveTo(-.18, .16)..lineTo(.18, .16)..lineTo(.2, .46)..quadraticBezierTo(0, .62, -.2, .46)..close(), fill(dark(skin, .12)));
  for (final s in const [-1.0, 1.0]) {
    c.drawCircle(Offset(.53 * s, -.14), .11, fill(dark(skin, .06)));
  }
  c.drawPath(Path()..moveTo(-.52, -.3)..cubicTo(-.54, .16, -.3, .4, 0, .4)..cubicTo(.3, .4, .54, .16, .52, -.3)..cubicTo(.5, -.86, -.5, -.86, -.52, -.3)..close(), fill(skin));
  if (!mira) {
    c.drawPath(Path()..moveTo(-.53, -.18)..cubicTo(-.56, .28, -.28, .5, 0, .5)..cubicTo(.28, .5, .56, .28, .53, -.18)..cubicTo(.42, .06, .28, .02, 0, .04)..cubicTo(-.28, .02, -.42, .06, -.53, -.18)..close(), fill(hair));
  }
  // Fringe.
  if (mira) {
    c.drawPath(Path()..moveTo(-.55, -.26)..cubicTo(-.6, -.8, -.2, -.92, .06, -.86)..cubicTo(.44, -.86, .58, -.56, .55, -.26)..cubicTo(.4, -.36, .34, -.56, .2, -.6)..cubicTo(0, -.42, -.34, -.44, -.55, -.26)..close(), fill(hair));
    c.drawLine(const Offset(.0, -1.02), const Offset(.52, -1.3), line(const Color(0xFFFFC145), .09));
    c.drawLine(const Offset(.5, -1.29), const Offset(.56, -1.32), line(ink, .06));
  } else {
    c.drawPath(Path()..moveTo(-.56, -.2)..cubicTo(-.66, -.72, -.4, -.98, -.06, -.92)..cubicTo(.1, -1.08, .4, -.96, .46, -.8)..cubicTo(.62, -.7, .6, -.4, .55, -.2)..cubicTo(.5, -.4, .44, -.5, .3, -.56)..cubicTo(.06, -.5, -.2, -.5, -.34, -.6)..cubicTo(-.46, -.46, -.5, -.36, -.56, -.2)..close(), fill(hair));
  }
  // Face.
  for (final s in const [-1.0, 1.0]) {
    final e = Offset(.21 * s, -.17);
    if (blink) {
      c.drawArc(Rect.fromCircle(center: e, radius: .08), .2, pi - .4, false, line(ink, .035));
    } else {
      c.drawOval(Rect.fromCenter(center: e, width: .125, height: .165), fill(const Color(0xFF2B2028)));
      c.drawCircle(e + const Offset(.025, -.035), .03, fill(paper));
    }
    c.drawPath(Path()..moveTo(e.dx - .1, -.35 + (s < 0 ? .015 : -.01))..quadraticBezierTo(e.dx, -.41, e.dx + .1, -.35 + (s < 0 ? -.01 : .015)), line(hair, .04));
    c.drawCircle(Offset(.34 * s, .02), .09, fill(const Color(0x40E2604A)));
    if (!mira) c.drawCircle(e, .165, line(const Color(0xFF3B4A78), .035));
  }
  if (!mira) c.drawLine(const Offset(-.05, -.18), const Offset(.05, -.18), line(const Color(0xFF3B4A78), .035));
  c.drawPath(Path()..moveTo(-.03, -.02)..quadraticBezierTo(.05, .03, .04, -.05), line(dark(skin, .3), .035));
  final smile = Path()..moveTo(-.15, .14)..quadraticBezierTo(0, .32, .15, .14)..quadraticBezierTo(0, .18, -.15, .14)..close();
  c.drawPath(smile, fill(const Color(0xFF7A2E33)));
  c.drawPath(smile, line(const Color(0xFF7A2E33), .025));
  if (mira) {
    for (final s in const [-1.0, 1.0]) {
      c.drawCircle(Offset(.55 * s, .04), .06, fill(coral));
    }
  }
}
