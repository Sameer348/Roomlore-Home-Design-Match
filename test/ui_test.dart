import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomlore/audio.dart';
import 'package:roomlore/game/board.dart';
import 'package:roomlore/game/levels.dart';
import 'package:roomlore/main.dart';
import 'package:roomlore/rooms/rooms.dart';
import 'package:roomlore/store.dart';
import 'package:roomlore/ui/home.dart';
import 'package:roomlore/ui/play.dart';
import 'package:roomlore/ui/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, Object> save({int coins = 0, int level = 0, int told = 1, String? styles}) => {'save': jsonEncode({'coins': coins, 'level': level, 'told': told, 'styles': styles ?? '3' * 64})};

Future<Store> open(WidgetTester t, {Widget home = const Home(), Map<String, Object> saved = const {}, Size size = const Size(390, 844), double text = 1}) async {
  t.view..physicalSize = size..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(t.platformDispatcher.clearAllTestValues);
  SharedPreferences.setMockInitialValues(saved);
  final s = Store(await SharedPreferences.getInstance());
  await t.pumpWidget(Roomlore(store: s, sound: Sound(s), home: home));
  await frames(t, 25);
  return s;
}

Future<void> frames(WidgetTester t, int n) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 33));
  }
}

void main() {
  testWidgets('first run: story, then a job is bought, placed and saved', (t) async {
    final s = await open(t, saved: save(coins: 100, told: 0));
    expect(find.textContaining('You must be the new designer'), findsOneWidget);
    for (var n = 0; n < 4; n++) {
      await t.tapAt(const Offset(200, 760));
      await frames(t, 12);
    }
    expect(s.told, 1);
    await t.tap(find.text('Decorate'));
    await frames(t, 12);
    await t.tap(find.text('Walls'));
    await frames(t, 25);
    await t.tap(find.text('Coral Panels'));
    await frames(t, 25);
    expect(s.styles(0)[0], undone, reason: 'looking is free');
    await t.tap(find.text('Place it for 100'));
    await frames(t, 25);
    expect((s.styles(0)[0], s.coins), (1, 0));
    // Nothing left to spend: the next job explains why.
    await t.tap(find.text('Floor'));
    await frames(t, 12);
    expect(find.text('Win a level to earn more coins.'), findsOneWidget);
    expect(Store(await SharedPreferences.getInstance()).styles(0)[0], 1);
  });

  testWidgets('the last piece ends the room, tells the story and opens the next', (t) async {
    final s = await open(t, saved: save(coins: 200, styles: '00000003${'3' * 56}'));
    await t.tap(find.text('Decorate'));
    await frames(t, 12);
    await t.tap(find.text('Coffee table'));
    await frames(t, 25);
    await t.tap(find.text('Place it for 150'));
    await frames(t, 25);
    expect(find.text('Living Room finished!'), findsOneWidget);
    await t.tap(find.text('Lovely'));
    await frames(t, 15);
    for (var n = 0; n < 2; n++) {
      await t.tapAt(const Offset(200, 760));
      await frames(t, 15);
    }
    expect(find.textContaining('I bought this house'), findsOneWidget);
    await t.tap(find.text('Keep this page'));
    await frames(t, 25);
    expect(find.textContaining('The oven door'), findsOneWidget);
    for (var n = 0; n < 2; n++) {
      await t.tapAt(const Offset(200, 760));
      await frames(t, 15);
    }
    expect((s.told, s.current, s.hammers), (3, 1, 4));
    expect(t.state<HomeState>(find.byType(Home)).room, 1);
  });

  testWidgets('a level is played by dragging, won, paid and counted', (t) async {
    final s = await open(t, saved: save());
    await t.tap(find.text('Level 1'));
    await frames(t, 20);
    await t.tap(find.text('Play'));
    await frames(t, 20);
    final p = t.state<PlayState>(find.byType(Play)), box = t.getRect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BoardPaint)), z = box.width / cols;
    var turns = 0;
    while (find.text('Back to the room').evaluate().isEmpty && turns++ < 40) {
      final before = p.moves;
      final (a, b) = botMove(p.board);
      final from = box.topLeft + Offset((a % cols + .5) * z, (a ~/ cols + .5) * z);
      a == b ? await t.tapAt(from) : await t.dragFrom(from, Offset((b % cols - a % cols) * z, (b ~/ cols - a ~/ cols) * z));
      for (var n = 0; n < 400 && p.busy && find.text('Back to the room').evaluate().isEmpty; n++) {
        await t.pump(const Duration(milliseconds: 33));
      }
      expect(p.moves, before - 1);
      if (find.text('Out of moves').evaluate().isNotEmpty) fail('the bot lost level 1');
    }
    await frames(t, 30);
    expect(s.level, 1);
    expect(s.coins, winPay + p.moves * movePay);
    await t.tap(find.text('Back to the room'));
    await frames(t, 20);
    expect(find.text('Level 2'), findsOneWidget);
  });

  testWidgets('a swap without a match costs nothing; hammer and shuffle are counted', (t) async {
    final s = await open(t, home: const Play(12, seed: 4), saved: save());
    await t.tap(find.text('Play'));
    await frames(t, 20);
    final p = t.state<PlayState>(find.byType(Play)), box = t.getRect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BoardPaint)), z = box.width / cols;
    Offset at(int i) => box.topLeft + Offset((i % cols + .5) * z, (i ~/ cols + .5) * z);
    final bad = [for (var i = 0; i < cells - 1; i++) if (i % cols < cols - 1 && p.board.free(i) && p.board.free(i + 1) && !p.board.canSwap(i, i + 1)) i].first, start = p.moves;
    await t.dragFrom(at(bad), Offset(z, 0));
    await frames(t, 20);
    expect((p.moves, p.busy), (start, false));
    await t.tap(find.bySemanticsLabel(RegExp('^Hammer')));
    await frames(t, 5);
    await t.tapAt(at([for (var i = 0; i < cells; i++) if (p.board.box[i] > 0) i].first));
    await frames(t, 120);
    expect((s.hammers, p.moves), (2, start));
    await t.tap(find.bySemanticsLabel(RegExp('^Shuffle')));
    await frames(t, 30);
    expect(s.shuffles, 2);
  });

  testWidgets('running out of moves offers a retry or paid moves', (t) async {
    final s = await open(t, home: const Play(30, seed: 2), saved: save(coins: 70));
    await t.tap(find.text('Play'));
    await frames(t, 20);
    final p = t.state<PlayState>(find.byType(Play)), box = t.getRect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BoardPaint)), z = box.width / cols;
    p.moves = 1;
    final (a, b) = p.board.moves().firstWhere((m) => m.$1 != m.$2);
    await t.dragFrom(box.topLeft + Offset((a % cols + .5) * z, (a ~/ cols + .5) * z), Offset((b % cols - a % cols) * z, (b ~/ cols - a ~/ cols) * z));
    for (var n = 0; n < 300 && find.text('Out of moves').evaluate().isEmpty; n++) {
      await t.pump(const Duration(milliseconds: 33));
    }
    await frames(t, 20);
    await t.tap(find.textContaining('5 more moves'));
    await frames(t, 20);
    expect((p.moves, s.coins, p.busy), (5, 10, false));
  });

  testWidgets('screens fit small phones, tablets and large text', (t) async {
    for (final (size, text) in const [(Size(320, 568), 1.0), (Size(360, 640), 2.0), (Size(1024, 1366), 1.0), (Size(1280, 800), 1.0)]) {
      for (final home in const <Widget>[Home(), Play(41), House(), Settings(), Legal('Privacy', [('a', 'b')])]) {
        await open(t, home: home, saved: save(coins: 5000, level: 88, told: 16, styles: '1' * 64), size: size, text: text);
        expect(t.takeException(), isNull, reason: '$home at $size');
        if (home is Home) {
          for (final x in ['Decorate', 'Window']) {
            await t.ensureVisible(find.text(x).first);
            await t.tap(find.text(x).first);
            await frames(t, 25);
            expect(t.takeException(), isNull, reason: '$x at $size');
          }
        }
        await t.pumpWidget(const SizedBox());
      }
    }
  });

  test('a broken save starts fresh instead of crashing', () async {
    for (final bad in ['', '{', '[1]', '{"coins":"x","level":-4,"styles":"12"}', '{"styles":"${'9' * 64}"}']) {
      SharedPreferences.setMockInitialValues({'save': bad});
      final s = Store(await SharedPreferences.getInstance());
      expect((s.coins, s.level, s.current), (0, 0, 0));
    }
  });

  test('ten wins pay for a room, and jobs cannot be taken without coins', () async {
    expect(costs.reduce((a, b) => a + b), winPay * levelsPerRoom);
    SharedPreferences.setMockInitialValues({});
    final s = Store(await SharedPreferences.getInstance());
    expect(s.decorate(0, 0, 0), isFalse);
    s.win(5000);
    expect(s.decorate(1, 0, 0), isFalse, reason: 'the next room is still locked');
    expect(rooms.length, roomCount);
    expect(rooms.every((r) => r.slots.length == slotsPerRoom && r.slots.every((s) => s.styles.length == undone)), isTrue);
  });
}
