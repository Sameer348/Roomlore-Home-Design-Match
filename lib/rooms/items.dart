import 'dart:math';
import 'package:flutter/painting.dart';
import 'iso.dart';

const wood = Color(0xFFC98A54), oak = Color(0xFFE0B27C), walnut = Color(0xFF7A4B32), white = Color(0xFFFBF6EC), brass = Color(0xFFE3B04B), steel = Color(0xFFB9C4CC), black = Color(0xFF3A3540);
const leafGreen = Color(0xFF4E9A5B), clay = Color(0xFFD9785A);

enum Wall { panel, stripe, leaf, brick, tile, dots, arch, plain }

enum Ground { planks, herring, check, hex, carpet, terrazzo }

/// Both walls, their skirting, and on an unloved room the cracks.
void walls(Iso i, Wall w, Color base, Color accent, {Color trim = white}) {
  for (final right in const [false, true]) {
    void draw() => i.face(0, 0, 7, (c) {
      c.clipRect(const Rect.fromLTWH(0, 0, 10, 7));
      final k = right ? base : dark(base, .09), a = right ? accent : dark(accent, .09), t = right ? trim : dark(trim, .09);
      c.drawRect(const Rect.fromLTWH(0, 0, 10, 7), Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [i.tint(light(k, .1)), i.tint(dark(k, .06))]).createShader(const Rect.fromLTWH(0, 0, 10, 7)));
      switch (w) {
        case Wall.panel:
          c.drawRect(const Rect.fromLTWH(0, 4.1, 10, 2.9), i.fill(a));
          for (var x = .25; x < 10; x += 1.4) {
            c.drawRRect(rr(x, 4.55, 1.1, 1.75, .06), i.fill(dark(a, .07)));
            c.drawRRect(rr(x + .07, 4.65, 1.03, 1.65, .06), i.fill(light(a, .14)));
          }
          c.drawRect(const Rect.fromLTWH(0, 4, 10, .2), i.fill(t));
        case Wall.stripe:
          for (var x = 0.0; x < 10; x += 1) {
            c.drawRect(Rect.fromLTWH(x, 0, .5, 7), i.fill(a));
          }
        case Wall.leaf:
          for (var r = 0; r < 8; r++) {
            for (var q = 0; q < 9; q++) {
              c.save();
              c.translate(q * 1.2 + (r.isOdd ? .75 : .15), r * .95 + .4);
              c.rotate(r.isOdd ? .6 : -.6);
              for (final s in const [-1.0, 1.0]) {
                c.drawPath(Path()..quadraticBezierTo(.3 * s, -.1, .1 * s, -.45)..quadraticBezierTo(-.05 * s, -.2, 0, 0), i.fill(a));
              }
              c.drawLine(Offset.zero, const Offset(0, .3), i.line(a, .05));
              c.restore();
            }
          }
        case Wall.brick || Wall.tile:
          final b = w == Wall.brick, h = b ? .42 : .7, l = b ? 1.1 : .7;
          for (var r = 0; r * h < 7; r++) {
            for (var x = b && r.isOdd ? -l / 2 : 0.0; x < 10; x += l) {
              final n = (r * 7 + (x * 10).round() * 3) % 5;
              c.drawRRect(rr(x + .03, r * h + .03, l - .06, h - .06, .04), i.fill(b ? Color.lerp(k, a, n / 6)! : (r * h > 2.7 ? light(a, n * .05) : light(k, .2))));
            }
          }
          if (!b) c.drawRect(const Rect.fromLTWH(0, 2.62, 10, .18), i.fill(t));
        case Wall.dots:
          for (var r = 0; r < 10; r++) {
            for (var x = r.isOdd ? .9 : .4; x < 10; x += 1) {
              c.drawCircle(Offset(x, r * .75 + .35), .11, i.fill(a));
            }
          }
        case Wall.arch:
          c.drawPath(Path()..moveTo(0, 5)..cubicTo(2, 3.4, 3.4, 5.6, 5.4, 4.3)..cubicTo(7, 3.2, 8.6, 4.8, 10, 3.6)..lineTo(10, 7)..lineTo(0, 7)..close(), i.fill(a));
          c.drawCircle(const Offset(7.8, 2.2), 1.2, i.fill(light(a, .3)));
        case Wall.plain:
          c.drawRect(const Rect.fromLTWH(0, 0, 10, 1), i.fill(a));
      }
      c.drawRect(const Rect.fromLTWH(0, 6.55, 10, .45), i.fill(t));
      c.drawRect(const Rect.fromLTWH(0, 6.55, 10, .07), i.fill(light(t, .5)));
      if (i.drab) _cracks(c, right ? 4 : 9);
      // The corner is a little darker, which gives the room its depth.
      c.drawRect(const Rect.fromLTWH(0, 0, 3, 7), Paint()..shader = const LinearGradient(colors: [Color(0x332A1B3D), Color(0x002A1B3D)]).createShader(const Rect.fromLTWH(0, 0, 3, 7)));
    });
    right ? draw() : i.turn(draw);
  }
  // Tops of the walls.
  final t = light(trim, .2);
  i.poly([Iso.at(0, 0, 7), Iso.at(10, 0, 7), Iso.at(10, -.35, 7), Iso.at(-.35, -.35, 7), Iso.at(-.35, 10, 7), Iso.at(0, 10, 7)], t);
  i.poly([Iso.at(10, 0, 7), Iso.at(10, -.35, 7), Iso.at(10, -.35, 0), Iso.at(10, 0, 0)], dark(base, .3));
  i.poly([Iso.at(0, 10, 7), Iso.at(-.35, 10, 7), Iso.at(-.35, 10, 0), Iso.at(0, 10, 0)], dark(base, .16));
}

void _cracks(Canvas c, int seed) {
  final r = Random(seed);
  for (var n = 0; n < 4; n++) {
    var o = Offset(1.2 + n * 2.3 + r.nextDouble(), r.nextDouble() * 2.4);
    if (n.isEven) {
      final patch = Path()..addPolygon([for (var a = 0; a < 9; a++) o + Offset(cos(a * .7) * (.5 + r.nextDouble() * .5), sin(a * .7) * (.4 + r.nextDouble() * .5) + .6)], true);
      c.drawPath(patch, Paint()..color = const Color(0xFFA39178));
      c.drawPath(patch, Paint()..color = const Color(0x55402F2A)..style = PaintingStyle.stroke..strokeWidth = .05);
    }
    final p = Path()..moveTo(o.dx, o.dy);
    for (var k = 0; k < 6; k++) {
      o += Offset(r.nextDouble() * .7 - .35, .25 + r.nextDouble() * .4);
      p.lineTo(o.dx, o.dy);
    }
    c.drawPath(p, Paint()..color = const Color(0x99402F2A)..style = PaintingStyle.stroke..strokeWidth = .05);
  }
}

void ground(Iso i, Ground g, Color a, Color b) {
  i.poly([Iso.at(10, 0), Iso.at(10, 10), Iso.at(10, 10, -.5), Iso.at(10, 0, -.5)], dark(a, .38));
  i.poly([Iso.at(0, 10), Iso.at(10, 10), Iso.at(10, 10, -.5), Iso.at(0, 10, -.5)], dark(a, .24));
  i.flat(0, 0, 0, (c) {
    c.clipRect(const Rect.fromLTWH(0, 0, 10, 10));
    c.drawRect(const Rect.fromLTWH(0, 0, 10, 10), i.fill(a));
    switch (g) {
      case Ground.planks:
        for (var y = 0; y < 13; y++) {
          for (var x = -(y * 1.7 % 3.4); x < 10; x += 3.4) {
            c.drawRect(Rect.fromLTWH(x + .03, y * .8 + .03, 3.34, .74), i.fill(Color.lerp(a, b, ((y * 5 + (x * 3).round()) % 4) / 4)!));
            c.drawLine(Offset(x + .4, y * .8 + .4), Offset(x + 2.2, y * .8 + .4), i.line(dark(a, .12), .03));
          }
        }
      case Ground.herring:
        for (var y = -1; y < 12; y++) {
          for (var x = 0; x < 8; x++) {
            for (final s in const [0, 1]) {
              c.drawPath(Path()..addPolygon([for (final (u, v) in s == 0 ? const [(0.0, 0.0), (.7, .7), (.7, 1.5), (0.0, .8)] : const [(.7, .7), (1.4, 0.0), (1.4, .8), (.7, 1.5)]) Offset(x * 1.4 + u, y * .8 + v)], true)
                , i.fill(Color.lerp(a, b, (s == 0 ? 0 : .6) + ((x * 3 + y * 2) % 3) * .13)!));
            }
          }
        }
      case Ground.check:
        for (var y = 0; y < 8; y++) {
          for (var x = 0; x < 8; x++) {
            c.drawRect(Rect.fromLTWH(x * 1.25 + .02, y * 1.25 + .02, 1.21, 1.21), i.fill((x + y).isEven ? a : b));
          }
        }
      case Ground.hex:
        for (var y = 0; y < 13; y++) {
          for (var x = 0; x < 11; x++) {
            final o = Offset(x * 1.04 + (y.isOdd ? .52 : 0), y * .9);
            c.drawPath(Path()..addPolygon([for (var n = 0; n < 6; n++) o + Offset(sin(n * pi / 3), cos(n * pi / 3)) * .56], true), i.fill((x + y * 2) % 5 == 0 ? b : light(a, (x * y % 3) * .08)));
          }
        }
      case Ground.carpet:
        final r = Random(2);
        for (var n = 0; n < 500; n++) {
          c.drawCircle(Offset(r.nextDouble() * 10, r.nextDouble() * 10), .06, i.fill(b.withValues(alpha: .5)));
        }
      case Ground.terrazzo:
        final r = Random(4), ks = [b, clay, const Color(0xFF6FA8A0), brass];
        for (var n = 0; n < 190; n++) {
          final o = Offset(r.nextDouble() * 10, r.nextDouble() * 10);
          c.drawPath(Path()..addPolygon([for (var q = 0; q < 5; q++) o + Offset(cos(q * 1.25), sin(q * 1.25)) * (.08 + r.nextDouble() * .16)], true), i.fill(ks[n % 4]));
        }
    }
    if (i.drab) {
      final r = Random(7);
      for (var n = 0; n < 5; n++) {
        c.drawRect(Rect.fromLTWH(r.nextDouble() * 8, (r.nextInt(12)) * .8 + .03, 1.2 + r.nextDouble(), .72), Paint()..color = const Color(0xFF3B2C2C));
      }
      for (var n = 0; n < 9; n++) {
        c.drawOval(Rect.fromCenter(center: Offset(r.nextDouble() * 10, r.nextDouble() * 10), width: 1.5, height: 1), Paint()..color = const Color(0x22402F2A));
      }
    }
    // Soft shade along both walls.
    for (final horizontal in const [true, false]) {
      final rect = horizontal ? const Rect.fromLTWH(0, 0, 10, 1.4) : const Rect.fromLTWH(0, 0, 1.4, 10);
      c.drawRect(rect, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: horizontal ? Alignment.bottomLeft : Alignment.topRight, colors: const [Color(0x442A1B3D), Color(0x002A1B3D)]).createShader(rect));
    }
  });
}

