import 'dart:math' as math;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart' hide Page;
import '../art.dart';
import '../audio.dart';
import '../rooms/iso.dart' show Iso;
import '../rooms/rooms.dart';
import '../store.dart';

const easeOut = Cubic(.23, 1, .32, 1), pop = Cubic(.3, 1.5, .5, 1);

TextStyle head(double s, [Color c = ink]) => TextStyle(fontFamily: 'Fredoka', fontWeight: FontWeight.w600, fontSize: s, color: c, height: 1.15);
TextStyle body([double s = 16, Color c = inkSoft]) => TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w500, fontSize: s, color: c, height: 1.45);

/// The two backdrop colours of each room, top and bottom.
const skies = [
  (Color(0xFFBFE3DC), Color(0xFFF5E9D2)), (Color(0xFFFCE3B6), Color(0xFFF9F1DF)), (Color(0xFFD5CBEA), Color(0xFFF7E6E4)), (Color(0xFFB4DFE6), Color(0xFFF0F5EA)),
  (Color(0xFFC4D9BE), Color(0xFFF5EBD4)), (Color(0xFFFBD0C2), Color(0xFFFDF0D3)), (Color(0xFFB9E2C5), Color(0xFFF3F3DA)), (Color(0xFFB9CDE8), Color(0xFFF8E7D6)),
];

/// Shared by every screen.
class Game extends InheritedWidget {
  const Game({super.key, required this.store, required this.sound, required super.child});
  final Store store;
  final Sound sound;
  static Game of(BuildContext c) => c.getInheritedWidgetOfExactType<Game>()!;
  @override
  bool updateShouldNotify(Game oldWidget) => false;
}

bool calmOf(BuildContext c) => Game.of(c).store.calm || MediaQuery.disableAnimationsOf(c);

Future<T?> go<T>(BuildContext c, Widget page) => Navigator.of(c).push(PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 260), reverseTransitionDuration: const Duration(milliseconds: 180),
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (c, a, _, child) => FadeTransition(opacity: CurvedAnimation(parent: a, curve: easeOut), child: child)));

/// A card in the middle of a dimmed screen.
Future<T?> card<T>(BuildContext c, WidgetBuilder build, {bool dismissible = false}) => showGeneralDialog<T>(
  context: c, barrierDismissible: dismissible, barrierLabel: 'Close', barrierColor: const Color(0x991F3A3D), transitionDuration: const Duration(milliseconds: 260),
  transitionBuilder: (c, a, _, child) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .92, end: 1.0).animate(CurvedAnimation(parent: a, curve: easeOut)), child: child)),
  pageBuilder: (c, _, _) => SafeArea(minimum: const EdgeInsets.all(20), child: Center(child: Material(type: MaterialType.transparency, child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 400), child: Builder(builder: build))))));

class Paper extends StatelessWidget {
  const Paper({super.key, required this.child, this.padding = const EdgeInsets.all(22)});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(28), border: Border.all(color: Colors.white, width: 3), boxShadow: const [BoxShadow(color: Color(0x401F3A3D), blurRadius: 24, offset: Offset(0, 10))]),
    child: child);
}

/// Anything pressable: shrinks at once under the finger.
class Press extends StatefulWidget {
  const Press({super.key, required this.onTap, required this.child, required this.label, this.selected});
  final VoidCallback? onTap;
  final Widget child;
  final String label;
  final bool? selected;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  void _set(bool v) => setState(() => _down = v);
  void _tap() {
    Game.of(context).sound.play('tap', .5);
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    return Semantics(
      button: true, enabled: on, label: widget.label, selected: widget.selected, excludeSemantics: true, onTap: on ? _tap : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: on ? (_) => _set(true) : null, onTapCancel: () => _set(false), onTapUp: (_) => _set(false), onTap: on ? _tap : null,
        child: AnimatedScale(scale: _down ? .95 : 1, duration: Duration(milliseconds: _down ? 80 : 180), curve: easeOut, child: widget.child)));
  }
}

/// A chunky clay button with a solid lower edge.
class Clay extends StatelessWidget {
  const Clay(this.text, {super.key, required this.onTap, this.color = leaf, this.lead, this.big = false});
  final String text;
  final Widget? lead;
  final VoidCallback? onTap;
  final Color color;
  final bool big;
  @override
  Widget build(BuildContext context) {
    final k = onTap == null ? const Color(0xFFD5D8D0) : color, on = onTap == null ? inkSoft : (k.computeLuminance() > .4 ? ink : Colors.white);
    return Press(onTap: onTap, label: text, child: Container(
      constraints: BoxConstraints(minHeight: big ? 62 : 48, minWidth: big ? 130 : 0), padding: EdgeInsets.symmetric(horizontal: big ? 16 : 18, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(big ? 24 : 18),
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(k, Colors.white, .12)!, k]),
        boxShadow: [BoxShadow(color: Color.lerp(k, ink, .45)!, offset: const Offset(0, 4)), const BoxShadow(color: Color(0x331F3A3D), blurRadius: 10, offset: Offset(0, 8))]),
      child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
        if (lead != null) ...[lead!, const SizedBox(width: 8)],
        Flexible(child: big ? FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, style: head(24, on))) : Text(text, textAlign: TextAlign.center, style: head(18, on))),
      ])));
  }
}

