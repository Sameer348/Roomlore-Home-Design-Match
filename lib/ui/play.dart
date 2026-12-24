import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart' hide Page;
import 'package:flutter/scheduler.dart';
import '../art.dart';
import '../game/board.dart';
import '../game/levels.dart';
import '../rooms/iso.dart' show light;
import '../rooms/rooms.dart' show Who;
import 'widgets.dart';

const winPay = 100, movePay = 5, extraMoves = 5, extraCost = 60;

/// What is new, shown before the level that brings it in.
const tips = {
  0: 'Swap two neighbours to line up three of a kind.',
  1: 'Line up four to make a roller. Tap it or swap it to clear a whole line.',
  2: 'An L or T shape makes a paint bomb. Five in a line make a swatch fan.',
  3: 'Swap two power pieces together for a much bigger effect.',
  4: 'Dust hides under some pieces. Match on top of it to sweep it away.',
  11: 'Match beside a moving box to unpack it.',
  21: 'Taped pieces cannot move. Match them where they are.',
  31: 'Dark dust needs two sweeps.',
  41: 'Strapped boxes need two matches beside them.',
};

/// Where every piece is drawn right now, and the short-lived effects on top.
class BoardView extends ChangeNotifier {
  BoardView(this.b, this.calm) {
    sync();
  }
  final Board b;
  final bool calm;
  final _rng = Random();
  final tiles = <Tile, Spot>{};
  late List<int> box, dust;
  final bits = <Bit>[];
  final fx = <(Fx, double)>[]; // effect, start time
  double clock = 0, shake = 0;
  int? held;
  (int, int)? hint;
  bool aiming = false;
  void Function(double)? _job;
  double _from = 0, _dur = 0;
  Completer<void>? _done;

  void sync() {
    tiles
      ..clear()
      ..addAll({for (var i = 0; i < cells; i++) if (b.tiles[i] != null) b.tiles[i]!: Spot((i % cols).toDouble(), (i ~/ cols).toDouble())});
    box = [...b.box];
    dust = [...b.dust];
  }

  void step(double dt) {
    clock += dt;
    shake = max(0, shake - dt * 3);
    for (final p in bits) {
      p.life -= dt;
      p.at += p.v * dt;
      p.v += const Offset(0, 14) * dt;
    }
    bits.removeWhere((p) => p.life <= 0);
    fx.removeWhere((f) => clock - f.$2 > .6);
    if (_job != null) {
      final t = _dur <= 0 ? 1.0 : min(1.0, (clock - _from) / _dur), job = _job!;
      job(t);
      if (t >= 1) {
        _job = null;
        _done!.complete();
      }
    }
    notifyListeners();
  }

  Future<void> run(double seconds, void Function(double t) f) {
    _from = clock;
    _dur = seconds;
    _job = f;
    return (_done = Completer()).future;
  }

  void burst(int cell, Color k, [int n = 6]) {
    for (var q = 0; q < (calm ? 2 : n); q++) {
      final a = _rng.nextDouble() * 2 * pi;
      bits.add(Bit(Offset(cell % cols + .5, cell ~/ cols + .5), Offset(cos(a), sin(a) - .6) * (2 + _rng.nextDouble() * 3), k, .35 + _rng.nextDouble() * .3));
    }
  }
}

class Spot {
  Spot(this.x, this.y);
  double x, y, scale = 1, sy = 1, alpha = 1;
}

class Bit {
  Bit(this.at, this.v, this.color, this.life);
  Offset at, v;
  final Color color;
  double life;
}

class Play extends StatefulWidget {
  const Play(this.level, {super.key, this.seed});
  final int level;
  final int? seed;
  @override
  State<Play> createState() => PlayState();
}

