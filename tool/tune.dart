// Plays every level many times and writes the move limits: dart run tool/tune.dart
import 'dart:io';
import 'package:roomlore/game/levels.dart';

int? solve(int level, int seed) {
  final b = openLevel(level, seed: seed);
  for (var n = 1; n <= 150; n++) {
    final m = botMove(b);
    b.play(m.$1, m.$2);
    if (b.won) return n;
    if (!b.hasMove()) b.shuffle();
  }
  return null;
}

void main() {
  final out = <int>[];
  for (var l = 0; l < levelCount; l++) {
    final n = [for (var s = 0; s < 24; s++) solve(l, s) ?? 999]..sort();
    // Early levels are generous; later ones need a plan. The last level of each room is the test.
    final step = l % levelsPerRoom, share = l < 10 ? .95 : step == 9 ? .7 : .85;
    final m = n[(share * 23).round()] + (l < 10 ? 4 : 2);
    out.add(m);
    final b = openLevel(l, seed: 1);
    stdout.writeln('${l + 1}: ${n.first}/${n[12]}/${n.last} -> $m  ${[for (final g in b.goals) '${g.type.name}${g.kind < 0 ? '' : g.kind}:${g.left}'].join(' ')}');
  }
  File('lib/game/moves.dart').writeAsStringSync('// Written by tool/tune.dart from the results of a playing bot.\nconst moveTable = <int>[\n${[for (var i = 0; i < out.length; i += 10) '  ${out.sublist(i, i + 10).join(', ')},'].join('\n')}\n];\n');
}
