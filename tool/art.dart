// Draws the icon, banners and website pictures from the game's own art: flutter test tool/art.dart
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomlore/art.dart';
import 'package:roomlore/game/board.dart';
import 'package:roomlore/rooms/iso.dart';
import 'package:roomlore/rooms/items.dart';
import 'package:roomlore/rooms/rooms.dart';
import 'package:roomlore/ui/widgets.dart' show skies;

Future<void> save(String path, double w, double h, void Function(Canvas) draw) async {
  final r = ui.PictureRecorder();
  draw(Canvas(r));
  final img = await r.endRecording().toImage(w.round(), h.round());
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
}

void back(Canvas c, double w, double h, Color a, Color b) => c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [a, b]).createShader(Rect.fromLTWH(0, 0, w, h)));

/// An armchair and a lit lamp in a bright corner.
void iconHero(Canvas c, double s, double k) {
  c.save();
  c.translate(s / 2, s / 2);
  c.scale(s * k / 8.3);
  c.translate(-.5, .4);
  final i = Iso(c);
  rug(i, -.7, -.5, 4.6, 4.4, const Color(0xFFE8705A), const Color(0xFFFFD36B), 1);
  floorLamp(i, .2, .2, const Color(0xFFFFC145), 0);
  armchair(i, .7, .5, const Color(0xFF2F8F8A), const Color(0xFFFFC145), 1);
  plant(i, 3.35, .15, 0, .95, const Color(0xFFFBF6EC), 0);
  c.restore();
}

void iconBack(Canvas c, double s) {
  back(c, s, s, const Color(0xFFFFE3B8), const Color(0xFFFFB98F));
  c.drawCircle(Offset(s * .5, s * .46), s * .4, Paint()..color = const Color(0x55FFF7E4));
}

void words(Canvas c, String t, double size, Color k, Offset at, double width, {TextAlign align = TextAlign.left, String font = 'Fredoka'}) =>
  (TextPainter(text: TextSpan(text: t, style: TextStyle(fontFamily: font, fontWeight: FontWeight.w600, fontSize: size, height: 1.1, color: k)), textDirection: TextDirection.ltr, textAlign: align)..layout(minWidth: width, maxWidth: width)).paint(c, at);

void room(Canvas c, int r, List<int> styles, Offset at, double width) {
  c.save();
  c.translate(at.dx, at.dy);
  c.scale(width / 18.2);
  paintRoom(c, rooms[r], styles);
  c.restore();
}

void main() => testWidgets('art', (t) async => t.runAsync(() async {
  await (FontLoader('Fredoka')..addFont(rootBundle.load('assets/fonts/Fredoka-SemiBold.ttf'))).load();
  const res = 'android/app/src/main/res', ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
  void full(Canvas c, double s) {
    iconBack(c, s);
    iconHero(c, s, .92);
  }

  await save('store/icon_1024.png', 1024, 1024, (c) => full(c, 1024));
  await save('store/play_icon_512.png', 512, 512, (c) => full(c, 512));
  for (final f in Directory(ios).listSync().whereType<File>().where((f) => f.path.endsWith('.png'))) {
    final s = f.readAsBytesSync().buffer.asByteData().getUint32(16).toDouble();
    await save(f.path, s, s, (c) => full(c, s));
  }
  for (final (d, k) in const [('mdpi', 1.0), ('hdpi', 1.5), ('xhdpi', 2.0), ('xxhdpi', 3.0), ('xxxhdpi', 4.0)]) {
    await save('$res/mipmap-$d/ic_launcher.png', 48 * k, 48 * k, (c) => full(c, 48 * k));
    await save('$res/mipmap-$d/ic_launcher_background.png', 108 * k, 108 * k, (c) => iconBack(c, 108 * k));
    await save('$res/mipmap-$d/ic_launcher_foreground.png', 108 * k, 108 * k, (c) => iconHero(c, 108 * k, .6));
  }
  File('$res/mipmap-anydpi-v26/ic_launcher.xml')
    ..parent.createSync(recursive: true)
    ..writeAsStringSync('<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n    <background android:drawable="@mipmap/ic_launcher_background"/>\n    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n</adaptive-icon>\n');

  await save('store/feature_graphic_1024x500.png', 1024, 500, (c) {
    back(c, 1024, 500, const Color(0xFFBFE3DC), const Color(0xFFFBE8C8));
    room(c, 0, const [0, 0, 0, 0, 0, 0, 0, 0], const Offset(772, 214), 450);
    words(c, 'Roomlore', 104, ink, const Offset(52, 118), 480);
    words(c, 'Home Design Match', 40, const Color(0xFF1C6349), const Offset(58, 240), 460);
    for (var n = 0; n < 5; n++) {
      drawTile(c, Offset(96 + n * 84.0, 350), 36, const [0, 1, 2, 3, 4][n], Power.none, turn: sin(n * 2.0) * .15);
    }
  });

  // Website pictures.
  await save('docs/img/icon.png', 256, 256, (c) => full(c, 256));
  await save('docs/img/share.png', 1200, 630, (c) {
    back(c, 1200, 630, const Color(0xFFBFE3DC), const Color(0xFFFBE8C8));
    room(c, 0, List.filled(8, 0), const Offset(890, 268), 580);
    words(c, 'Roomlore', 124, ink, const Offset(64, 200), 560);
    words(c, 'Home Design Match', 48, const Color(0xFF1C6349), const Offset(70, 350), 540);
  });
  for (var r = 0; r < rooms.length; r++) {
    for (final (name, s) in [('before', undone), if (r == 0) ...const [('a', 0), ('b', 1), ('c', 2)] else ('a', r % 3)]) {
      if (name == 'before' && r != 0) continue;
      await save('docs/img/room${r + 1}$name.png', 900, 920, (c) => room(c, r, List.filled(8, s), const Offset(450, 382), 890));
    }
  }
  for (var k = 0; k < 6; k++) {
    await save('docs/img/tile$k.png', 128, 128, (c) => drawTile(c, const Offset(64, 64), 58, k, Power.none));
  }
  assert(skies.length == rooms.length);
}));