/// A window on the wall: sky, hills, frame, curtains, and its light on the floor.
void window(Iso i, double x, double w, Color frame, Color cloth, {int style = 0, double z = 6.1, double h = 3.5, bool beam = true}) {
  i.face(x, 0, z, (c) {
    final r = Path()..addRRect(style == 1 ? RRect.fromRectAndCorners(Rect.fromLTWH(0, 0, w, h), topLeft: Radius.circular(w / 2), topRight: Radius.circular(w / 2)) : rr(0, 0, w, h, .12));
    c.drawPath(r.shift(const Offset(.08, .12)), Paint()..color = const Color(0x332A1B3D));
    c.save();
    c.clipPath(r);
    c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: i.drab ? const [Color(0xFF8C9599), Color(0xFFB0AA9C)] : const [Color(0xFF7CC8EE), Color(0xFFE9F7EE)]).createShader(Rect.fromLTWH(0, 0, w, h)));
    c.drawCircle(Offset(w * .72, h * .28), .32, i.fill(const Color(0xFFFFF0B8)));
    for (final (dx, k) in const [(-.2, Color(0xFF9CD3A0)), (.55, Color(0xFF6DB57C))]) {
      c.drawOval(Rect.fromLTWH(w * dx, h * .66, w * 1.1, h), i.fill(k));
    }
    c.restore();
    c.drawPath(r, i.line(frame, .26));
    c.drawLine(Offset(w / 2, 0), Offset(w / 2, h), i.line(frame, .13));
    if (style != 2) c.drawLine(Offset(0, h * .45), Offset(w, h * .45), i.line(frame, .13));
    c.drawRRect(rr(-.3, h, w + .6, .24, .06), i.fill(light(frame, .2)));
    if (style == 2) {
      // A pleated blind.
      for (var n = 0; n < 4; n++) {
        c.drawRRect(rr(-.1, -.15 + n * .32, w + .2, .34, .05), i.fill(n.isEven ? cloth : dark(cloth, .1)));
      }
      return;
    }
    c.drawLine(Offset(-.7, -.35), Offset(w + .7, -.35), i.line(brass, .12));
    for (final s in const [0, 1]) {
      c.save();
      if (s == 1) c..translate(w, 0)..scale(-1, 1);
      final edge = Path()..moveTo(-.65, -.3)..lineTo(w * .3, -.3)..cubicTo(w * .28, h * .4, w * .05, h * .55, -.05, h * .62)..lineTo(.1, h + .6)..lineTo(-.7, h + .6)..close();
      c.drawPath(edge, i.fill(cloth));
      c.save();
      c.clipPath(edge);
      for (var n = 0; n < 5; n++) {
        c.drawLine(Offset(-.5 + n * .3, -.3), Offset(-.55 + n * .14, h + .6), i.line(dark(cloth, .13), .07));
      }
      c.restore();
      c.drawLine(Offset(-.65, h * .62), Offset(.02, h * .6), i.line(brass, .12));
      c.restore();
    }
  });
  if (i.drab || !beam) return;
  i.flat(x, 1.2, 0, (c) {
    for (final s in [0.0, w / 2 + .06]) {
      c.drawPath(Path()..addPolygon([Offset(s + .6, 0), Offset(s + w / 2 + .5, 0), Offset(s + w / 2 + 2, 4), Offset(s + 2.1, 4)], true), Paint()..color = const Color(0x30FFF3C4)..blendMode = BlendMode.plus);
    }
  });
}

void picture(Iso i, double x, double z, double w, double h, Color frame, Color a, Color b, int style) => i.face(x, 0, z, (c) {
  c.drawRRect(rr(.08, .12, w, h, .06), Paint()..color = const Color(0x442A1B3D));
  c.drawRRect(rr(0, 0, w, h, .06), i.fill(frame));
  final q = Rect.fromLTWH(.14, .14, w - .28, h - .28);
  c.save();
  c.clipRect(q);
  c.drawRect(q, i.fill(style == 1 ? white : light(a, .45)));
  switch (style % 3) {
    case 0:
      c.drawCircle(Offset(w * .62, h * .36), min(w, h) * .17, i.fill(b));
      c.drawPath(Path()..moveTo(0, h * .7)..quadraticBezierTo(w * .3, h * .35, w * .6, h * .75)..quadraticBezierTo(w * .8, h * .55, w, h * .65)..lineTo(w, h)..lineTo(0, h)..close(), i.fill(a));
      c.drawPath(Path()..moveTo(0, h * .9)..quadraticBezierTo(w * .5, h * .6, w, h * .88)..lineTo(w, h)..lineTo(0, h)..close(), i.fill(dark(a, .25)));
    case 1:
      for (final s in const [-1.0, 0.0, 1.0]) {
        c.drawLine(Offset(w / 2, h * .85), Offset(w / 2 + s * w * .22, h * .35), i.line(leafGreen, .07));
        c.drawCircle(Offset(w / 2 + s * w * .22, h * (.33 - (s == 0 ? .06 : 0))), min(w, h) * .14, i.fill(s == 0 ? a : b));
      }
      c.drawPath(Path()..addPolygon([Offset(w * .36, h * .68), Offset(w * .64, h * .68), Offset(w * .58, h), Offset(w * .42, h)], true), i.fill(dark(a, .2)));
    case 2:
      c.drawRect(Rect.fromLTWH(w * .14, h * .2, w * .4, h * .5), i.fill(a));
      c.drawCircle(Offset(w * .62, h * .6), min(w, h) * .25, i.fill(b));
      c.drawPath(Path()..addPolygon([Offset(w * .5, h * .16), Offset(w * .84, h * .2), Offset(w * .68, h * .46)], true), i.fill(dark(a, .35)));
  }
  c.restore();
});

void rug(Iso i, double x, double y, double w, double d, Color a, Color b, int style) => i.flat(x, y, .02, (c) {
  final r = Rect.fromLTWH(0, 0, w, d);
  if (style == 1) {
    c.drawOval(r.shift(const Offset(.08, .08)), Paint()..color = const Color(0x332A1B3D));
    for (var n = 0; n < 5; n++) {
      c.drawOval(r.deflate(n * min(w, d) * .1), i.fill(n.isEven ? a : b));
    }
    return;
  }
  c.drawRRect(rr(.08, .08, w, d, .15), Paint()..color = const Color(0x332A1B3D));
  for (var y = .1; y < d; y += .22) {
    c.drawLine(Offset(-.18, y), Offset(w + .18, y), i.line(light(b, .4), .07));
  }
  c.drawRRect(rr(0, 0, w, d, .12), i.fill(a));
  c.drawRRect(rr(.3, .3, w - .6, d - .6, .1), i.line(b, .12));
  c.save();
  c.clipRect(r.deflate(.45));
  if (style == 0) {
    for (var u = .5; u < w; u += 1.1) {
      for (var v = .5; v < d; v += 1.1) {
        c.drawPath(Path()..addPolygon([Offset(u + .5, v), Offset(u + 1, v + .5), Offset(u + .5, v + 1), Offset(u, v + .5)], true), i.fill(b));
        c.drawCircle(Offset(u + .5, v + .5), .16, i.fill(light(a, .4)));
      }
    }
  } else {
    for (var u = .6; u < w; u += .8) {
      c.drawLine(Offset(u, 0), Offset(u, d), i.line(b, .26));
    }
  }
  c.restore();
});

void _legs(Iso i, double x, double y, double w, double d, double h, Color k, [double t = .16]) {
  for (final (u, v) in [(x, y), (x + w - t, y), (x, y + d - t), (x + w - t, y + d - t)]) {
    i.box(u, v, 0, t, t, h, k, r: .03);
  }
}

/// Faces +y. Styles: 0 low and square, 1 rolled arms, 2 round-backed.
void sofa(Iso i, double x, double y, double w, Color k, Color pillow, int style, {double d = 2.3}) {
  i.shadow(x, y, w, d);
  _legs(i, x + .15, y + .15, w - .3, d - .3, .35, style == 2 ? brass : walnut);
  final arm = style == 0 ? .5 : .6, armH = style == 1 ? 1.65 : 1.45, backH = style == 2 ? 2.7 : 2.4, r = style == 0 ? .1 : .26;
  i.box(x, y, .3, w, d, .65, dark(k, .06), r: .1);
  if (style == 2) {
    final n = (w / 1.0).round(), s = (w - .2) / n;
    for (var q = 0; q < n; q++) {
      i.box(x + .1 + q * s, y, .6, s + .02, .62, backH - .6, k, r: .28);
    }
  } else {
    i.box(x, y, .6, w, .65, backH - .6, k, r: r);
  }
  i.box(x, y + .1, .5, arm, d - .15, armH - .5, k, r: r);
  final seats = (w / 2).round(), s = (w - arm * 2) / seats;
  for (var q = 0; q < seats; q++) {
    i.box(x + arm + q * s, y + .55, .9, s, d - .6, .5, light(k, .1), r: .14);
  }
  for (final (q, u) in [x + arm + .1, x + w - arm - 1.0].indexed) {
    i.box(u, y + .6, 1.4, .9, .35, .85, q == 0 ? pillow : light(pillow, .35), r: .16);
  }
  i.box(x + w - arm, y + .1, .5, arm, d - .15, armH - .5, k, r: r);
}