class RoundIcon extends StatelessWidget {
  const RoundIcon(this.icon, this.label, {super.key, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Press(label: label, onTap: onTap, child: Container(
    width: 48, height: 48, decoration: const BoxDecoration(shape: BoxShape.circle, color: paper, boxShadow: [BoxShadow(color: Color(0x331F3A3D), blurRadius: 8, offset: Offset(0, 3))]),
    child: Icon(icon, color: ink, size: 25)));
}

class Coins extends StatelessWidget {
  const Coins({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Game.of(context).store;
    return ListenableBuilder(listenable: s, builder: (_, _) => Semantics(label: '${s.coins} coins', excludeSemantics: true, child: Container(
      height: 44, padding: const EdgeInsets.fromLTRB(6, 0, 16, 0),
      decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(22), boxShadow: const [BoxShadow(color: Color(0x331F3A3D), blurRadius: 8, offset: Offset(0, 3))]),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Mini.coin(size: 32),
        const SizedBox(width: 7),
        TweenAnimationBuilder(tween: IntTween(begin: s.coins, end: s.coins), duration: const Duration(milliseconds: 600), curve: easeOut,
          builder: (_, v, _) => Text('$v', style: head(20).copyWith(fontFeatures: const [FontFeature.tabularFigures()]))),
      ]))));
  }
}

/// A page with a back button and a title.
class Page extends StatelessWidget {
  const Page({super.key, required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(bottom: false, minimum: const EdgeInsets.symmetric(horizontal: 16), child: Center(child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 720), child: Column(children: [
      Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
        RoundIcon(Icons.arrow_back_rounded, 'Back', onTap: () => Navigator.of(context).maybePop()),
        const SizedBox(width: 12),
        Expanded(child: Semantics(header: true, child: Text(title, style: head(26), maxLines: 1, overflow: TextOverflow.ellipsis))),
      ])),
      Expanded(child: child),
    ])))));
}

/// The room as an isometric model. When [slot] is set, that piece pops into place (or is wiped on, for walls).
class RoomView extends StatelessWidget {
  const RoomView(this.room, this.styles, {super.key, this.slot, this.before, this.t = 1});
  final int room;
  final List<int> styles;
  final int? slot, before;
  final double t;
  @override
  Widget build(BuildContext context) => Semantics(image: true, label: '${rooms[room].name}, ${styles.where((s) => s != undone).length} of $slotsPerRoom pieces done',
    child: RepaintBoundary(child: AspectRatio(aspectRatio: 18.2 / 18.6, child: CustomPaint(painter: _RoomPaint(room, styles, slot, before, t)))));
}

class _RoomPaint extends CustomPainter {
  _RoomPaint(this.room, this.styles, this.slot, this.before, this.t);
  final int room;
  final List<int> styles;
  final int? slot, before;
  final double t;

  @override
  void paint(Canvas c, Size z) {
    final k = z.width / 18.2;
    c.translate(z.width / 2, 7.7 * k);
    c.scale(k);
    c.drawOval(const Rect.fromLTRB(-8, 6.4, 8, 11.6), Paint()..color = const Color(0x331F3A3D)..maskFilter = const MaskFilter.blur(BlurStyle.normal, .7));
    if (slot == null || t >= 1) return paintRoom(c, rooms[room], styles);
    final s = rooms[room].slots[slot!];
    final (x, y, h) = s.spot;
    final o = Iso.at(x, y, h);
    for (var n = 0; n < slotsPerRoom; n++) {
      if (n != slot) {
        paintRoom(c, rooms[room], styles, only: n);
        continue;
      }
      c.save();
      if (s.wall) {
        paintRoom(c, rooms[room], [...styles]..[n] = before!, only: n);
        c.clipRect(Rect.fromLTRB(-10, -10, -10 + 20 * easeOut.transform(t), 12));
      } else {
        final p = pop.transform(t);
        c.translate(o.dx, o.dy + h);
        c.scale(.75 + .25 * p, .6 + .4 * p);
        c.translate(-o.dx, -o.dy - h);
      }
      paintRoom(c, rooms[room], styles, only: n);
      c.restore();
    }
    // A puff of dust and a few sparks.
    for (var n = 0; n < 12; n++) {
      final a = n * .5236, far = (s.wall ? 3.4 : 2.2) * easeOut.transform(t);
      final at = o + Offset(math.cos(a) * far, math.sin(a) * far * .6 - t * .5);
      c.drawCircle(at, .55 * (1 - t), Paint()..color = (n % 3 == 0 ? gold : Colors.white).withValues(alpha: .85 * (1 - t)));
    }
  }

  @override
  bool shouldRepaint(_RoomPaint o) => o.room != room || o.t != t || o.slot != slot || !listEquals(o.styles, styles);
}

