import 'dart:math' as math;
import 'package:flutter/material.dart' hide Page;
import '../art.dart';
import '../game/levels.dart';
import '../rooms/rooms.dart';
import 'play.dart';
import 'settings.dart';
import 'widgets.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => HomeState();
}

enum _Panel { main, jobs, styles }

class HomeState extends State<Home> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 650), value: 1);
  late final _store = Game.of(context).store, _sound = Game.of(context).sound;
  late int room = _store.current;
  _Panel _panel = _Panel.main;
  int _slot = 0, _pick = 0, _before = undone;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sound.music('home');
      _story();
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  /// Plays any scene that is due: a room's opening when it is first seen, its ending once it is finished.
  Future<void> _story() async {
    if (_busy) return;
    _busy = true;
    while (mounted && _store.told < rooms.length * 2) {
      final r = _store.told ~/ 2, ending = _store.told.isOdd;
      if (ending ? !_store.finished(r) : !_store.isOpen(r)) break;
      if (room != r) setState(() => room = r);
      if (!mounted) return;
      if (ending) {
        _sound.play('win');
        await card<void>(context, (c) => _RoomDone(r));
        if (!mounted) return;
        await talk(context, rooms[r].outro);
        if (!mounted) return;
        _sound.play('page');
        await notebook(context, r);
      } else {
        await talk(context, rooms[r].intro);
        if (!mounted) return;
      }
      _store.tell();
    }
    _busy = false;
  }

  Future<void> _play() async {
    await go<void>(context, Play(_store.level));
    if (!mounted) return;
    _sound.music('home');
    // New coins are for the room in progress, even if an older one was being looked at.
    setState(() => room = _store.allDone ? room : _store.current);
  }

  void _choose(int slot) {
    final now = _store.styles(room)[slot];
    setState(() {
      _panel = _Panel.styles;
      _slot = slot;
      _pick = now == undone ? 0 : now;
      _before = now;
    });
    _show(now, _pick);
  }

  void _show(int from, int to) {
    _sound.play('place', .6);
    _before = from;
    calmOf(context) ? _anim.value = 1 : _anim.forward(from: 0);
  }

  void _pickStyle(int s) {
    if (s == _pick) return;
    final from = _pick;
    setState(() => _pick = s);
    _show(from, s);
  }

  Future<void> _confirm() async {
    if (!_store.decorate(room, _slot, _pick)) return;
    _sound..play('coin')..buzz(strong: true);
    setState(() => _panel = _store.finished(room) ? _Panel.main : _Panel.jobs);
    await _story();
    if (mounted) setState(() {});
  }

  void _back() => setState(() => _panel = _panel == _Panel.styles ? _Panel.jobs : _Panel.main);

  @override
  Widget build(BuildContext context) {
    final (a, b) = skies[room];
    return PopScope(canPop: _panel == _Panel.main, onPopInvokedWithResult: (did, _) => did ? null : _back(), child: Scaffold(body: AnimatedContainer(
      duration: const Duration(milliseconds: 500), decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [a, b])),
      child: SafeArea(child: ListenableBuilder(listenable: _store, builder: (context, _) {
        final styles = [..._store.styles(room)];
        if (_panel == _Panel.styles) styles[_slot] = _pick;
        return Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 0), child: Row(children: [
            const Coins(),
            const Spacer(),
            RoundIcon(Icons.menu_book_rounded, 'House and notebook', onTap: _house),
            const SizedBox(width: 10),
            RoundIcon(Icons.settings_rounded, 'Settings', onTap: () => go<void>(context, const Settings()).then((_) {
              if (!mounted) return;
              setState(() {
                room = _store.current;
                _panel = _Panel.main;
              });
              _story(); // after a reset the story starts over
            })),
          ])),
          const SizedBox(height: 8),
          Semantics(header: true, child: Text(rooms[room].name, style: head(28))),
          Padding(padding: const EdgeInsets.only(top: 6), child: _Dots(_store.done(room))),
          Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), child: Center(child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320), switchInCurve: easeOut, child: AnimatedBuilder(key: ValueKey(room), animation: _anim, builder: (_, _) => RoomView(room, styles, slot: _anim.value < 1 && _panel == _Panel.styles ? _slot : null, before: _before, t: _anim.value)))))),
          AnimatedSize(duration: const Duration(milliseconds: 240), curve: easeOut, alignment: Alignment.bottomCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: switch (_panel) {
            _Panel.main => _main(),
            _Panel.jobs => _jobs(),
            _Panel.styles => _styles(),
          })),
        ]);
      })))));
  }

  Widget _main() {
    final ready = !_store.finished(room) && [for (final (n, s) in _store.styles(room).indexed) if (s == undone && costs[n] <= _store.coins) n].isNotEmpty;
    return Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 18), child: Row(children: [
      Expanded(child: Stack(clipBehavior: Clip.none, children: [
        SizedBox(width: double.infinity, child: Clay('Decorate', big: true, color: gold, onTap: () => setState(() => _panel = _Panel.jobs))),
        if (ready) const Positioned(right: -2, top: -6, child: IgnorePointer(child: CircleAvatar(radius: 11, backgroundColor: coral, child: Icon(Icons.priority_high_rounded, size: 15, color: Colors.white)))),
      ])),
      const SizedBox(width: 14),
      Expanded(child: Clay('Level ${_store.level + 1}', big: true, lead: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 30), onTap: _play)),
    ]));
  }

  Widget _sheet({required String title, required Widget child}) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 10), padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
    decoration: const BoxDecoration(color: paper, borderRadius: BorderRadius.vertical(top: Radius.circular(28)), boxShadow: [BoxShadow(color: Color(0x331F3A3D), blurRadius: 18, offset: Offset(0, -4))]),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        Expanded(child: Text(title, style: head(21))),
        Press(label: 'Close', onTap: _back, child: const SizedBox.square(dimension: 44, child: Icon(Icons.close_rounded, color: ink))),
      ]),
      child,
    ]));

  Widget _jobs() {
    final styles = _store.styles(room);
    return _sheet(title: _store.finished(room) ? 'Change any style, free' : 'What shall we fix?', child: SizedBox(height: math.min(238, MediaQuery.sizeOf(context).height * .3), child: GridView.builder(
      padding: const EdgeInsets.only(bottom: 6), itemCount: slotsPerRoom,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisExtent: 52, crossAxisSpacing: 10, mainAxisSpacing: 8),
      itemBuilder: (_, n) {
        final done = styles[n] != undone, can = done || _store.coins >= costs[n];
        return Press(
          label: '${rooms[room].slots[n].name}, ${done ? 'done, change style' : can ? 'costs ${costs[n]} coins' : 'needs ${costs[n]} coins, win more levels'}',
          onTap: can ? () => _choose(n) : _short,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: done ? const Color(0xFFE0F0E4) : sand, borderRadius: BorderRadius.circular(18)),
            child: Row(children: [
              Expanded(child: Text(rooms[room].slots[n].name, style: head(16), maxLines: 2, overflow: TextOverflow.ellipsis)),
              if (done) const Icon(Icons.check_circle_rounded, color: leaf, size: 26)
              else ...[const Mini.coin(size: 20), const SizedBox(width: 4), Text('${costs[n]}', style: head(17, can ? ink : const Color(0xFFB03A28)))],
            ])));
      })));
  }

  void _short() {
    _sound.play('nope');
    ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating, backgroundColor: ink, duration: const Duration(seconds: 3), content: Text('Win a level to earn more coins.', style: body(15, Colors.white)),
      action: SnackBarAction(label: 'Play', textColor: gold, onPressed: _play)));
  }

  Widget _styles() {
    final s = rooms[room].slots[_slot], paid = _store.styles(room)[_slot] != undone;
    return _sheet(title: s.name, child: Column(children: [
      SizedBox(height: 142, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var n = 0; n < s.styles.length; n++) ...[
          if (n > 0) const SizedBox(width: 10),
          Expanded(child: Press(label: s.styles[n].$1, selected: n == _pick, onTap: () => _pickStyle(n), child: Column(children: [
            Expanded(child: AnimatedContainer(
              duration: const Duration(milliseconds: 160), padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: n == _pick ? leaf : const Color(0x00000000), width: 3)),
              child: PieceView(room, _slot, n))),
            SizedBox(height: 38, child: Center(child: Text(s.styles[n].$1, textAlign: TextAlign.center, maxLines: 2, style: head(14, n == _pick ? leaf : ink)))),
          ]))),
        ],
      ])),
      const SizedBox(height: 8),
      Clay(paid ? 'Use this style' : 'Place it for ${costs[_slot]}', lead: paid ? null : const Mini.coin(size: 24), onTap: _confirm),
      const SizedBox(height: 4),
    ]));
  }

  Future<void> _house() async {
    final r = await go<int>(context, const House());
    if (r == null || !mounted) return;
    setState(() {
      room = r;
      _panel = _Panel.main;
    });
  }
}