void armchair(Iso i, double x, double y, Color k, Color pillow, int style) {
  i.shadow(x, y, 2.1, 2);
  _legs(i, x + .15, y + .15, 1.8, 1.7, .4, style == 2 ? brass : walnut);
  i.box(x, y, .35, 2.1, 2, .5, dark(k, .06), r: .12);
  i.box(x, y, .7, 2.1, .55, style == 1 ? 2.3 : 1.75, k, r: style == 0 ? .1 : .27);
  i.box(x, y + .2, .7, .45, 1.75, .75, k, r: .2);
  i.box(x + .42, y + .5, .8, 1.26, 1.45, .42, light(k, .12), r: .14);
  i.box(x + .6, y + .55, 1.2, .9, .3, .8, pillow, r: .14);
  i.box(x + 1.65, y + .2, .7, .45, 1.75, .75, k, r: .2);
}

/// Low table. Styles: 0 slab and shelf, 1 round, 2 thin top on metal.
void coffeeTable(Iso i, double x, double y, Color k, int style) {
  if (style == 1) {
    i.shade(x + 1.2, y + .9, 1.1);
    i.cyl(x + 1.2, y + .9, 0, .75, .15, .7, dark(k, .2));
    i.cyl(x + 1.2, y + .9, .15, .25, .65, .25, dark(k, .1));
    i.cyl(x + 1.2, y + .9, .8, 1.15, .16, 1.15, k);
  } else {
    i.shadow(x, y, 2.6, 1.6);
    _legs(i, x + .1, y + .1, 2.4, 1.4, .85, style == 2 ? brass : dark(k, .15), style == 2 ? .09 : .2);
    if (style == 0) i.box(x + .15, y + .15, .3, 2.3, 1.3, .1, dark(k, .1));
    i.box(x, y, .85, 2.6, 1.6, .15, style == 2 ? white : k);
  }
  final z = style == 1 ? .96 : 1.0;
  i.box(x + .45, y + .55, z, .75, .55, .1, const Color(0xFF4E8A9A), r: .02);
  i.box(x + .5, y + .58, z + .1, .65, .5, .09, clay, r: .02);
  i.cyl(x + 1.7, y + .8, z, .17, .34, .2, white, open: true);
  flowers(i, x + 1.7, y + .8, z + .34, .55, style == 0 ? const Color(0xFFF2A7B5) : brass);
}

void flowers(Iso i, double x, double y, double z, double s, Color k, {int n = 6}) {
  final o = i.p(x, y, z), r = Random(3);
  for (var q = 0; q < n; q++) {
    final a = -pi / 2 + (q - (n - 1) / 2) * .38, l = s * (.8 + r.nextDouble() * .5), e = o + Offset(cos(a), sin(a)) * l;
    i.c.drawLine(o, e, i.line(leafGreen, s * .09));
    if (i.drab) continue;
    for (var v = 0; v < 5; v++) {
      i.c.drawCircle(e + Offset(cos(v * 1.257), sin(v * 1.257)) * s * .13, s * .13, i.fill(q.isEven ? k : light(k, .3)));
    }
    i.c.drawCircle(e, s * .1, i.fill(const Color(0xFFFFE08A)));
  }
}

/// Potted plants. Styles: 0 broad leaves, 1 tall palm, 2 upright blades, 3 trailing.
void plant(Iso i, double x, double y, double z, double s, Color pot, int style, {Color green = leafGreen}) {
  if (z == 0) i.shade(x, y, .5 * s);
  i.cyl(x, y, z, .32 * s, .7 * s, .45 * s, pot, open: true);
  final o = i.p(x, y, z + .7 * s);
  void leaf(double a, double l, double w, Color k) {
    i.c.save();
    i.c.translate(o.dx, o.dy);
    i.c.rotate(a);
    final path = Path()..cubicTo(w, -l * .25, w * .9, -l * .8, 0, -l)..cubicTo(-w * .9, -l * .8, -w, -l * .25, 0, 0);
    i.c.drawPath(path, i.fill(k));
    i.c.drawLine(Offset.zero, Offset(0, -l * .85), i.line(light(k, .28), .04 * s));
    i.c.restore();
  }
  if (i.drab) {
    for (final a in const [-1.9, -.5, .3, 1.8]) {
      leaf(a, 1.1 * s, .12 * s, const Color(0xFF9A7B45));
    }
    return;
  }
  switch (style) {
    case 0:
      for (final (n, a) in const [-1.35, 1.35, -.95, .95, -.5, .5, 0.0].indexed) {
        leaf(a, (1.35 + n * .1) * s, .42 * s, n.isEven ? dark(green, .12) : light(green, .08));
      }
    case 1:
      for (final (n, a) in const [-1.75, 1.75, -1.25, 1.25, -.8, .8, -.35, .35, 0.0].indexed) {
        leaf(a, (1.7 + n * .1) * s, .17 * s, n.isEven ? dark(green, .1) : light(green, .14));
      }
    case 2:
      for (final (n, a) in const [-.45, .45, -.25, .25, -.08, .1].indexed) {
        leaf(a, (1.6 + n * .16) * s, .16 * s, n.isEven ? green : light(green, .22));
      }
    default:
      for (var n = 0; n < 9; n++) {
        final a = -2.3 + n * .575, e = o + Offset(sin(a) * .8 * s, (cos(a) < 0 ? .9 : -.2) * s);
        i.c.drawPath(Path()..moveTo(o.dx, o.dy)..quadraticBezierTo(e.dx, o.dy - .5 * s, e.dx, e.dy), i.line(dark(green, .1), .05 * s));
        for (final t in const [.5, .75, 1.0]) {
          i.c.drawCircle(Offset.lerp(o + Offset(0, -.3 * s), e, t)!, .15 * s, i.fill(t == .75 ? light(green, .15) : green));
        }
      }
  }
}

/// Standing lamp. Styles: 0 drum shade, 1 arc, 2 paper globe.
void floorLamp(Iso i, double x, double y, Color shade, int style) {
  i.shade(x, y, .5);
  i.cyl(x, y, 0, .45, .12, .42, style == 0 ? walnut : brass);
  if (style == 1) {
    final a = i.p(x, y, .1), b = i.p(x + 1.4, y + .3, 3.9);
    i.c.drawPath(Path()..moveTo(a.dx, a.dy)..cubicTo(a.dx, a.dy - 5.6, b.dx - .1, b.dy - 1.6, b.dx, b.dy), i.line(brass, .11));
    i.glow(b + const Offset(0, .7), 2);
    i.cyl(x + 1.4, y + .3, 3.4, .55, .5, .16, shade);
    return;
  }
  i.rod(i.p(x, y, .1), i.p(x, y, 3.7), .1, style == 0 ? walnut : brass);
  if (style == 2) {
    i.ball(x, y, 4.1, .75, light(shade, .3));
  } else {
    i.cyl(x, y, 3.5, .72, 1, .5, shade, top: light(shade, .6));
  }
  i.glow(i.p(x, y, 3.9), 2.3);
}

void _books(Iso i, double x, double y, double z, double w, double h, int seed) {
  final r = Random(seed);
  const ks = [clay, Color(0xFF4E8A9A), brass, Color(0xFF7D6AA6), Color(0xFFE9DCC3), leafGreen, Color(0xFFB5485D)];
  for (var u = 0.0; u < w - .15;) {
    final t = .12 + r.nextDouble() * .12, q = h * (.7 + r.nextDouble() * .3);
    if (r.nextInt(9) == 0) {
      u += .25;
      continue;
    }
    i.box(x + u, y, z, t, .5, q, ks[r.nextInt(ks.length)], r: .015);
    u += t + .015;
  }
}

