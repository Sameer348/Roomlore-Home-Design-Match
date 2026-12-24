// Store screenshots: the real screens, framed and captioned. flutter test tool/shots.dart
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomlore/art.dart';
import 'package:roomlore/game/board.dart';
import 'package:roomlore/rooms/rooms.dart';
import 'package:roomlore/ui/home.dart';
import 'package:roomlore/ui/play.dart';
import 'package:roomlore/ui/widgets.dart' show skies, notebook;
import '../test/ui_test.dart' show open, frames, save;
import 'art.dart' show words, back, room;
import 'art.dart' as art;
import 'screens.dart' show fonts;

const sets = [('play_phone', 1080.0, 1920.0, 390.0), ('play_tablet_7', 1200.0, 1920.0, 600.0), ('play_tablet_10', 1600.0, 2560.0, 800.0)];
const full = ['00000000', '11111111', '22222222', '00000000', '11111111', '00000000', '11111111', '00000000'];

void main() {
  for (final (dir, w, h, logical) in sets) {
    testWidgets(dir, (t) async {
      await fonts(t);
      final top = h * .155, side = w * .055, frame = Rect.fromLTRB(side, top, w - side, h - side * .7), ratio = frame.width / logical, size = Size(logical, frame.height / ratio);
      var n = 0;

      Future<void> compose(String caption, int sky, void Function(Canvas) draw) => art.save('store/screenshots/$dir/${++n}.png', w, h, (c) {
        back(c, w, h, skies[sky].$1, skies[sky].$2);
        words(c, caption, h * .041, ink, Offset(w * .06, h * .035), w * .88, align: TextAlign.center);
        draw(c);
      });

      Future<void> shot(String caption, int sky) async {
        late ui.Image img;
        await t.runAsync(() async => img = await (t.binding.renderViews.first.debugLayer! as OffsetLayer).toImage(Offset.zero & size, pixelRatio: ratio));
        await t.runAsync(() => compose(caption, sky, (c) {
          final r = RRect.fromRectAndRadius(frame, Radius.circular(w * .06));
          c.drawRRect(r.shift(Offset(0, h * .006)), Paint()..color = const Color(0x401F3A3D)..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .018));
          c.drawRRect(r.inflate(w * .013), fill(ink));
          c.save();
          c.clipRRect(r);
          c.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), frame, Paint()..filterQuality = FilterQuality.high);
          c.restore();
        }));
        await t.pumpWidget(const SizedBox());
      }

      String styles(int rooms, String now) => (full.take(rooms).join() + now).padRight(64, '3');
      Future<void> at(int rooms, String now, {int coins = 860, Widget home = const Home()}) => open(t, home: home, saved: save(coins: coins, level: rooms * 10 + 4, told: rooms * 2 + 1, styles: styles(rooms, now)), size: size);

      /// A finished room, after its story has been told.
      Future<void> finished(int room) async {
        await open(t, saved: save(coins: 1240, level: room * 10 + 12, told: 16, styles: styles(8, '')), size: size);
        t.state<HomeState>(find.byType(Home)).room = room;
        t.element(find.byType(Home)).markNeedsBuild();
        await frames(t, 25);
      }

      await finished(0);
      await shot('Bring an old house\nback to life', 1);

      await at(2, '0', home: const Play(24, seed: 8));
      await t.tap(find.text('Play'));
      await frames(t, 20);
      await shot('Relaxing match-3 puzzles,\nno timers', 0);

      await at(2, '11111333');
      await t.tap(find.text('Decorate'));
      await frames(t, 12);
      await t.tap(find.text('Bed'));
      await frames(t, 30);
      await t.tap(find.text('Tufted Coral'));
      await frames(t, 30);
      await shot('Choose every piece\nyourself', 5);

      await t.runAsync(() => compose('From dusty to darling\nin eight little jobs', 3, (c) {
        final s = w * .74;
        room(c, 1, List.filled(8, undone), Offset(w * .46, h * .318), s);
        room(c, 1, List.filled(8, 1), Offset(w * .54, h * .74), s);
        for (final (label, x, y, k) in [('Before', .24, .195, const Color(0xFF6B6058)), ('After', .76, .6, leaf)]) {
          final r = Rect.fromCenter(center: Offset(w * x, h * y), width: w * .26, height: h * .042);
          c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(r.height / 2)), fill(k));
          words(c, label, h * .024, Colors.white, Offset(r.left, r.top + r.height * .2), r.width, align: TextAlign.center);
        }
      }));

      await at(3, '0', home: const Play(6, seed: 5));
      await t.tap(find.text('Play'));
      await frames(t, 20);
      final p = t.state<PlayState>(find.byType(Play)), box = t.getRect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BoardPaint)), z = box.width / cols;
      for (final (i, q) in const [(35, Power.bomb), (36, Power.row), (17, Power.rainbow), (53, Power.col), (46, Power.bomb)]) {
        p.board.tiles[i]!..kind = -1..power = q;
      }
      p.view.sync();
      await t.dragFrom(box.topLeft + Offset(3.5 * z, 4.5 * z), Offset(z, 0));
      await frames(t, 13);
      await shot('Set off giant\npaint blasts', 6);

      await at(6, '30003333', home: const House());
      await shot('Eight rooms\nto restore', 7);

      await finished(4);
      notebook(t.element(find.byType(Home)), 0).ignore();
      await frames(t, 25);
      await shot('Uncover a secret\nin every room', 4);

      await finished(6);
      await shot('Cosy, calm and\nfully offline', 2);
    });
  }
}
