import 'package:flutter_test/flutter_test.dart';
import 'package:roomlore/game/board.dart';
import 'package:roomlore/game/levels.dart';

/// Builds a board from kinds: digits are tiles, 'x' a box, '#' a hole, letters a-e taped tiles.
Board make(List<String> top, {List<Goal>? goals, Map<int, Power> powers = const {}, int fillFrom = 0}) {
  final s = [for (var r = 0; r < rows; r++) r < rows - top.length ? '01230123'.split('').map((e) => (int.parse(e) + (r.isOdd ? 2 : 0)) % 4).join() : top[r - rows + top.length]].join();
  final b = Board(kinds: 5, goals: goals ?? [Goal(GoalType.tile, 99, 0)], seed: 3, taped: const {}, dust: List.filled(cells, 0),
    hole: [for (final c in s.split('')) c == '#'], box: [for (final c in s.split('')) c == 'x' ? 1 : 0]);
  for (var i = 0; i < cells; i++) {
    final c = s.codeUnitAt(i);
    if (c >= 48 && c < 54) b.tiles[i]!..kind = c - 48..power = Power.none;
    if (c >= 97 && c < 102) b.tiles[i]!..kind = c - 97..taped = true;
  }
  powers.forEach((i, p) => b.tiles[i]!..kind = -1..power = p);
  return b;
}

int at(int r, int c) => r * cols + c;

void sound(Board b) {
  final ids = <int>{};
  for (var i = 0; i < cells; i++) {
    final t = b.tiles[i];
    if (b.hole[i] || b.box[i] > 0) expect(t, isNull);
    if (t != null) expect(ids.add(t.id), isTrue, reason: 'a tile is in two places');
    expect(b.box[i], greaterThanOrEqualTo(0));
    expect(b.dust[i], greaterThanOrEqualTo(0));
  }
}

void main() {
  test('three in a row clear and refill', () {
    final b = make(['00102123', '23021230'], goals: [Goal(GoalType.tile, 9, 0)]);
    // Row 7: 0 0 1 0; row 8 col 2 is 0: swapping 7,2 with 8,2 gives four in a row.
    expect(b.canSwap(at(7, 2), at(8, 2)), isTrue);
    final beats = b.play(at(8, 2), at(7, 2));
    expect(beats.first.gone.length, 4);
    expect(beats.first.born.single.$1.power, Power.row);
    expect(beats.first.born.single.$2, at(7, 2));
    expect(beats.first.goals.single, 5);
    expect(b.tiles.whereType<Tile>().length, cells);
    sound(b);
  });

  test('swaps without a match, across the edge or of taped tiles are refused', () {
    final b = make(['01230123', '2a010123']);
    expect(b.canSwap(at(7, 0), at(7, 1)), isFalse);
    expect(b.canSwap(at(7, 7), at(8, 0)), isFalse);
    expect(b.canSwap(at(8, 1), at(8, 2)), isFalse);
  });

  test('five in a line makes a rainbow, a cross makes a bomb', () {
    var b = make(['00100231', '23012321']);
    b.tiles[at(8, 2)]!.kind = 0;
    b.tiles[at(7, 4)]!.kind = 0;
    expect(b.play(at(8, 2), at(7, 2)).first.born.single.$1.power, Power.rainbow);
    b = make(['31013', '01102', '10231', '20113'].map((e) => '${e}231').toList());
    // Column 1 rows 7..8 and row 6 cols 0,2 are zero-kind around cell (6,1).
    for (final (i, k) in [(at(6, 0), 0), (at(6, 1), 3), (at(6, 2), 0), (at(7, 1), 0), (at(8, 1), 0), (at(5, 1), 0), (at(6, 3), 1), (at(4, 1), 2)]) {
      b.tiles[i]!.kind = k;
    }
    expect(b.play(at(5, 1), at(6, 1)).first.born.any((x) => x.$1.power == Power.bomb), isTrue);
  });

  test('matches open the boxes beside them', () {
    final b = make(['00100123', 'xx0x1230'], goals: [Goal(GoalType.box, 3)]);
    final beats = b.play(at(8, 2), at(7, 2));
    expect(beats.first.boxes.length, 3);
    expect(b.won, isTrue);
    sound(b);
  });

  test('power tiles: line, bomb, rainbow and pairs', () {
    var b = make(['01230123'], powers: {at(4, 4): Power.row});
    expect(b.play(at(4, 4), at(4, 4)).first.gone.length, cols);
    b = make(['01230123'], powers: {at(4, 4): Power.bomb});
    expect(b.play(at(4, 4), at(4, 4)).first.gone.length, 25);
    b = make(['01230123'], powers: {at(4, 4): Power.rainbow});
    final k = b.tiles[at(4, 5)]!.kind, n = b.tiles.where((t) => t!.kind == k).length;
    expect(b.play(at(4, 4), at(4, 5)).first.gone.length, n + 1);
    b = make(['01230123'], powers: {at(4, 4): Power.row, at(4, 5): Power.col});
    expect(b.play(at(4, 4), at(4, 5)).first.gone.length, rows + cols - 1);
    b = make(['01230123'], powers: {at(4, 4): Power.rainbow, at(4, 5): Power.rainbow});
    expect(b.play(at(4, 4), at(4, 5)).first.gone.length, cells);
    b = make(['01230123'], powers: {at(4, 4): Power.rainbow, at(4, 5): Power.bomb});
    expect(b.play(at(4, 4), at(4, 5)).first.gone.length, greaterThan(40));
    sound(b);
  });

  test('hammer clears one cell', () {
    final b = make(['x1230123'], goals: [Goal(GoalType.box, 1)]);
    b.hammer(at(8, 0));
    expect(b.won, isTrue);
  });

  test('every level opens clean and stays consistent through long play', () {
    for (var l = 0; l < levelCount; l++) {
      final b = openLevel(l, seed: l);
      expect(b.goals, isNotEmpty);
      expect(b.goals.every((g) => g.left > 0), isTrue);
      expect(b.hasMove(), isTrue);
      sound(b);
      for (var n = 0; n < 25; n++) {
        final (x, y) = botMove(b);
        final beats = b.play(x, y);
        expect(beats, isNotEmpty);
        sound(b);
        // Each fall path ends where the tile now is, in time order.
        for (final e in beats.last.falls.entries) {
          final (_, r, c) = e.value.last;
          expect(b.tiles[at(r, c)], same(e.key));
        }
        if (!b.hasMove()) b.shuffle();
        expect(b.hasMove(), isTrue);
      }
    }
  });

  test('every level can be won within its moves', () {
    expect([for (var l = 0; l < levelCount; l++) movesFor(l)].length, levelCount);
    for (var l = 0; l < levelCount; l++) {
      var wins = 0;
      for (var seed = 100; seed < 112; seed++) {
        final b = openLevel(l, seed: seed);
        for (var n = 0; n < movesFor(l) && !b.won; n++) {
          final (x, y) = botMove(b);
          b.play(x, y);
          if (!b.hasMove()) b.shuffle();
        }
        if (b.won) wins++;
      }
      expect(wins, greaterThanOrEqualTo(4), reason: 'level ${l + 1} is too hard');
    }
  });

  test('play goes on after the last level', () {
    for (var n = levelCount; n < levelCount * 3; n++) {
      expect(levelFor(n), inInclusiveRange(levelCount ~/ 2, levelCount - 1));
    }
  });
}