class _Dots extends StatelessWidget {
  const _Dots(this.done);
  final int done;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: Row(mainAxisSize: MainAxisSize.min, children: [
    for (var n = 0; n < slotsPerRoom; n++) AnimatedContainer(
      duration: const Duration(milliseconds: 240), width: 18, height: 8, margin: const EdgeInsets.symmetric(horizontal: 2.5),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(4), color: n < done ? leaf : const Color(0x33203A3D))),
  ]));
}

class _RoomDone extends StatelessWidget {
  const _RoomDone(this.room);
  final int room;
  @override
  Widget build(BuildContext context) => Paper(child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
    Text('${rooms[room].name} finished!', style: head(26), textAlign: TextAlign.center),
    const SizedBox(height: 8),
    SizedBox(height: 270, child: RoomView(room, Game.of(context).store.styles(room))),
    const SizedBox(height: 8),
    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.hardware_rounded, color: ink), Text(' +1   ', style: head(18)), const Icon(Icons.shuffle_rounded, color: ink), Text(' +1', style: head(18)),
    ]),
    const SizedBox(height: 14),
    Clay('Lovely', onTap: () => Navigator.pop(context)),
  ])));
}

/// All eight rooms, and the notebook pages found so far.
class House extends StatelessWidget {
  const House({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Game.of(context).store;
    return Page(title: 'Number 8, Lantern Row', child: GridView.builder(
      padding: const EdgeInsets.only(top: 6, bottom: 28), itemCount: roomCount,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 240, mainAxisExtent: 246, crossAxisSpacing: 12, mainAxisSpacing: 12),
      itemBuilder: (c, r) {
        final open = s.isOpen(r), done = s.finished(r);
        return Container(
          padding: const EdgeInsets.all(8), decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [skies[r].$1, skies[r].$2])),
          child: Column(children: [
            Expanded(child: Press(
              label: '${rooms[r].name}, ${open ? '${s.done(r)} of $slotsPerRoom done' : 'locked'}', onTap: open ? () => Navigator.pop(c, r) : null,
              child: Column(children: [
                Expanded(child: Stack(alignment: Alignment.center, children: [
                  Opacity(opacity: open ? 1 : .45, child: RoomView(r, s.styles(r))),
                  if (!open) const CircleAvatar(radius: 22, backgroundColor: paper, child: Icon(Icons.lock_rounded, color: ink)),
                ])),
                Text(rooms[r].name, style: head(17)),
              ]))),
            SizedBox(height: 40, child: done
              ? Press(label: 'Read the ${rooms[r].name} notebook page', onTap: () => notebook(c, r), child: Center(child: Text('Read the page', style: head(15, leaf).copyWith(decoration: TextDecoration.underline, decorationColor: leaf))))
              : Center(child: Text(open ? '${s.done(r)} of $slotsPerRoom' : 'Finish the room before', style: body(13)))),
          ]));
      }));
  }
}