/// One piece on its own, for the style cards.
class PieceView extends StatelessWidget {
  const PieceView(this.room, this.slot, this.style, {super.key});
  final int room, slot, style;
  @override
  Widget build(BuildContext context) => RepaintBoundary(child: ClipRRect(borderRadius: BorderRadius.circular(14), child: CustomPaint(size: Size.infinite, painter: _PiecePaint(room, slot, style))));
}

class _PiecePaint extends CustomPainter {
  const _PiecePaint(this.room, this.slot, this.style);
  final int room, slot, style;
  @override
  void paint(Canvas c, Size z) {
    final s = rooms[room].slots[slot], whole = slot < 2;
    final (x, y, h) = s.spot;
    c.drawRect(Offset.zero & z, Paint()..color = skies[room].$2);
    final o = whole ? (slot == 0 ? const Offset(0, -1.4) : const Offset(0, 5)) : Iso.at(x, y, h);
    c.translate(z.width / 2, z.height / 2);
    c.scale(math.min(z.width, z.height) / (whole ? 8 : s.name.contains('light') || s.name == 'Garland' ? 9 : 6.6));
    c.translate(-o.dx, -o.dy);
    paintSlot(Iso(c), s, style);
  }

  @override
  bool shouldRepaint(_PiecePaint o) => o.room != room || o.slot != slot || o.style != style;
}

class Person extends StatelessWidget {
  const Person(this.who, {super.key, this.size = 120});
  final Who who;
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(size: Size(size, size * 1.18), painter: _PersonPaint(who)));
}

class _PersonPaint extends CustomPainter {
  const _PersonPaint(this.who);
  final Who who;
  @override
  void paint(Canvas c, Size z) {
    c.scale(z.width / 2.2);
    c.translate(1.1, 1.58);
    c.clipRect(const Rect.fromLTRB(-1.2, -1.6, 1.2, 1));
    drawPerson(c, who);
  }

  @override
  bool shouldRepaint(_PersonPaint o) => o.who != who;
}

/// Mira and Theo talk; tap to go on.
Future<void> talk(BuildContext context, List<(Who, String)> lines) => showGeneralDialog<void>(
  context: context, barrierColor: const Color(0x801F3A3D), transitionDuration: const Duration(milliseconds: 280),
  transitionBuilder: (c, a, _, child) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .06), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: easeOut)), child: child)),
  pageBuilder: (_, _, _) => _Talk(lines));

class _Talk extends StatefulWidget {
  const _Talk(this.lines);
  final List<(Who, String)> lines;
  @override
  State<_Talk> createState() => _TalkState();
}

class _TalkState extends State<_Talk> {
  int _n = 0;
  void _next() => _n + 1 < widget.lines.length ? setState(() => _n++) : Navigator.pop(context);
  @override
  Widget build(BuildContext context) {
    final (who, text) = widget.lines[_n];
    final mira = who == Who.mira;
    return PopScope(canPop: false, child: Material(type: MaterialType.transparency, child: Press(label: '${mira ? 'Mira' : 'Theo'}: $text. Next', onTap: _next, child: SafeArea(minimum: const EdgeInsets.fromLTRB(16, 0, 16, 28), child: Align(alignment: Alignment.bottomCenter, child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: AnimatedSwitcher(duration: const Duration(milliseconds: 220), switchInCurve: easeOut, layoutBuilder: (now, _) => now!, child: Column(key: ValueKey(_n), mainAxisSize: MainAxisSize.min, crossAxisAlignment: mira ? CrossAxisAlignment.start : CrossAxisAlignment.end, children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Person(who, size: 170)),
        SizedBox(width: double.infinity, child: Paper(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(mira ? 'Mira' : 'Theo', style: head(19, mira ? const Color(0xFF8A5A00) : leaf)),
          const SizedBox(height: 6),
          Text(text, style: body(17, ink)),
          const SizedBox(height: 10),
          Align(alignment: Alignment.centerRight, child: Text(_n + 1 < widget.lines.length ? 'Tap to go on' : 'Tap to close', style: body(13))),
        ]))),
      ]))))))));
  }
}

/// A page from Odile's notebook.
Future<void> notebook(BuildContext context, int room) => card(context, dismissible: true, (c) => Container(
  padding: const EdgeInsets.fromLTRB(26, 24, 26, 22),
  decoration: BoxDecoration(color: const Color(0xFFFFF6DF), borderRadius: BorderRadius.circular(10), boxShadow: const [BoxShadow(color: Color(0x551F3A3D), blurRadius: 24, offset: Offset(0, 10))]),
  child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('Odile\'s notebook', style: body(13)),
    Text(rooms[room].name, style: head(24)),
    const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, color: Color(0xFFD9C79E))),
    Text(rooms[room].page, style: body(17, ink).copyWith(height: 1.65)),
    const SizedBox(height: 18),
    Center(child: Clay('Keep this page', onTap: () => Navigator.pop(c))),
  ]))));