/// Open shelving against the right wall. [fill]: 0 books, 1 books and plants, 2 toys, 3 towels and jars.
void shelf(Iso i, double x, double y, double w, double h, Color k, int style, {int fill = 0, int levels = 4, double d = .85}) {
  i.shadow(x, y, w, d);
  final step = (h - .25) / levels, cols = (w / 1.9).round();
  i.box(x, y, 0, w, .12, h, dark(k, .28));
  i.box(x, y, 0, .13, d, h, k);
  for (var l = 0; l <= levels; l++) {
    i.box(x, y, l * step + (l == 0 ? .08 : .1), w, d, .12, k);
    if (l == levels) break;
    for (var q = 0; q < cols; q++) {
      final u = x + .2 + q * (w - .3) / cols, cw = (w - .3) / cols - .1, z = l * step + .22, n = (l * 3 + q * 5 + style) % 4;
      switch (fill) {
        case 1 when n == 1:
          plant(i, u + cw / 2, y + .45, z, .45, style == 1 ? white : clay, 3);
        case 1 when n == 2:
          i.cyl(u + .4, y + .45, z, .2, .6, .12, const Color(0xFF6FA8A0));
          i.ball(u + .95, y + .45, z + .22, .22, brass);
        case 2:
          switch (n) {
            case 0:
              i.box(u + .1, y + .15, z, cw - .2, .6, step * .55, const [Color(0xFFF2A7B5), Color(0xFF8CC7E8), brass, Color(0xFF9CD3A0)][(l + q) % 4], r: .1);
            case 1:
              i.ball(u + .4, y + .45, z + .32, .32, clay);
              i.ball(u + 1, y + .45, z + .22, .22, const Color(0xFF6FA8D8));
            case 2:
              for (final (e, col) in const [clay, brass, Color(0xFF6FA8D8)].indexed) {
                i.box(u + .15 + e * .42, y + .3, z, .38, .38, .38, col);
              }
              i.box(u + .35, y + .3, z + .38, .38, .38, .38, leafGreen);
            default:
              _books(i, u, y + .2, z, cw, step * .62, l * 7 + q);
          }
        case 3:
          if (n.isEven) {
            for (var e = 0; e < 3; e++) {
              i.box(u + .1, y + .12, z + e * .2, cw - .2, .62, .2, const [white, Color(0xFFF2C6B5), Color(0xFFA9D3CC)][(e + l) % 3], r: .09);
            }
          } else {
            i.cyl(u + .35, y + .45, z, .2, .42, .2, const Color(0xFF8CC7C0), top: wood);
            i.cyl(u + .9, y + .45, z, .16, .55, .1, white);
          }
        default:
          _books(i, u, y + .2, z, cw, step * .74, l * 7 + q + style * 3);
      }
    }
  }
  i.box(x + w - .13, y, 0, .13, d, h, k);
  if (style == 1) i.box(x - .12, y, h, w + .24, d + .12, .2, light(k, .1), r: .08);
  if (style == 2) plant(i, x + w * .3, y + .45, h, .5, clay, 3);
}

/// Cupboards with doors. Used as sideboard, wardrobe, vanity base.
void cabinet(Iso i, double x, double y, double w, double d, double h, Color k, int doors, int style, {double legs = .3, Color knob = brass, Color? top}) {
  i.shadow(x, y, w, d);
  if (legs > 0) _legs(i, x + .1, y + .1, w - .2, d - .2, legs, style == 2 ? brass : dark(k, .3), .13);
  i.box(x, y, legs, w, d, h - legs, k);
  if (top != null) i.box(x - .06, y, h, w + .12, d + .1, .16, top);
  i.face(x, y + d, h, (c) {
    final s = w / doors, dh = h - legs;
    for (var n = 0; n < doors; n++) {
      final q = rr(n * s + .09, .12, s - .18, dh - .24, style == 1 ? .16 : .05);
      c.drawRRect(q, i.fill(dark(k, .16)));
      c.drawRRect(q.deflate(.035), i.fill(light(k, i.turned ? .0 : .1)));
      if (style == 0) c.drawRRect(q.deflate(.2), i.line(dark(k, .16), .05));
      if (style == 1) {
        c.drawRRect(q.deflate(.17), i.fill(dark(k, .07)));
        for (var u = n * s + .4; u < (n + 1) * s - .3; u += .2) {
          c.drawLine(Offset(u, .4), Offset(u, dh - .4), i.line(light(k, .16), .06));
        }
      }
      final kx = n.isEven ? (n + 1) * s - .24 : n * s + .24;
      style == 2 ? c.drawLine(Offset(kx, dh * .35), Offset(kx, dh * .6), i.line(knob, .08)) : c.drawCircle(Offset(kx, dh * .48), .09, i.fill(knob));
    }
  });
}

/// Bed with its head on the right wall. Styles: 0 plain board, 1 tufted, 2 slatted canopy.
void bed(Iso i, double x, double y, double w, double l, Color frame, Color cover, Color accent, int style) {
  i.shadow(x, y, w, l);
  if (style == 1) {
    for (var n = 0; n < 4; n++) {
      i.box(x - .1 + n * (w + .2) / 4, y, .3, (w + .2) / 4 + .02, .45, 3, frame, r: .22);
    }
  } else {
    i.box(x - .1, y, 0, w + .2, .3, style == 2 ? 2.1 : 2.6, frame, r: style == 0 ? .14 : .05);
  }
  if (style == 2) {
    for (final u in [x - .05, x + w - .1]) {
      i.box(u, y + .05, 0, .15, .15, 4.8, frame);
    }
  }
  i.box(x, y + .3, .2, w, l - .3, .5, frame, r: .08);
  i.box(x + .06, y + .35, .65, w - .12, l - .45, .5, white, r: .16);
  for (final u in [x + .2, x + w / 2 + .06]) {
    i.box(u, y + .4, 1.1, w / 2 - .26, .95, .36, white, r: .17);
    i.box(u + .15, y + 1.05, 1.15, w / 2 - .56, .4, .55, accent, r: .16);
  }
  i.box(x - .03, y + 1.75, .55, w + .06, l - 1.8, .75, cover, r: .16);
  i.box(x - .05, y + 1.7, .75, w + .1, .55, .6, light(cover, .4), r: .13);
  i.box(x - .06, y + l - 1.5, .5, w + .12, .95, .86, accent, r: .13);
  if (style == 2) {
    for (final u in [x - .05, x + w - .1]) {
      i.box(u, y + l - .2, 0, .15, .15, 4.8, frame);
      i.rod(i.p(u + .07, y + .1, 4.8), i.p(u + .07, y + l - .1, 4.8), .15, frame);
    }
    for (final v in [y + .1, y + l - .1]) {
      i.rod(i.p(x, v, 4.8), i.p(x + w, v, 4.8), .15, frame);
    }
    final a = i.p(x, y + .15, 4.8), b = i.p(x + w, y + .15, 4.8);
    i.c.drawPath(Path()..moveTo(a.dx, a.dy)..quadraticBezierTo((a.dx + b.dx) / 2, (a.dy + b.dy) / 2 + 1.1, b.dx, b.dy), i.line(accent.withValues(alpha: .85), .3));
  }
}

void tableLamp(Iso i, double x, double y, double z, Color base, Color shade, {double s = 1}) {
  i.cyl(x, y, z, .24 * s, .1, .2 * s, base);
  i.ball(x, y, z + .32 * s, .24 * s, base);
  i.cyl(x, y, z + .6 * s, .46 * s, .62 * s, .28 * s, shade, top: light(shade, .6));
  i.glow(i.p(x, y, z + .8 * s), 1.5 * s);
}

void nightstand(Iso i, double x, double y, Color k, Color shade, int style) {
  cabinet(i, x, y, 1.35, 1.3, 1.25, k, 1, style);
  tableLamp(i, x + .7, y + .6, 1.25, style == 0 ? clay : style == 1 ? white : brass, shade);
}

/// Dining and side chairs, facing the way [way] points: 0 +y, 1 +x, 2 -y, 3 -x.
void chair(Iso i, double x, double y, Color k, Color seat, int way, {int style = 0, double h = 2.3}) {
  i.shadow(x, y, 1.05, 1.05, .2);
  void back() {
    final (bx, by, bw, bd) = switch (way) { 0 => (x, y, 1.05, .14), 1 => (x, y, .14, 1.05), 2 => (x, y + .91, 1.05, .14), _ => (x + .91, y, .14, 1.05) };
    if (style == 1) {
      i.box(bx, by, h - .32, bw, bd, .3, k, r: .06);
      for (var n = 0; n < 4; n++) {
        bw > bd ? i.box(bx + n * .3 + .02, by + .02, 1.1, .1, .1, h - 1.35, k, r: .02) : i.box(bx + .02, by + n * .3 + .02, 1.1, .1, .1, h - 1.35, k, r: .02);
      }
    } else {
      i.box(bx, by, style == 2 ? 1.1 : 1.35, bw, bd + (bw > bd ? .06 : 0), h - (style == 2 ? 1.1 : 1.35), style == 2 ? seat : k, r: .1);
      if (style == 0) {
        bw > bd ? i.box(bx, by, 1, .12, .12, .5, k) : i.box(bx, by, 1, .12, .12, .5, k);
        bw > bd ? i.box(bx + .93, by, 1, .12, .12, .5, k) : i.box(bx, by + .93, 1, .12, .12, .5, k);
      }
    }
  }
  _legs(i, x + .02, y + .02, 1.01, 1.01, 1, style == 2 ? brass : dark(k, .12), .12);
  if (way < 2) back();
  i.box(x, y, .95, 1.05, 1.05, .2, seat, r: .09);
  if (way >= 2) back();
}

/// Tables. Styles: 0 four legs, 1 pedestal oval, 2 trestle with metal.
void table(Iso i, double x, double y, double w, double d, Color k, int style, {double h = 1.75}) {
  i.shadow(x, y, w, d, .22);
  if (style == 1) {
    for (final u in w > 3 ? [x + w * .28, x + w * .72] : [x + w / 2]) {
      i.cyl(u, y + d / 2, 0, .6, .14, .5, dark(k, .15));
      i.cyl(u, y + d / 2, .1, .24, h - .1, .3, dark(k, .06));
    }
  } else {
    _legs(i, x + .2, y + .15, w - .4, d - .3, h, style == 2 ? black : dark(k, .1), style == 2 ? .12 : .24);
  }
  if (style == 1 && w <= 3) {
    i.cyl(x + w / 2, y + d / 2, h, w * .5, .16, w * .5, k);
  } else {
    i.box(x, y, h, w, d, .2, k, r: style == 1 ? .1 : .05);
  }
}

