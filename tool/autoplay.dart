// The game playing itself on a real device, with frame times: flutter run --profile -t tool/autoplay.dart
// Each line also goes to tmp/autoplay.txt in the app's container, since release builds may not print.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:io';
import 'dart:ui';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide Page;
import 'package:roomlore/audio.dart';
import 'package:roomlore/game/board.dart';
import 'package:roomlore/game/levels.dart';
import 'package:roomlore/main.dart';
import 'package:roomlore/store.dart';
import 'package:roomlore/ui/play.dart';
import 'package:roomlore/ui/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _log = File('${Directory.systemTemp.path}/autoplay.txt');
void say(String line) {
  debugPrint(line);
  _log.writeAsStringSync('${DateTime.now().toIso8601String()} $line\n', mode: FileMode.append, flush: true);
}

Element? find(bool Function(Widget) test) {
  Element? hit;
  void walk(Element e) {
    if (test(e.widget)) hit = e; // the last match is the one on top
    e.visitChildren(walk);
  }
  WidgetsBinding.instance.rootElement!.visitChildren(walk);
  return hit;
}

Rect rect(Element e) {
  final b = e.findRenderObject()! as RenderBox;
  return b.localToGlobal(Offset.zero) & b.size;
}

var _pointer = 1;
Future<void> drag(Offset a, Offset b) async {
  final g = GestureBinding.instance, p = _pointer++;
  g.handlePointerEvent(PointerDownEvent(pointer: p, position: a));
  for (var n = 1; n <= 4 && a != b; n++) {
    await wait(12);
    g.handlePointerEvent(PointerMoveEvent(pointer: p, position: Offset.lerp(a, b, n / 4)!, delta: (b - a) / 4));
  }
  await wait(30);
  g.handlePointerEvent(PointerUpEvent(pointer: p, position: b));
}

Future<void> wait(int ms) => Future.delayed(Duration(milliseconds: ms));
Future<bool> tap(Pattern label) async {
  for (var n = 0; n < 20; n++) {
    final e = find((w) => w is Press && w.onTap != null && label.allMatches(w.label).isNotEmpty);
    if (e != null) {
      final o = rect(e).center;
      await drag(o, o);
      await wait(700);
      return true;
    }
    await wait(150);
  }
  say('AUTOPLAY missing: $label');
  return false;
}

final _times = <FrameTiming>[];
void report(String what) {
  if (_times.isEmpty) return;
  double at(List<int> v, double q) => (v..sort())[(q * (v.length - 1)).round()] / 1000;
  final ui = [for (final f in _times) f.buildDuration.inMicroseconds], gpu = [for (final f in _times) f.rasterDuration.inMicroseconds];
  say('AUTOPLAY $what: ${_times.length} frames, build p50 ${at(ui, .5)} p99 ${at(ui, .99)} ms, raster p50 ${at(gpu, .5)} p99 ${at(gpu, .99)} ms');
  _times.clear();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _log.writeAsStringSync('');
  SharedPreferences.setMockInitialValues({}); // the player's own save is left alone
  final store = Store(await SharedPreferences.getInstance()), sound = Sound(store);
  FlutterError.onError = (d) => say('AUTOPLAY ERROR ${d.exceptionAsString()}');
  PlatformDispatcher.instance.onError = (e, s) {
    say('AUTOPLAY ERROR $e\n$s');
    return true;
  };
  sound.init().ignore();
  WidgetsBinding.instance.addTimingsCallback(_times.addAll);
  runApp(Roomlore(store: store, sound: sound));
  await wait(2500);
  report('opening');
  for (var n = 0; n < 4; n++) {
    await tap('Next');
  }
  const count = int.fromEnvironment('LEVELS', defaultValue: 11);
  for (var l = 0; l < count; l++) {
    if (!await tap(RegExp(r'^Level \d'))) break;
    await tap(RegExp(r'^Play$'));
    final board = find((w) => w is CustomPaint && w.painter is BoardPaint)!, s = (find((w) => w is Play)! as StatefulElement).state as PlayState;
    var tries = 1;
    while (find((w) => w is Press && w.label == 'Back to the room' ) == null || find((w) => w is Press && w.label == 'Try again') != null) {
      if (find((w) => w is Press && w.label == 'Try again') != null) {
        tries++;
        await tap('Try again');
      }
      if (s.busy) {
        await wait(60);
        continue;
      }
      final (a, b) = botMove(s.board);
      final r = rect(board.mounted ? board : find((w) => w is CustomPaint && w.painter is BoardPaint)!), z = r.width / cols;
      Offset at(int i) => r.topLeft + Offset((i % cols + .5) * z, (i ~/ cols + .5) * z);
      await drag(at(a), at(b));
      await wait(40);
    }
    say('AUTOPLAY level ${l + 1} won, tries $tries, moves left ${s.moves}');
    report('level ${l + 1}');
    await wait(900);
    await tap('Back to the room');
    if (store.coins < costs0(store)) continue;
    await tap('Decorate');
    while (!store.finished(0) && store.coins >= costs0(store)) {
      await tap(RegExp(r', costs \d'));
      await tap(RegExp('Coral Panels|Walnut Zigzag|Classic Oak|Round Ripple|Red Brick|Brass Arc|Rolled Rose|Walnut Drum'));
      await tap('Place it');
    }
    report('decorating');
    if (store.finished(0)) {
      say('AUTOPLAY room finished, coins ${store.coins}');
      await wait(1200);
      await tap('Lovely');
      await tap('Next');
      await tap('Next');
      await tap('Keep this page');
      break;
    }
    await tap('Close');
  }
  await wait(1500);
  say('AUTOPLAY done: level ${store.level}, coins ${store.coins}, told ${store.told}');
}

int costs0(Store s) => const [100, 100, 120, 120, 130, 130, 150, 150][s.styles(0).indexWhere((x) => x == 3).clamp(0, 7)];
