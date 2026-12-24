// Contact sheet of every room: flutter test tool/rooms.dart  ->  build/shots/rooms*.png
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomlore/rooms/rooms.dart';

void main() => testWidgets('rooms', (t) async => t.runAsync(() async {
  Directory('build/shots').createSync(recursive: true);
  const w = 560.0, h = 590.0;
  for (var part = 0; part < 4; part++) {
    final rec = ui.PictureRecorder(), c = Canvas(rec);
    c.drawColor(const Color(0xFFCFE6E2), BlendMode.src);
    for (var r = 0; r < 2; r++) {
      for (var s = 0; s < 4; s++) {
        c.save();
        c.translate(w * s + w / 2, h * r + h * .43);
        c.scale(31);
        paintRoom(c, rooms[part * 2 + r], List.filled(8, (s + 3) % 4));
        c.restore();
      }
    }
    final img = await rec.endRecording().toImage((w * 4).round(), (h * 2).round());
    File('build/shots/rooms$part.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
  }
}));