/// Kitchen base units along the right wall, with sink and tap.
void counter(Iso i, double x, double w, Color k, Color top, int style) {
  cabinet(i, x, 0, w, 1.7, 1.95, k, (w / 1.25).round(), style, legs: .18, top: top);
  final u = x + w * .5;
  i.flat(u - .8, .35, 2.12, (c) {
    c.drawRRect(rr(0, 0, 1.6, .95, .16), i.fill(dark(steel, .25)));
    c.drawRRect(rr(.1, .12, 1.4, .76, .12), i.fill(steel));
  });
  final t = i.p(u, .25, 2.12);
  i.c.drawPath(Path()..moveTo(t.dx, t.dy)..relativeLineTo(0, -.8)..relativeQuadraticBezierTo(-.05, -.35, -.4, -.12)..relativeLineTo(-.05, .25), i.line(style == 2 ? brass : steel, .12));
  i.cyl(x + .55, .7, 2.12, .24, .55, .28, style == 1 ? const Color(0xFF8CC7C0) : clay, open: true);
  for (final (n, a) in const [-.3, 0.0, .3].indexed) {
    final b = i.p(x + .55, .7, 2.6);
    i.rod(b, b + Offset(a, -.65 - n * .06), .08, oak);
  }
  i.box(x + w - 1.35, .35, 2.12, .95, .8, .1, oak);
  i.ball(x + w - 1.1, .7, 2.42, .2, const Color(0xFFE2574C));
  i.ball(x + w - .72, .8, 2.4, .19, const Color(0xFFF2B53B));
}

/// Cooker with a hood, on the right wall.
void stove(Iso i, double x, Color k, Color hood, int style) {
  i.shadow(x, 0, 2.4, 1.75);
  i.box(x, 0, 0, 2.4, 1.75, 2, k);
  i.box(x, 0, 2, 2.4, 1.8, .12, black);
  i.face(x, 1.75, 2, (c) {
    c.drawRRect(rr(.25, .62, 1.9, 1.1, .12), i.fill(black));
    c.drawRRect(rr(.4, .78, 1.6, .75, .08), Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [i.tint(const Color(0xFF6B4A3A)), i.tint(const Color(0xFFF2A24B))]).createShader(const Rect.fromLTWH(.4, .78, 1.6, .75)));
    c.drawLine(const Offset(.35, .5), const Offset(2.05, .5), i.line(style == 2 ? brass : steel, .1));
    for (var n = 0; n < 4; n++) {
      c.drawCircle(Offset(.45 + n * .5, .24), .1, i.fill(style == 2 ? brass : white));
    }
  });
  for (final (u, v) in const [(.65, .55), (1.75, .55), (.65, 1.25), (1.75, 1.25)]) {
    i.c.drawOval(Iso.ring(i.p(x + u, v, 2.13), .3), i.line(steel, .06));
  }
  i.cyl(x + .65, .55, 2.15, .36, .5, .38, style == 1 ? const Color(0xFFE2574C) : const Color(0xFF4E8A9A), top: light(steel, .2));
  i.ball(x + .65, .55, 2.72, .08, black);
  if (style == 1) {
    i.box(x + .1, 0, 4.7, 2.2, 1.3, .45, hood, r: .1);
    i.box(x + .7, 0, 5.1, 1, .8, 1.9, hood);
  } else {
    final a = [i.p(x, 1.4, 4.5), i.p(x + 2.4, 1.4, 4.5), i.p(x + 1.7, .7, 5.7), i.p(x + .7, .7, 5.7)];
    i.poly([a[1], i.p(x + 2.4, 0, 4.5), i.p(x + 1.7, 0, 5.7), a[2]], dark(hood, i.turned ? .05 : .22), r: .04);
    i.poly(a, dark(hood, i.turned ? .2 : .05), r: .04);
    i.box(x, 0, 4.3, 2.4, 1.45, .22, light(hood, .1));
    i.box(x + .7, 0, 5.6, 1, .7, 1.4, hood);
  }
}

void fridge(Iso i, double x, Color k, int style) {
  i.shadow(x, 0, 2, 1.8);
  i.box(x, 0, .1, 2, 1.75, style == 2 ? 5 : 4.6, k, r: style == 1 ? .3 : .08);
  final h = style == 2 ? 5.1 : 4.7;
  i.face(x, 1.75, h, (c) {
    if (style == 2) {
      c.drawLine(Offset(1, .15), Offset(1, h - .3), i.line(dark(k, .3), .05));
      for (final u in const [.82, 1.18]) {
        c.drawLine(Offset(u, 1.4), Offset(u, 2.9), i.line(brass, .09));
      }
      return;
    }
    c.drawLine(const Offset(.12, 1.55), const Offset(1.88, 1.55), i.line(dark(k, .3), .06));
    c.drawLine(const Offset(.3, .85), const Offset(.3, 1.3), i.line(steel, .12));
    c.drawLine(const Offset(.3, 1.85), const Offset(.3, 2.7), i.line(steel, .12));
    for (final (n, o) in const [Offset(1.2, 2.2), Offset(1.55, 2.5), Offset(1.1, 2.75)].indexed) {
      c.drawRRect(rr(o.dx, o.dy, .3, .3, .04), i.fill(const [brass, clay, Color(0xFF6FA8D8)][n]));
    }
  });
  plant(i, x + 1, .8, h, .5, white, 3);
}

void island(Iso i, double x, double y, Color k, Color top, Color seat, int style) {
  cabinet(i, x, y, 4, 1.8, 1.95, k, 3, style, legs: .12, top: top);
  i.cyl(x + 2.9, y + .8, 2.12, .5, .22, .62, white, open: true);
  for (final (u, v, col) in const [(2.65, .75, Color(0xFFF2B53B)), (3.1, .7, Color(0xFFE2574C)), (2.9, 1.0, Color(0xFF8DBB4E))]) {
    i.ball(x + u, y + v, 2.45, .24, col);
  }
  i.box(x + .5, y + .45, 2.12, 1.2, .8, .08, oak);
  i.box(x + .7, y + .6, 2.2, .75, .45, .35, const Color(0xFFD9A05F), r: .15);
  for (final u in [x + .5, x + 2.2]) {
    i.shade(u + .5, y + 2.6, .42);
    if (style == 2) {
      i.cyl(u + .5, y + 2.6, 0, .4, .1, .36, brass);
      i.rod(i.p(u + .5, y + 2.6, .1), i.p(u + .5, y + 2.6, 1.3), .12, brass);
    } else {
      _legs(i, u + .12, y + 2.22, .76, .76, 1.3, dark(oak, .1), .11);
    }
    i.cyl(u + .5, y + 2.6, 1.3, .48, .22, .48, seat);
  }
}

/// Hanging lights over (x, y). Styles: 0 domes, 1 woven, 2 globes.
void pendants(Iso i, List<(double, double)> at, Color k, int style, {double z = 4.6}) {
  for (final (x, y) in at) {
    i.rod(i.p(x, y, z + .5), i.p(x, y, 8.4), .05, black);
    i.glow(i.p(x, y, z - .3), 1.9);
    switch (style) {
      case 0:
        i.cyl(x, y, z, .62, .5, .2, k);
        i.cyl(x, y, z + .5, .1, .2, .08, brass);
      case 1:
        i.cyl(x, y, z, .55, .35, .7, k);
        i.cyl(x, y, z + .35, .7, .5, .22, light(k, .1));
      default:
        i.ball(x, y, z + .1, .5, k);
        i.cyl(x, y, z + .5, .13, .16, .1, brass);
    }
  }
}

void chandelier(Iso i, double x, double y, Color k, int style) {
  const z = 5.2;
  i.rod(i.p(x, y, z), i.p(x, y, 8.6), .08, k);
  final n = style == 1 ? 8 : 6, r = style == 2 ? 1.1 : 1.35;
  if (style == 1) i.c.drawOval(Iso.ring(i.p(x, y, z), r), i.line(k, .16));
  for (var q = 0; q < n; q++) {
    final a = q * 2 * pi / n + .3, u = x + cos(a) * r, v = y + sin(a) * r, o = i.p(u, v, z + (style == 2 ? (q.isEven ? .5 : -.4) : .1));
    if (style != 1) {
      final m = i.p(x, y, z + .5);
      i.c.drawPath(Path()..moveTo(m.dx, m.dy)..quadraticBezierTo((m.dx + o.dx) / 2, max(m.dy, o.dy) + .4, o.dx, o.dy), i.line(k, .1));
    }
    if (style == 2) {
      i.c.drawCircle(o, .34, i.fill(const Color(0xFFFFF1CF)));
    } else {
      i.rod(o, o + const Offset(0, -.42), .16, white);
      i.c.drawOval(Rect.fromCenter(center: o + const Offset(0, -.6), width: .18, height: .34), i.fill(const Color(0xFFFFC145)));
    }
    i.glow(o + const Offset(0, -.4), .9, const Color(0xFFFFD98A), .5);
  }
  i.ball(x, y, z - .1, .22, k);
}

/// Bath along the right wall. Styles: 0 panelled, 1 claw-foot, 2 round-ended modern.
void bath(Iso i, double x, double y, Color k, Color accent, int style) {
  i.shadow(x, y, 4.6, 2.1);
  if (style == 1) {
    for (final (u, v) in [(x + .4, y + 1.8), (x + 4.1, y + 1.8), (x + 4.1, y + .4)]) {
      i.ball(u, v, .18, .2, brass);
    }
  }
  final z = style == 1 ? .3 : 0.0;
  i.box(x, y, z, 4.6, 2.1, 1.65 - z, k, r: style == 0 ? .08 : .42);
  if (style == 0) {
    i.face(x, y + 2.1, 1.65, (c) {
      for (var n = 0; n < 3; n++) {
        c.drawRRect(rr(.2 + n * 1.45, .3, 1.25, 1.1, .05), i.line(accent, .08));
      }
    });
  }
  i.flat(x + .28, y + .28, 1.66, (c) {
    c.drawRRect(rr(0, 0, 4.04, 1.54, .6), i.fill(dark(k, .16)));
    c.drawRRect(rr(.1, .12, 3.84, 1.34, .55), i.fill(const Color(0xFF9ED9E2)));
    if (!i.drab) {
      final r = Random(5);
      for (var n = 0; n < 26; n++) {
        c.drawCircle(Offset(.5 + r.nextDouble() * 1.9, .35 + r.nextDouble() * .85), .1 + r.nextDouble() * .14, Paint()..color = const Color(0xF2FFFFFF));
      }
    }
  });
  final t = i.p(x + 4.2, y + .15, 1.65);
  i.c.drawPath(Path()..moveTo(t.dx, t.dy)..relativeLineTo(0, -.75)..relativeQuadraticBezierTo(-.1, -.3, -.42, -.05)..relativeLineTo(0, .2), i.line(style == 0 ? steel : brass, .13));
  if (!i.drab) {
    i.ball(x + 3, y + 1.1, 1.85, .2, const Color(0xFFFFC933));
    final d = i.p(x + 3, y + 1.1, 2.1);
    i.c.drawCircle(d + const Offset(-.08, 0), .13, i.fill(const Color(0xFFFFC933)));
    i.c.drawCircle(d + const Offset(-.22, .03), .05, i.fill(const Color(0xFFF07F3C)));
  }
}