class PlayState extends State<Play> with SingleTickerProviderStateMixin {
  late final _store = Game.of(context).store, _sound = Game.of(context).sound;
  late final int _id = levelFor(widget.level);
  late Board board = openLevel(_id, seed: widget.seed);
  late BoardView view = BoardView(board, calmOf(context));
  late int moves = movesFor(_id);
  late List<int> _left = [for (final g in board.goals) g.left];
  late final List<int> _total = [..._left];
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  bool busy = true;
  double _idle = 0;
  Offset? _down;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ticker.start();
      _sound.music('puzzle');
      _begin();
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    view.dispose();
    super.dispose();
  }

  void _tick(Duration t) {
    final dt = min(.05, (t - _last).inMicroseconds / 1e6);
    _last = t;
    if (!busy && !view.aiming) {
      _idle += dt;
      if (_idle > (widget.level == 0 ? 1.2 : 6) && view.hint == null) view.hint = botMove(board);
    }
    view.step(dt);
  }

  Future<void> _begin() async {
    await card<void>(context, (c) => _Start(widget.level, board.goals, tips[widget.level]));
    if (mounted) setState(() => busy = false);
  }

  void _wake() {
    _idle = 0;
    view.hint = null;
  }

  // Input ---------------------------------------------------------------

  int? _cell(Offset p, double s) {
    final c = (p.dx / s).floor(), r = (p.dy / s).floor();
    return c < 0 || r < 0 || c >= cols || r >= rows ? null : r * cols + c;
  }

  void _press(Offset p, double s) {
    if (busy) return;
    _wake();
    final i = _cell(p, s);
    if (i == null) return;
    if (view.aiming) {
      if (board.tiles[i] != null || board.box[i] > 0) _hammer(i);
      return;
    }
    if (!board.free(i)) return;
    final h = view.held;
    if (h != null && h != i && Board.adjacent(h, i)) {
      view.held = null;
      _move(h, i);
      return;
    }
    if (h == i && board.tiles[i]!.power != Power.none) {
      view.held = null;
      return;
    }
    view.held = i;
    _down = p;
  }

  void _drag(Offset p, double s) {
    final d = _down, h = view.held;
    if (d == null || h == null || busy) return;
    final v = p - d;
    if (v.distance < s * .4) return;
    _down = null;
    view.held = null;
    final to = v.dx.abs() > v.dy.abs() ? (v.dx > 0 ? (h % cols < cols - 1 ? h + 1 : null) : (h % cols > 0 ? h - 1 : null)) : h + (v.dy > 0 ? cols : -cols);
    if (to != null && to >= 0 && to < cells) _move(h, to);
  }

  void _lift() {
    final h = view.held;
    if (_down == null || h == null || busy) return;
    _down = null;
    // A plain tap sets off a power piece; on anything else it selects.
    if (board.tiles[h]?.power != Power.none) {
      view.held = null;
      _move(h, h);
    }
  }

  // Turns ---------------------------------------------------------------

  Future<void> _move(int a, int b) async {
    if (busy || !board.free(a) || !board.free(b)) return;
    busy = true;
    final x = view.tiles[board.tiles[a]!]!, y = view.tiles[board.tiles[b]!]!, ok = a == b || board.canSwap(a, b);
    if (a != b) {
      final x0 = Offset(x.x, x.y), y0 = Offset(y.x, y.y);
      _sound.play(ok ? 'swap' : 'nope', .5);
      void slide(double t) {
        final p = Offset.lerp(x0, y0, t)!, q = Offset.lerp(y0, x0, t)!;
        x..x = p.dx..y = p.dy;
        y..x = q.dx..y = q.dy;
      }
      await view.run(ok ? .16 : .24, ok ? (t) => slide(easeOut.transform(t)) : (t) => slide(sin(t * pi) * .55));
      if (!mounted) return;
      if (!ok) {
        slide(0);
        busy = false;
        return;
      }
    }
    setState(() => moves--);
    await _show(board.play(a, b));
    if (mounted) await _settle();
  }

  Future<void> _show(List<Beat> beats) async {
    for (final (n, beat) in beats.indexed) {
      await _clear(beat, n);
      if (!mounted) return;
      await _fall(beat);
      if (!mounted) return;
    }
    view.sync();
  }

  Future<void> _clear(Beat beat, int chain) {
    const tick = .034, puff = .2;
    final bornAt = {for (final (_, at, from) in beat.born) for (final i in from) i: at};
    final heard = <Object>{};
    _sound.play('pop${min(chain, 4)}', .55);
    if (beat.boxes.isNotEmpty) _sound.play('box', .5);
    if (beat.fx.isNotEmpty) _sound.buzz(strong: true);
    return view.run(puff + beat.lastDelay * tick, (t) {
      final now = t * (puff + beat.lastDelay * tick);
      for (final f in beat.fx) {
        if (now < f.delay * tick || !heard.add(f)) continue;
        view.fx.add((f, view.clock));
        if (!view.calm && f.power == Power.bomb) view.shake = f.size > 2 ? 1 : .6;
        _sound.play(switch (f.power) { Power.bomb => 'bang', Power.rainbow => 'fan', _ => 'roller' }, .55);
      }
      for (final (i, left, d) in beat.boxes) {
        if (now < d * tick || !heard.add(('box', i))) continue;
        view.box[i] = left;
        view.burst(i, const Color(0xFFD9A268), 8);
      }
      for (final (i, left, d) in beat.dust) {
        if (now < d * tick || !heard.add(('dust', i))) continue;
        view.dust[i] = left;
        view.burst(i, const Color(0xFFCFC2B4), 5);
      }
      for (final (tile, i, d) in beat.gone) {
        final q = ((now - d * tick) / puff).clamp(0.0, 1.0), s = view.tiles[tile];
        if (s == null || q <= 0) continue;
        if (heard.add(tile) && tile.kind >= 0) view.burst(i, tileColors[tile.kind]);
        final to = bornAt[i];
        if (to != null) {
          // Pieces that make a power tile slide together.
          s.x = i % cols + (to % cols - i % cols) * easeOut.transform(q);
          s.y = i ~/ cols + (to ~/ cols - i ~/ cols) * easeOut.transform(q);
          s.alpha = q < .8 ? 1 : (1 - q) * 5;
        } else {
          s.scale = q < .3 ? 1 + q * .5 : 1.15 * (1 - (q - .3) / .7);
        }
      }
    }).then((_) {
      if (!mounted) return;
      for (final (tile, _, _) in beat.gone) {
        view.tiles.remove(tile);
      }
      for (final (tile, at, _) in beat.born) {
        view.tiles[tile] = Spot((at % cols).toDouble(), (at ~/ cols).toDouble());
      }
      setState(() => _left = beat.goals);
    });
  }

  Future<void> _fall(Beat beat) {
    if (beat.falls.isEmpty) return view.run(.05, (_) {});
    return view.run(.1 + .052 * beat.ticks, (t) {
      final now = pow(t, 1.25) * (beat.ticks + .9);
      beat.falls.forEach((tile, path) {
        final s = view.tiles.putIfAbsent(tile, () => Spot(path.first.$3.toDouble(), path.first.$2.toDouble()));
        final (endTick, er, ec) = path.last;
        if (now >= endTick) {
          // A soft squash on landing.
          s..x = ec.toDouble()..y = er.toDouble()..alpha = 1..sy = 1 - .13 * sin(min(1, (now - endTick) / .9) * pi);
          return;
        }
        for (var n = 1; n < path.length; n++) {
          if (now > path[n].$1) continue;
          final (t0, r0, c0) = path[n - 1];
          final (t1, r1, c1) = path[n];
          final q = ((now - t0) / (t1 - t0)).clamp(0.0, 1.0);
          s..x = c0 + (c1 - c0) * q..y = r0 + (r1 - r0) * q;
          break;
        }
        s.alpha = s.y < -.5 ? 0 : 1;
      });
    }).then((_) {
      for (final s in view.tiles.values) {
        s.sy = 1;
      }
    });
  }

  Future<void> _settle() async {
    if (board.won) return _won();
    if (moves <= 0) return _lost();
    if (!board.hasMove()) await _shuffle();
    if (!mounted) return;
    _wake();
    setState(() => busy = false);
  }

  Future<void> _shuffle() async {
    _sound.play('swap');
    await view.run(.18, (t) {
      for (final s in view.tiles.values) {
        s.scale = 1 - t * .9;
      }
    });
    if (!mounted) return;
    board.shuffle();
    view.sync();
    await view.run(.24, (t) {
      for (final s in view.tiles.values) {
        s.scale = .1 + .9 * easeOut.transform(t);
      }
    });
  }

  Future<void> _useShuffle() async {
    if (busy || _store.shuffles < 1) return;
    setState(() => busy = true);
    view..aiming = false..held = null;
    _store.useShuffle();
    await _shuffle();
    if (!mounted) return;
    _wake();
    setState(() => busy = false);
  }

  Future<void> _hammer(int i) async {
    busy = true;
    setState(() => view.aiming = false);
    _store.useHammer();
    _sound..play('box')..buzz(strong: true);
    await _show(board.hammer(i));
    if (mounted) await _settle();
  }

  // Endings -------------------------------------------------------------

  Future<void> _won() async {
    _sound..play('win')..buzz(strong: true);
    for (var n = 0; n < 5 && !view.calm; n++) {
      for (var q = 0; q < 4; q++) {
        view.burst(Random().nextInt(cells), tileColors[Random().nextInt(6)], 7);
      }
      await view.run(.12, (_) {});
      if (!mounted) return;
    }
    final bonus = moves * movePay;
    _store.win(winPay + bonus); // saved before the card, so closing the app loses nothing
    await card<void>(context, (c) => _Won(widget.level, bonus));
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _lost() async {
    _sound.play('lose');
    final r = await card<String>(context, (c) => _Lost(board.goals, _store.coins >= extraCost));
    if (!mounted) return;
    if (r == 'more' && _store.spend(extraCost)) {
      setState(() => moves += extraMoves);
      return _settle();
    }
    if (r == 'again') return _restart();
    Navigator.of(context).pop();
  }

  void _restart() {
    final old = view;
    setState(() {
      board = openLevel(_id);
      view = BoardView(board, calmOf(context));
      moves = movesFor(_id);
      _left = [for (final g in board.goals) g.left];
      busy = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    _wake();
  }

  Future<void> _pause() async {
    if (busy) return;
    busy = true;
    final r = await card<String>(context, dismissible: true, (c) => Paper(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text('Take a breather', style: head(26)),
      const SizedBox(height: 18),
      Clay('Keep playing', big: true, onTap: () => Navigator.pop(c)),
      const SizedBox(height: 16),
      Wrap(spacing: 12, runSpacing: 14, alignment: WrapAlignment.center, children: [
        Clay('Start over', color: gold, onTap: () => Navigator.pop(c, 'again')),
        Clay('Leave level', color: sand, onTap: () => Navigator.pop(c, 'leave')),
      ]),
    ])));
    if (!mounted) return;
    if (r == 'leave') return Navigator.of(context).pop();
    r == 'again' ? _restart() : setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final (a, b) = skies[_id ~/ levelsPerRoom];
    return PopScope(canPop: false, onPopInvokedWithResult: (did, _) => did ? null : _pause(), child: Scaffold(body: DecoratedBox(
      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [a, b])),
      child: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680), child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 0), child: Row(children: [
          RoundIcon(Icons.pause_rounded, 'Pause', onTap: _pause),
          Expanded(child: Text('Level ${widget.level + 1}', textAlign: TextAlign.center, style: head(24))),
          const Coins(),
        ])),
        Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 10), child: _goals()),
        Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Center(child: AspectRatio(aspectRatio: cols / rows, child: LayoutBuilder(builder: (_, z) {
          final s = z.maxWidth / cols;
          return Semantics(label: 'Puzzle board, $cols by $rows', child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _press(e.localPosition, s), onPointerMove: (e) => _drag(e.localPosition, s), onPointerUp: (_) => _lift(), onPointerCancel: (_) => _down = null,
            child: RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: BoardPaint(view)))));
        }))))),
        Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 14), child: _tools()),
      ])))))));
  }

  Widget _goals() => Container(
    padding: const EdgeInsets.fromLTRB(8, 8, 18, 8),
    decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(26), boxShadow: const [BoxShadow(color: Color(0x261F3A3D), blurRadius: 10, offset: Offset(0, 4))]),
    child: Row(children: [
      Semantics(label: '$moves moves left', liveRegion: true, excludeSemantics: true, child: AnimatedContainer(
        duration: const Duration(milliseconds: 200), width: 76, height: 66, decoration: BoxDecoration(color: moves <= 3 ? const Color(0xFFB83B28) : ink, borderRadius: BorderRadius.circular(20)),
        child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$moves', style: head(28, Colors.white).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          Text('moves', style: body(12, const Color(0xFFE6EEEA)).copyWith(height: 1.1)),
        ])))),
      Expanded(child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        for (final (n, g) in board.goals.indexed) Semantics(label: '${_left[n]} ${goalName(g)} to go', excludeSemantics: true, child: Column(mainAxisSize: MainAxisSize.min, children: [
          Mini.goal(g.type, max(0, g.kind), size: 40),
          SizedBox(height: 24, child: _left[n] == 0
            ? const Icon(Icons.check_circle_rounded, color: leaf, size: 23)
            : TweenAnimationBuilder(key: ValueKey(n), tween: Tween(begin: 1.0, end: 1 - _left[n] / _total[n]), duration: const Duration(milliseconds: 200),
                builder: (_, _, _) => Text('${_left[n]}', style: head(19).copyWith(fontFeatures: const [FontFeature.tabularFigures()])))),
        ])),
      ])),
    ]));

  Widget _tools() => ListenableBuilder(listenable: _store, builder: (_, _) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
    _tool(Icons.hardware_rounded, 'Hammer', _store.hammers, view.aiming, () {
      if (busy) return;
      _wake();
      view.held = null;
      setState(() => view.aiming = !view.aiming);
    }),
    const SizedBox(width: 12),
    Flexible(child: SizedBox(width: 150, child: Text(view.aiming ? 'Tap a piece to break it' : '', textAlign: TextAlign.center, style: head(15)))),
    const SizedBox(width: 12),
    _tool(Icons.shuffle_rounded, 'Shuffle', _store.shuffles, false, _useShuffle),
  ]));

  Widget _tool(IconData icon, String name, int left, bool on, VoidCallback tap) => Press(label: '$name, $left left', selected: on, onTap: left > 0 ? tap : null, child: Opacity(opacity: left > 0 ? 1 : .5, child: Stack(clipBehavior: Clip.none, children: [
    Container(width: 62, height: 62, decoration: BoxDecoration(color: on ? gold : paper, borderRadius: BorderRadius.circular(22), boxShadow: const [BoxShadow(color: Color(0x551F3A3D), offset: Offset(0, 4))]), child: Icon(icon, size: 32, color: ink)),
    Positioned(right: -6, top: -6, child: Container(
      constraints: const BoxConstraints(minWidth: 25, minHeight: 25), padding: const EdgeInsets.symmetric(horizontal: 6), alignment: Alignment.center,
      decoration: BoxDecoration(color: leaf, borderRadius: BorderRadius.circular(13), border: Border.all(color: paper, width: 2)), child: Text('$left', style: head(13, Colors.white)))),
  ])));
}

