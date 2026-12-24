// Pictures of every screen: flutter test tool/screens.dart  ->  build/shots/ui_*.png
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomlore/ui/home.dart';
import 'package:roomlore/ui/play.dart';
import 'package:roomlore/ui/settings.dart';
import '../test/ui_test.dart' show open, frames, save;

Future<void> fonts(WidgetTester t) => t.runAsync(() async {
  for (final (f, a) in const [('Fredoka', 'Fredoka-SemiBold'), ('Jakarta', 'PlusJakartaSans-500')]) {
    await (FontLoader(f)..addFont(rootBundle.load('assets/fonts/$a.ttf'))).load();
  }
  await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  Directory('build/shots').createSync(recursive: true);
});

Future<void> snap(WidgetTester t, String path, Size size, [double ratio = 1]) => t.runAsync(() async {
  final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
  final img = await layer.toImage(Offset.zero & size, pixelRatio: ratio);
  File(path)..parent.createSync(recursive: true)..writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
});

void main() => testWidgets('screens', (t) async {
  await fonts(t);
  const size = Size(390, 844);
  Future<void> shot(String n) => snap(t, 'build/shots/ui_$n.png', size);
  await open(t, saved: save(told: 0));
  await shot('talk');
  await t.pumpWidget(const SizedBox());
  await open(t, saved: save(coins: 640, level: 12, told: 3, styles: '0120120133${'01'}3333${'3' * 48}'));
  await shot('home');
  await t.tap(find.text('Decorate'));
  await frames(t, 12);
  await shot('jobs');
  await t.tap(find.text('Counter'));
  await frames(t, 25);
  await shot('styles');
  await t.pumpWidget(const SizedBox());
  await open(t, home: const House(), saved: save(told: 6, styles: '0120120111111111000${'3' * 45}'));
  await shot('house');
  await t.pumpWidget(const SizedBox());
  await open(t, home: const Play(41, seed: 3), saved: save(coins: 240));
  await shot('start');
  await t.tap(find.text('Play'));
  await frames(t, 20);
  await shot('play');
  await t.pumpWidget(const SizedBox());
  await open(t, home: const Settings(), saved: save());
  await shot('settings');
  await t.pumpWidget(const SizedBox());
});