void vanity(Iso i, double x, double w, Color k, Color frame, int style) {
  cabinet(i, x, 0, w, 1.5, 1.9, k, 2, style, legs: .35, top: white);
  i.cyl(x + w / 2, .8, 2.06, .4, .3, .62, white, open: true);
  final t = i.p(x + w / 2, .2, 2.06);
  i.c.drawPath(Path()..moveTo(t.dx, t.dy)..relativeLineTo(0, -.7)..relativeLineTo(-.3, .16), i.line(brass, .1));
  i.cyl(x + .35, .6, 2.06, .13, .4, .1, const Color(0xFF8CC7C0));
  flowers(i, x + .35, .6, 2.45, .35, const Color(0xFFF2A7B5), n: 4);
  i.face(x + w / 2 - 1, 0, 5.9, (c) {
    final m = style == 0 ? rr(0, 0, 2, 2.6, .1) : style == 1 ? rr(0, 0, 2, 2.6, 1) : rr(-.15, .2, 2.3, 2.3, 1.15);
    c.drawRRect(m.shift(const Offset(.08, .1)), Paint()..color = const Color(0x442A1B3D));
    c.drawRRect(m, i.fill(frame));
    c.save();
    c.clipRRect(m.deflate(.15));
    c.drawRect(const Rect.fromLTWH(-.2, 0, 2.4, 2.6), i.fill(const Color(0xFFCFE8EC)));
    for (final u in const [.2, .75]) {
      c.drawLine(Offset(u, 2.6), Offset(u + 1.4, 0), i.line(const Color(0xAAFFFFFF), u == .2 ? .3 : .12));
    }
    c.restore();
  });
}

/// Fireplace on the right wall.
void fireplace(Iso i, double x, Color k, Color tile, int style) {
  i.shadow(x - .2, 0, 4.4, 1.2);
  i.box(x, 0, 0, 4, 1, 3.1, k);
  i.box(x + .35, 0, 3.1, 3.3, .7, 3.9, dark(k, .03));
  i.box(x - .25, 0, 3.05, 4.5, 1.25, .25, style == 0 ? walnut : light(k, .3));
  i.face(x, 1, 3.1, (c) {
    if (style == 1) {
      for (var r = 0; r < 7; r++) {
        for (var u = r.isOdd ? -.35 : 0.0; u < 4; u += .7) {
          c.drawRect(Rect.fromLTRB(max(0, u + .03), r * .44 + .03, min(4, u + .67), r * .44 + .41), i.fill(Color.lerp(tile, clay, ((r * 3 + (u * 10).round()) % 4) / 6)!));
        }
      }
    } else {
      c.drawRRect(rr(.5, .5, 3, 2.6, style == 2 ? 1.3 : .05), i.fill(tile));
    }
    final hole = Path()..addRRect(RRect.fromRectAndCorners(const Rect.fromLTWH(.85, .95, 2.3, 2.15), topLeft: Radius.circular(style == 0 ? .1 : 1.1), topRight: Radius.circular(style == 0 ? .1 : 1.1)));
    c.drawPath(hole, i.fill(const Color(0xFF2B2028)));
    c.drawLine(const Offset(1.3, 2.9), const Offset(2.7, 2.9), i.line(walnut, .24));
    c.drawLine(const Offset(1.5, 2.72), const Offset(2.5, 2.7), i.line(dark(walnut, .2), .2));
    if (!i.drab) {
      for (final (u, h, k) in const [(1.55, 1.0, Color(0xFFF0712F)), (2.4, .95, Color(0xFFF0712F)), (2.0, 1.35, Color(0xFFF58A32)), (2.0, .85, Color(0xFFFFD25E))]) {
        c.drawPath(Path()..moveTo(u - .32, 2.7)..quadraticBezierTo(u - .4, 2.7 - h * .5, u, 2.7 - h)..quadraticBezierTo(u + .4, 2.7 - h * .5, u + .32, 2.7)..close(), i.fill(k));
      }
    }
  });
  i.glow(i.p(x + 2, 1.4, .9), 2.6, const Color(0xFFFF9A4A));
  picture(i, x + 1.05, 6.3, 1.9, 1.9, style == 0 ? brass : walnut, const Color(0xFF6FA8A0), brass, style);
  i.cyl(x + .4, .6, 3.3, .15, .5, .2, style == 1 ? white : const Color(0xFF4E8A9A), open: true);
  flowers(i, x + .4, .6, 3.8, .5, const Color(0xFFF2A7B5), n: 5);
  for (final (n, u) in const [3.3, 3.65].indexed) {
    i.cyl(x + u, .6, 3.3, .1, .4 + n * .22, .1, white);
    i.c.drawOval(Rect.fromCenter(center: i.p(x + u, .6, 3.85 + n * .22), width: .12, height: .24), i.fill(const Color(0xFFFFC145)));
  }
}

void desk(Iso i, double x, double y, Color k, Color lamp, int style) {
  i.shadow(x, y, 4, 1.8);
  if (style == 2) {
    _legs(i, x + .1, y + .1, 3.8, 1.6, 1.9, brass, .1);
  } else {
    _legs(i, x + .1, y + .1, 3.8, 1.6, 1.9, dark(k, .15), .2);
    cabinet(i, x + 2.6, y + .1, 1.3, 1.6, 1.9, k, 1, style, legs: .2);
  }
  i.box(x, y, 1.9, 4, 1.8, .18, k);
  tableLamp(i, x + .5, y + .5, 2.08, brass, lamp, s: .8);
  i.box(x + 1.35, y + .7, 2.08, 1.3, .85, .05, white, r: .01);
  i.flat(x + 1.35, y + .7, 2.14, (c) {
    for (var n = 0; n < 4; n++) {
      c.drawLine(Offset(.15, .18 + n * .16), Offset(n == 3 ? .7 : 1.1, .18 + n * .16), i.line(const Color(0xFF7C8A92), .035));
    }
  });
  i.box(x + 3, y + .3, 2.08, .7, .5, .14, clay, r: .02);
  i.box(x + 3.05, y + .32, 2.22, .62, .48, .12, const Color(0xFF4E8A9A), r: .02);
  i.cyl(x + 2.95, y + 1.2, 2.08, .13, .3, .15, white, open: true);
}

void globe(Iso i, double x, double y, Color sea, int style) {
  i.shade(x, y, .6);
  if (style == 2) {
    // A telescope.
    for (final (u, v) in const [(-.6, .3), (.6, .3), (0.0, -.6)]) {
      i.rod(i.p(x + u, y + v), i.p(x, y, 2.2), .1, walnut);
    }
    final a = i.p(x - .7, y + .7, 1.9), b = i.p(x + .9, y - .9, 3.4);
    i.rod(a, b, .42, sea);
    i.rod(Offset.lerp(a, b, .72)!, b, .54, brass);
    i.rod(a, Offset.lerp(a, b, .1)!, .3, brass);
    return;
  }
  i.cyl(x, y, 0, .6, .15, .5, walnut);
  i.cyl(x, y, .1, .12, 1.1, .1, walnut);
  i.ball(x, y, 2, .82, sea);
  final o = i.p(x, y, 2);
  i.c.save();
  i.c.clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: .8)));
  for (final (d, w, h) in const [(Offset(-.3, -.3), .8, .5), (Offset(.35, .15), .6, .7), (Offset(-.35, .5), .5, .35)]) {
    i.c.drawOval(Rect.fromCenter(center: o + d, width: w, height: h), i.fill(style == 1 ? brass : leafGreen));
  }
  i.c.restore();
  i.c.drawArc(Rect.fromCircle(center: o, radius: .95), -pi / 2 + .4, pi, false, i.line(brass, .1));
}