String goalName(Goal g) => switch (g.type) { GoalType.tile => tileNames[g.kind], GoalType.box => 'boxes', GoalType.dust => 'dust patches' };

class BoardPaint extends CustomPainter {
  BoardPaint(this.v) : super(repaint: v);
  final BoardView v;

  @override
  void paint(Canvas c, Size z) {
    final s = z.width / cols;
    if (v.shake > 0) c.translate(sin(v.clock * 70) * v.shake * s * .09, cos(v.clock * 57) * v.shake * s * .07);
    Offset mid(double x, double y) => Offset((x + .5) * s, (y + .5) * s);
    // The tray.
    final tray = Path();
    for (var i = 0; i < cells; i++) {
      if (!v.b.hole[i]) tray.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(i % cols * s, i ~/ cols * s, s, s).inflate(s * .09), Radius.circular(s * .26)));
    }
    c.drawPath(tray.shift(Offset(0, s * .08)), Paint()..color = const Color(0x401F3A3D)..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .1));
    c.drawPath(tray, fill(paper));
    for (var i = 0; i < cells; i++) {
      if (v.b.hole[i]) continue;
      final r = Rect.fromLTWH(i % cols * s, i ~/ cols * s, s, s);
      c.drawRRect(RRect.fromRectAndRadius(r.deflate(s * .025), Radius.circular(s * .17)), fill((i ~/ cols + i % cols).isEven ? const Color(0xFFEFE3CC) : const Color(0xFFE7D9BE)));
      if (v.dust[i] > 0) drawDust(c, r.center, s * .5, v.dust[i]);
      if (v.held == i) c.drawRRect(RRect.fromRectAndRadius(r.deflate(s * .05), Radius.circular(s * .17)), line(leaf, s * .07));
    }
    final hint = v.hint, wave = sin(v.clock * 5) * .5 + .5;
    v.tiles.forEach((t, p) {
      if (p.alpha <= 0 || p.scale <= .01) return;
      final o = mid(p.x, p.y + (1 - p.sy) * .4);
      final i = p.y.round() * cols + p.x.round();
      var k = p.scale;
      if (hint != null && (i == hint.$1 || i == hint.$2)) {
        k *= 1 + wave * .12;
        c.drawCircle(o, s * .5, Paint()..color = gold.withValues(alpha: .25 + wave * .4)..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .1));
      }
      if (t.power != Power.none) k *= 1 + sin(v.clock * 3 + t.id) * .025;
      if (p.alpha < 1) c.saveLayer(Rect.fromCenter(center: o, width: s * 1.5, height: s * 1.5), Paint()..color = Colors.black.withValues(alpha: p.alpha));
      drawTile(c, o, s * .43 * k, t.kind, t.power, sx: 2 - p.sy, sy: p.sy);
      if (p.alpha < 1) c.restore();
      if (t.taped) drawTape(c, o, s * .43 * k);
    });
    for (var i = 0; i < cells; i++) {
      if (v.box[i] > 0) drawBox(c, mid((i % cols).toDouble(), (i ~/ cols).toDouble()), s * .5, v.box[i]);
    }
    if (hint != null && hint.$1 != hint.$2) {
      final a = mid((hint.$1 % cols).toDouble(), (hint.$1 ~/ cols).toDouble()), b = mid((hint.$2 % cols).toDouble(), (hint.$2 ~/ cols).toDouble());
      final o = Offset.lerp(a, b, easeOut.transform((v.clock * .8) % 1))!;
      c.drawCircle(o, s * .15, fill(const Color(0xDDFFFFFF)));
      c.drawCircle(o, s * .15, line(ink, s * .035));
    }
    for (final (f, start) in v.fx) {
      _fx(c, s, f, (v.clock - start) / .6);
    }
    for (final p in v.bits) {
      c.drawCircle(p.at * s, s * .09 * min(1, p.life * 5), fill(p.color));
    }
    if (v.aiming) {
      for (var i = 0; i < cells; i++) {
        if (v.b.tiles[i] != null || v.b.box[i] > 0) c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(i % cols * s, i ~/ cols * s, s, s).deflate(s * .05), Radius.circular(s * .17)), line(gold.withValues(alpha: .5 + wave * .5), s * .045));
      }
    }
  }

  void _fx(Canvas c, double s, Fx f, double t) {
    if (t < 0 || t > 1) return;
    final o = Offset((f.cell % cols + .5) * s, (f.cell ~/ cols + .5) * s), fade = 1 - t, open = easeOut.transform(t);
    switch (f.power) {
      case Power.none:
        break;
      case Power.row || Power.col:
        final row = f.power == Power.row, w = s * .8 * fade;
        final r = row
          ? Rect.fromLTRB(max(0, o.dx - open * cols * s), o.dy - w / 2, min(cols * s, o.dx + open * cols * s), o.dy + w / 2)
          : Rect.fromLTRB(o.dx - w / 2, max(0, o.dy - open * rows * s), o.dx + w / 2, min(rows * s, o.dy + open * rows * s));
        for (final (n, k) in const [Color(0xFF2FB5A5), gold, Colors.white].indexed) {
          final d = w * .17 * n;
          c.drawRRect(RRect.fromRectAndRadius(row ? Rect.fromLTRB(r.left, r.top + d, r.right, r.bottom - d) : Rect.fromLTRB(r.left + d, r.top, r.right - d, r.bottom), Radius.circular(w / 2)), fill(k.withValues(alpha: .8 * fade)));
        }
      case Power.bomb:
        final r = (f.size + .5) * s * open;
        c.drawCircle(o, r, Paint()..shader = RadialGradient(colors: [Colors.white.withValues(alpha: fade), gold.withValues(alpha: .7 * fade), coral.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: o, radius: max(1, r))));
        c.drawCircle(o, r, line(Colors.white.withValues(alpha: fade), s * .16 * fade + .1));
      case Power.rainbow:
        for (final (n, i) in f.targets.indexed) {
          final e = Offset((i % cols + .5) * s, (i ~/ cols + .5) * s), k = tileColors[n % 6];
          c.drawLine(o, Offset.lerp(o, e, min(1, open * 1.4))!, line(light(k, .3).withValues(alpha: fade), s * .1 * fade + .1));
          c.drawCircle(e, s * .5 * open, line(k.withValues(alpha: fade), s * .07));
        }
    }
  }

  @override
  bool shouldRepaint(BoardPaint o) => o.v != v;
}