/// Child's bed on the right wall. Styles: 0 little house, 1 boat, 2 car.
void kidBed(Iso i, double x, double y, Color k, Color cover, int style) {
  const w = 4.6, d = 2.3;
  i.shadow(x, y, w, d);
  if (style == 0) {
    for (final u in [x, x + w - .16]) {
      i.rod(i.p(u + .08, y + .08), i.p(u + .08, y + .08, 3.2), .16, k);
    }
    i.rod(i.p(x + .08, y + .08, 3.2), i.p(x + w - .08, y + .08, 3.2), .16, k);
  }
  i.box(x, y, .2, w, d, .7, k, r: style == 0 ? .06 : .2);
  if (style == 1) i.box(x - .1, y, .2, .5, d, 1.9, k, r: .22);
  i.box(x + .15, y + .15, .8, w - .3, d - .3, .4, white, r: .15);
  i.box(x + .35, y + .35, 1.15, .95, d - .7, .35, white, r: .16);
  i.box(x + 1.6, y + .1, .8, w - 1.7, d - .15, .55, cover, r: .16);
  i.box(x + 1.55, y + .08, .95, .5, d - .1, .46, light(cover, .45), r: .13);
  if (style == 0) {
    for (final u in [x, x + w - .16]) {
      i.rod(i.p(u + .08, y + d - .08), i.p(u + .08, y + d - .08, 3.2), .16, k);
      i.rod(i.p(u + .08, y + .08, 3.2), i.p(u + .08, y + d / 2, 4.5), .16, k);
      i.rod(i.p(u + .08, y + d - .08, 3.2), i.p(u + .08, y + d / 2, 4.5), .16, k);
    }
    i.rod(i.p(x + .08, y + d / 2, 4.5), i.p(x + w - .08, y + d / 2, 4.5), .16, k);
    i.rod(i.p(x + .08, y + d - .08, 3.2), i.p(x + w - .08, y + d - .08, 3.2), .16, k);
  } else if (style == 1) {
    i.box(x + w - .35, y + .2, .2, .45, d - .4, 1.4, k, r: .2);
    i.rod(i.p(x + .1, y + .3, 1.9), i.p(x + .1, y + .3, 5.2), .13, walnut);
    i.poly([i.p(x + .25, y + .3, 5), i.p(x + .25, y + .3, 2.8), i.p(x + 2.4, y + .3, 2.8)], white, r: .05);
    i.poly([i.p(x + .1, y + .3, 5.6), i.p(x + .1, y + .3, 5.1), i.p(x + .9, y + .3, 5.35)], clay);
  } else {
    i.box(x + w - .5, y, .2, .6, d, 1.05, k, r: .24);
    for (final u in [x + .9, x + w - .9]) {
      i.face(u, y + d + .02, .5, (c) {
        c.drawCircle(Offset.zero, .5, i.fill(black));
        c.drawCircle(Offset.zero, .24, i.fill(steel));
      });
    }
    i.end(x + w + .1, y + d - .3, .95, (c) {
      for (final u in const [.1, 1.6]) {
        c.drawCircle(Offset(u, 0), .2, i.fill(const Color(0xFFFFE08A)));
      }
    });
  }
}

/// Playroom centrepiece. Styles: 0 tent, 1 rocking horse, 2 train and blocks.
void toy(Iso i, double x, double y, Color k, Color b, int style) {
  switch (style) {
    case 0:
      i.shadow(x, y, 2.4, 2.4);
      final t = i.p(x + 1.2, y + 1.2, 3.6);
      for (final (u, v) in const [(0.0, 2.4), (2.4, 0.0), (2.4, 2.4)]) {
        i.rod(i.p(x + u, y + v), t + (t - i.p(x + u, y + v)) * .12, .1, oak);
      }
      i.poly([i.p(x + 2.4, y + 2.4), i.p(x + 2.4, y), t], dark(k, .16), r: .04);
      i.poly([i.p(x, y + 2.4), i.p(x + 2.4, y + 2.4), t], k, r: .04);
      for (final h in const [.25, .5, .72]) {
        i.c.drawLine(Offset.lerp(i.p(x, y + 2.4), t, h)!, Offset.lerp(i.p(x + 2.4, y + 2.4), t, h)!, i.line(b, .14));
      }
      i.poly([i.p(x + .75, y + 2.42), i.p(x + 1.65, y + 2.42), Offset.lerp(i.p(x + 1.2, y + 2.42), t, .62)!], const Color(0xFF4A3550));
    case 1:
      i.shadow(x, y + .4, 2.6, .9);
      for (final v in [y + .5, y + 1.3]) {
        final a = i.p(x, v, .45), e = i.p(x + 2.6, v, .45), m = i.p(x + 1.3, v, -.2);
        i.c.drawPath(Path()..moveTo(a.dx, a.dy)..quadraticBezierTo(m.dx, m.dy, e.dx, e.dy), i.line(walnut, .17));
        for (final u in const [.6, 1.9]) {
          i.rod(i.p(x + u, v, .2), i.p(x + u + (u < 1 ? .15 : -.1), v, 1.3), .18, dark(k, .1));
        }
      }
      i.box(x + .4, y + .5, 1.1, 1.8, .8, .8, k, r: .3);
      i.box(x + 1.8, y + .6, 1.6, .5, .55, 1.2, k, r: .22);
      i.box(x + 1.95, y + .62, 2.35, .95, .5, .5, k, r: .2);
      i.box(x + 1.7, y + .7, 1.8, .2, .3, 1.15, b, r: .1);
      i.box(x + .75, y + .45, 1.8, .8, .9, .22, b, r: .1);
      i.box(x + .15, y + .75, 1.2, .3, .3, .8, b, r: .13);
      i.ball(x + 2.45, y + 1.14, 2.68, .06, black);
    default:
      for (final (n, col) in [k, b, brass].indexed) {
        final u = x + 1.9 - n * 1.15;
        i.shadow(u, y + 1, .95, .85, .2);
        i.box(u, y + 1, .2, .95, .85, n == 0 ? .8 : .6, col, r: .08);
        if (n == 0) {
          i.cyl(u + .65, y + 1.4, 1, .16, .5, .2, black);
          i.box(u + .02, y + 1.02, .9, .45, .8, .55, b, r: .06);
        } else {
          i.ball(u + .45, y + 1.4, .95, .28, const [clay, Color(0xFF8CC7E8)][n - 1]);
        }
        for (final q in const [.25, .72]) {
          i.face(u + q, y + 1.88, .24, (c) => c.drawCircle(Offset.zero, .2, i.fill(black)));
        }
      }
      i.box(x + 2.2, y - .2, 0, .6, .6, .6, leafGreen);
      i.box(x + 1.5, y - .1, 0, .6, .6, .6, clay);
      i.box(x + 1.85, y - .15, .6, .6, .6, .6, const Color(0xFF6FA8D8));
  }
}

/// Bunting, clouds or stars along both walls.
void garland(Iso i, Color a, Color b, int style) {
  for (final left in const [true, false]) {
    void draw() => i.face(0, 0, 6.4, (c) {
      if (style == 0) {
        for (final s in const [.2, 5.0]) {
          final p = Path()..moveTo(s, 0)..quadraticBezierTo(s + 2.4, 1.5, s + 4.8, 0);
          c.drawPath(p, i.line(white, .07));
          for (var n = 0; n < 7; n++) {
            final t = (n + .6) / 7.2, x = s + 4.8 * t, y = 3 * t * (1 - t);
            c.drawPath(Path()..addPolygon([Offset(x - .28, y), Offset(x + .28, y), Offset(x, y + .7)], true), i.fill([a, b, brass, leafGreen][n % 4]));
          }
        }
      } else {
        for (var n = 0; n < 5; n++) {
          final o = Offset(1.1 + n * 2, .5 + (n * 7 % 3) * .55);
          c.drawLine(Offset(o.dx, -.6), o, i.line(white, .04));
          if (style == 1) {
            for (final (d, r) in const [(Offset(-.42, .12), .3), (Offset(.42, .12), .3), (Offset.zero, .42)]) {
              c.drawCircle(o + d, r, i.fill(n.isEven ? white : light(a, .4)));
            }
          } else {
            c.drawPath(Path()..addPolygon([for (var q = 0; q < 10; q++) o + Offset(sin(q * pi / 5), -cos(q * pi / 5)) * (q.isEven ? .46 : .21)], true), i.fill(n.isEven ? brass : b));
          }
        }
      }
    });
    left ? i.turn(draw) : draw();
  }
}

/// Glass-house walls: tall panes over a low wall, with the garden behind.
void glassWalls(Iso i, Color frame, Color low, int style) {
  for (final right in const [false, true]) {
    void draw() => i.face(0, 0, 7, (c) {
      const r = Rect.fromLTWH(0, 0, 10, 7);
      c.clipRect(r);
      c.drawRect(r, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: i.drab ? const [Color(0xFF8C9599), Color(0xFFA9A491)] : const [Color(0xFF86CFF0), Color(0xFFDDF4E6)]).createShader(r));
      for (var n = 0; n < 9; n++) {
        c.drawCircle(Offset(n * 1.3 + (right ? .3 : 0), 5.3 - (n * 5 % 4) * .28), .95, i.fill(n.isEven ? const Color(0xFF7FC088) : const Color(0xFF5FA873)));
      }
      final f = right ? frame : dark(frame, .1), l = right ? low : dark(low, .1);
      for (var x = 0.0; x <= 10; x += 2) {
        c.drawLine(Offset(x, 0), Offset(x, 7), i.line(f, .2));
        if (style == 1 && x < 10) c.drawArc(Rect.fromLTWH(x, .5, 2, 2), pi, pi, false, i.line(f, .12));
        if (x < 10) c.drawLine(Offset(x + .4, 3.6), Offset(x + 1.3, 1.8), i.line(const Color(0x77FFFFFF), .12));
      }
      for (final y in style == 2 ? const [.12, 1.6, 3.1] : const [.12, 1.55]) {
        c.drawLine(Offset(0, y), Offset(10, y), i.line(f, .16));
      }
      c.drawRect(const Rect.fromLTWH(0, 4.9, 10, 2.1), i.fill(l));
      if (style == 1) {
        for (var q = 0; q < 5; q++) {
          for (var x = q.isOdd ? -.5 : 0.0; x < 10; x += 1) {
            c.drawRect(Rect.fromLTWH(x + .03, 4.93 + q * .42, .94, .36), i.fill(dark(l, ((q + x.round()) % 3) * .07)));
          }
        }
      }
      c.drawRect(const Rect.fromLTWH(0, 4.75, 10, .22), i.fill(light(f, .2)));
      if (i.drab) _cracks(c, right ? 4 : 9);
    });
    right ? draw() : i.turn(draw);
  }
  i.poly([Iso.at(0, 0, 7), Iso.at(10, 0, 7), Iso.at(10, -.35, 7), Iso.at(-.35, -.35, 7), Iso.at(-.35, 10, 7), Iso.at(0, 10, 7)], light(frame, .2));
  i.poly([Iso.at(10, 0, 7), Iso.at(10, -.35, 7), Iso.at(10, -.35, 0), Iso.at(10, 0, 0)], dark(low, .3));
  i.poly([Iso.at(0, 10, 7), Iso.at(-.35, 10, 7), Iso.at(-.35, 10, 0), Iso.at(0, 10, 0)], dark(low, .16));
}

void planter(Iso i, double x, double y, double w, Color k, Color bloom, int style) {
  i.shadow(x, y, w, 1.3);
  i.box(x, y, 0, w, 1.3, 1.1, k, r: style == 1 ? .2 : .06);
  if (style == 0) {
    i.face(x, y + 1.3, 1.1, (c) {
      for (final v in const [.37, .74]) {
        c.drawLine(Offset(.05, v), Offset(w - .05, v), i.line(dark(k, .25), .06));
      }
    });
  }
  i.box(x + .12, y + .12, 1, w - .24, 1.06, .12, const Color(0xFF6B4A3A));
  for (var u = .5; u < w; u += .85) {
    final n = (u / .85).floor();
    if (n.isEven || style == 2) plant(i, x + u, y + .5, .75, .62, k, style == 2 ? 2 : n % 4 == 0 ? 0 : 1);
    if (!i.drab) flowers(i, x + u + .3, y + .95, 1.1, .75, n.isEven ? bloom : light(bloom, .35), n: 5);
  }
}

void hanging(Iso i, List<(double, double)> at, Color pot, int style) {
  for (final (n, (x, y)) in at.indexed) {
    final z = 4.6 + n % 2 * .7;
    for (final d in const [-.4, .4]) {
      i.rod(i.p(x, y, z + .5) + Offset(d, 0), i.p(x, y, 7.6), .04, style == 1 ? oak : black);
    }
    plant(i, x, y, z, .85, pot, style == 2 ? (n.isEven ? 1 : 3) : 3, green: n.isEven ? leafGreen : const Color(0xFF7DB55A));
  }
}

/// Garden seat, facing +y. Styles: 0 swing bench, 1 egg chair, 2 daybed.
void gardenSeat(Iso i, double x, double y, Color k, Color cushion, int style) {
  if (style == 1) {
    i.shade(x + 1.6, y + 1.1, 1.2);
    i.cyl(x + 1.6, y + 1, 0, 1, .12, 1, black);
    final o = i.p(x + 1.6, y + 1.1, 2.4);
    i.c.drawArc(Rect.fromCenter(center: o + const Offset(.3, .2), width: 3.4, height: 5), -2.0, 3.1, false, i.line(black, .13));
    final egg = Rect.fromCenter(center: o, width: 2.7, height: 3.3);
    i.c.drawOval(egg, i.fill(k));
    for (var n = -4; n < 5; n++) {
      i.c.drawArc(Rect.fromCenter(center: o, width: (2.7 * n / 5).abs() + .05, height: 3.3), n < 0 ? pi / 2 : -pi / 2, pi, false, i.line(dark(k, .16), .05));
    }
    i.c.drawOval(Rect.fromCenter(center: o + const Offset(-.12, .2), width: 2.1, height: 2.5), i.fill(dark(k, .42)));
    i.c.drawOval(Rect.fromCenter(center: o + const Offset(-.12, .85), width: 1.95, height: 1.2), i.fill(cushion));
    i.c.drawOval(Rect.fromCenter(center: o + const Offset(-.12, .15), width: 1.3, height: 1.1), i.fill(light(cushion, .25)));
    return;
  }
  i.shadow(x, y, 4, 1.9);
  if (style == 0) {
    for (final u in [x - .1, x + 4]) {
      i.box(u, y + .1, 0, .14, .14, 4.6, k);
    }
    i.box(x - .2, y + .05, 4.6, 4.5, .25, .2, k);
    for (final u in [x + .2, x + 3.8]) {
      i.rod(i.p(u, y + .2, 4.6), i.p(u, y + 1, 1.5), .06, steel);
    }
  }
  final z = style == 0 ? .8 : .3;
  i.box(x + .1, y + .1, z, 3.8, 1.7, .22, k);
  i.box(x + .1, y + .1, z + .2, 3.8, .2, 1.3, k);
  if (style == 2) i.box(x + .1, y + .1, z, .25, 1.7, 1.2, k);
  i.box(x + .3, y + .35, z + .22, 3.4, 1.4, .35, cushion, r: .15);
  for (final (n, u) in const [.4, 1.5, 2.6].indexed) {
    i.box(x + u, y + .4, z + .5, .95, .35, .85, n == 1 ? light(cushion, .4) : const [clay, white, brass][n], r: .16);
  }
}

/// Styles: 0 tiered fountain, 1 lily pond, 2 stone birdbath.
void fountain(Iso i, double x, double y, Color k, int style) {
  const water = Color(0xFF8FD6E2);
  i.shade(x, y, 1.2);
  if (style == 1) {
    i.cyl(x, y, 0, 1.45, .5, 1.45, k);
    i.c.drawOval(Iso.ring(i.p(x, y, .5), 1.2), i.fill(water));
    for (final (u, v) in const [(-.5, .3), (.4, -.4), (.5, .5)]) {
      i.c.drawOval(Iso.ring(i.p(x + u, y + v, .52), .26), i.fill(leafGreen));
      if (!i.drab) i.c.drawCircle(i.p(x + u, y + v, .62), .14, i.fill(const Color(0xFFF2A7B5)));
    }
    return;
  }
  i.cyl(x, y, 0, style == 0 ? 1.25 : .6, .5, style == 0 ? 1.35 : .45, k, open: true);
  if (style == 0) i.c.drawOval(Iso.ring(i.p(x, y, .46), 1.15), i.fill(water));
  i.cyl(x, y, .4, .22, 1.3, .2, k);
  i.cyl(x, y, 1.6, .3, .35, .85, k, open: true);
  i.c.drawOval(Iso.ring(i.p(x, y, 1.92), .72), i.fill(water));
  if (style == 0) {
    i.cyl(x, y, 1.9, .14, .6, .12, k);
    if (!i.drab) {
      final o = i.p(x, y, 2.6);
      for (final d in const [-.55, -.25, .25, .55]) {
        i.c.drawPath(Path()..moveTo(o.dx, o.dy)..quadraticBezierTo(o.dx + d * .7, o.dy - .6, o.dx + d, o.dy + .55), i.line(const Color(0xDDE6F9FC), .07));
      }
    }
  } else if (!i.drab) {
    i.ball(x + .3, y + .3, 2.2, .24, const Color(0xFF5E9FD0));
    i.ball(x + .42, y + .42, 2.52, .16, const Color(0xFF5E9FD0));
  }
}

void stringLights(Iso i, Color k, int style) {
  for (final (a, b) in [((0.0, 9.5), (9.5, 0.0)), ((0.0, 4.5), (9.8, 4.5)), ((4.5, 0.0), (4.5, 9.8))]) {
    final s = i.p(a.$1, a.$2, 6.9), e = i.p(b.$1, b.$2, a.$1 == 0 && b.$2 == 0 ? 6.9 : 6.2), m = Offset((s.dx + e.dx) / 2, max(s.dy, e.dy) + 1.4);
    i.c.drawPath(Path()..moveTo(s.dx, s.dy)..quadraticBezierTo(m.dx, m.dy, e.dx, e.dy), i.line(black, .05));
    for (var n = 1; n < 9; n++) {
      final t = n / 9, o = s * ((1 - t) * (1 - t)) + m * (2 * t * (1 - t)) + e * (t * t);
      final col = style == 1 ? [clay, brass, const Color(0xFF8CC7E8), const Color(0xFFF2A7B5)][n % 4] : k;
      if (style == 2) {
        i.c.drawOval(Rect.fromCenter(center: o + const Offset(0, .3), width: .55, height: .6), i.fill(n.isEven ? col : light(col, .5)));
      } else {
        i.c.drawCircle(o + const Offset(0, .14), .15, i.fill(col));
      }
      i.glow(o + const Offset(0, .2), .75, const Color(0xFFFFD98A), .55);
    }
  }
}

void mat(Iso i, double x, double y, Color a, Color b, int style) => rug(i, x, y, 2.8, 1.8, a, b, style);

/// Towel ladder, stool and basket beside the bath.
void towels(Iso i, double x, double y, Color k, Color cloth, int style) {
  if (style == 2) {
    i.shade(x + .8, y + .8, .6);
    i.cyl(x + .8, y + .8, 0, .55, 1.2, .7, k, open: true);
    for (final (u, v, c) in [(.55, .65, cloth), (1.0, .65, light(cloth, .4)), (.8, 1.0, white)]) {
      i.cyl(x + u, y + v, .9, .26, .7, .26, c);
    }
    return;
  }
  for (final u in [x, x + 1.6]) {
    i.rod(i.p(u, y + .8), i.p(u, y + .05, 4.2), .13, k);
  }
  for (var n = 0; n < 4; n++) {
    final t = (n + .7) / 4.4;
    i.rod(i.p(x, y + .8 - .75 * t, 4.2 * t), i.p(x + 1.6, y + .8 - .75 * t, 4.2 * t), .1, k);
    if (n == 0 || (style == 1 && n == 2)) continue;
    i.box(x + .25, y + .82 - .75 * t, 4.2 * t - .85, 1.1, .16, .95, n.isEven ? cloth : light(cloth, .5), r: .06);
  }
}

/// Left behind by the old owners.
void clutter(Iso i, double x, double y) {
  i.shadow(x, y, 1.6, 1.4);
  const card = Color(0xFFB98F63);
  i.box(x, y, 0, 1.5, 1.3, 1.1, card);
  i.flat(x, y, 1.11, (c) => c.drawRect(const Rect.fromLTWH(.6, 0, .3, 1.3), i.fill(const Color(0xFFDDC7A0))));
  i.box(x + .3, y + .15, 1.1, .9, .9, .75, light(card, .1));
  i.flat(x + .3, y + .15, 1.86, (c) => c.drawRect(const Rect.fromLTWH(.32, 0, .22, .9), i.fill(const Color(0xFFDDC7A0))));
}