class _Start extends StatelessWidget {
  const _Start(this.level, this.goals, this.tip);
  final int level;
  final List<Goal> goals;
  final String? tip;
  @override
  Widget build(BuildContext context) => Paper(child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
    Text('Level ${level + 1}', style: head(30)),
    const SizedBox(height: 14),
    _GoalRow(goals),
    if (tip != null) ...[
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 14, 8), decoration: BoxDecoration(color: sand, borderRadius: BorderRadius.circular(20)),
        child: Row(children: [const Person(Who.mira, size: 64), const SizedBox(width: 10), Expanded(child: Text(tip!, style: body(16, ink)))])),
    ],
    const SizedBox(height: 20),
    Clay('Play', big: true, onTap: () => Navigator.pop(context)),
  ])));
}

class _GoalRow extends StatelessWidget {
  const _GoalRow(this.goals);
  final List<Goal> goals;
  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
    for (final g in goals) if (g.left > 0) Padding(padding: const EdgeInsets.symmetric(horizontal: 9), child: Semantics(label: '${g.left} ${goalName(g)}', excludeSemantics: true, child: Column(children: [
      Mini.goal(g.type, max(0, g.kind), size: 58), const SizedBox(height: 4), Text('${g.left}', style: head(22)),
    ]))),
  ]);
}

class _Won extends StatelessWidget {
  const _Won(this.level, this.bonus);
  final int level, bonus;
  @override
  Widget build(BuildContext context) => Paper(child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
    Person(level.isEven ? Who.mira : Who.theo, size: 130),
    Text(const ['Well done!', 'Beautiful work!', 'What an eye!', 'Neatly solved!'][level % 4], style: head(30), textAlign: TextAlign.center),
    const SizedBox(height: 14),
    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Mini.coin(size: 44), const SizedBox(width: 10),
      TweenAnimationBuilder(tween: IntTween(begin: 0, end: winPay + bonus), duration: const Duration(milliseconds: 800), curve: easeOut, builder: (_, v, _) => Text('+$v', style: head(36))),
    ]),
    const SizedBox(height: 4),
    Text(bonus > 0 ? 'Includes $bonus for moves you did not need' : 'Solved with the very last move', textAlign: TextAlign.center, style: body(15)),
    const SizedBox(height: 18),
    Clay('Back to the room', big: true, onTap: () => Navigator.pop(context)),
  ])));
}

class _Lost extends StatelessWidget {
  const _Lost(this.goals, this.canPay);
  final List<Goal> goals;
  final bool canPay;
  @override
  Widget build(BuildContext context) => Paper(child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
    Text('Out of moves', style: head(28)),
    const SizedBox(height: 4),
    Text('Still to go:', style: body(16)),
    const SizedBox(height: 10),
    _GoalRow(goals),
    const SizedBox(height: 18),
    Clay('Try again', big: true, onTap: () => Navigator.pop(context, 'again')),
    const SizedBox(height: 16),
    Wrap(spacing: 12, runSpacing: 14, alignment: WrapAlignment.center, children: [
      Clay('$extraMoves more moves: $extraCost', color: gold, lead: const Mini.coin(size: 22), onTap: canPay ? () => Navigator.pop(context, 'more') : null),
      Clay('Back to the room', color: sand, onTap: () => Navigator.pop(context, 'leave')),
    ]),
  ])));
}
