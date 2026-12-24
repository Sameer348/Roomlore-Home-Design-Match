import 'board.dart';
import 'moves.dart';

const roomCount = 8, levelsPerRoom = 10, levelCount = roomCount * levelsPerRoom;

/// Board outlines: '#' is empty space.
const _shapes = [
  ['........', '........', '........', '........', '........', '........', '........', '........', '........'],
  ['#......#', '........', '........', '........', '........', '........', '........', '........', '#......#'],
  ['##....##', '#......#', '........', '........', '........', '........', '........', '#......#', '##....##'],
  ['........', '........', '........', '#......#', '#......#', '#......#', '........', '........', '........'],
  ['........', '........', '........', '...##...', '...##...', '...##...', '........', '........', '........'],
  ['...##...', '........', '........', '........', '........', '........', '........', '........', '...##...'],
  ['##....##', '##....##', '........', '........', '........', '........', '........', '........', '........'],
  ['........', '........', '.#....#.', '........', '........', '........', '.#....#.', '........', '........'],
  ['........', '........', '........', '........', '........', '........', '#......#', '##....##', '###..###'],
  ['...##...', '...##...', '........', '........', '........', '........', '........', '........', '........'],
];

/// Where the clutter sits: rows counted from the top, mirrored left to right.
const _spots = [
  ['........', '........', '........', '........', '........', '........', '........', '........', 'xxxxxxxx'],
  ['........', '........', '........', '...xx...', '..xxxx..', '...xx...', '........', '........', '........'],
  ['........', '........', '........', '........', '........', '........', 'xx....xx', 'xx....xx', 'xx....xx'],
  ['........', '........', '........', '.x....x.', '..x..x..', '...xx...', '..x..x..', '.x....x.', '........'],
  ['........', '........', '........', '........', '........', 'xxxxxxxx', '........', '........', '........'],
  ['........', '........', 'x......x', 'x......x', 'x......x', 'x......x', 'x......x', 'x......x', '........'],
  ['........', '........', '........', '........', '........', '........', '........', '.xxxxxx.', '.xxxxxx.'],
  ['........', '........', '........', '.xx..xx.', '.xx..xx.', '........', '.xx..xx.', '.xx..xx.', '........'],
  ['........', '........', '........', '........', 'x.x..x.x', '.x.xx.x.', 'x.x..x.x', '.x.xx.x.', 'x.x..x.x'],
  ['........', '........', '........', '........', '..xxxx..', '..x..x..', '..x..x..', '..xxxx..', '........'],
];

Set<int> _at(int n) => {for (var i = 0; i < cells; i++) if (_spots[n % 10][i ~/ cols][i % cols] == 'x') i};

/// Levels are numbered from 0. Each room brings in one new idea, then mixes it with the earlier ones.
Board openLevel(int n, {int? seed}) {
  final room = n ~/ levelsPerRoom, step = n % levelsPerRoom;
  final shape = _shapes[n < 3 ? 0 : (n * 7 + room) % 10];
  final hole = [for (var i = 0; i < cells; i++) shape[i ~/ cols][i % cols] == '#'];
  Set<int> spot(int k) => _at(k)..removeWhere((i) => hole[i]);
  final kinds = n < 2 ? 4 : (room > 2 && step == 9 ? 6 : 5);

  // Room 1 dust, room 2 boxes, room 3 tape, room 4 thick dust, room 5 taped-up boxes; then mixtures.
  final wantDust = n > 3 && (room == 0 || (n + room) % 2 == 0), wantBox = room > 0 && (room == 1 || n % 3 != 0), wantTape = room > 1 && (room == 2 ? step > 0 : n % 4 == 1);
  final box = List.filled(cells, 0), dust = List.filled(cells, 0);
  if (wantBox) {
    for (final i in spot(n + room)) {
      box[i] = room > 3 && (i % cols == 0 || i % cols == 7 || i % 3 == 0) ? 2 : 1;
    }
  }
  if (wantDust) {
    for (final i in spot(n * 3 + room + 1)) {
      if (box[i] == 0) dust[i] = room > 2 && i.isEven ? 2 : 1;
    }
  }
  final taped = wantTape ? (spot(n * 3 + 4)..removeWhere((i) => box[i] > 0 || i < cols * 3)) : <int>{};
  // Open space above the clutter stays playable.
  final boxes = box.where((b) => b > 0).length, grime = dust.fold(0, (a, b) => a + b);
  final colours = boxes > 0 && grime > 0 ? 1 : (boxes + grime > 0 ? (n % 2 + 1) : (n == 0 ? 1 : 2));
  final goals = [
    if (boxes > 0) Goal(GoalType.box, boxes),
    if (grime > 0) Goal(GoalType.dust, grime),
    for (var k = 0; k < colours; k++) Goal(GoalType.tile, (n < 4 ? 18 + n * 4 : 30 + step + room), (n + k * 2) % kinds),
  ];
  return Board(kinds: kinds, goals: goals, hole: hole, box: box, dust: dust, taped: taped, seed: seed);
}

/// After the last level play goes on with the later ones again.
int levelFor(int n) => n < levelCount ? n : levelCount ~/ 2 + (n - levelCount) % (levelCount ~/ 2);
int movesFor(int n) => moveTable[n];

/// A careful but not brilliant player: takes the move that helps the goals most.
(int, int) botMove(Board b) {
  (int, int)? best;
  var top = -1.0;
  final before = b.goals.fold(0, (a, g) => a + g.left);
  for (final m in b.moves()) {
    final c = b.copy(1), beats = c.play(m.$1, m.$2);
    // Only the first beat is foreseeable; chains are luck.
    final seen = beats.isEmpty ? before : beats.first.goals.fold(0, (a, g) => a + g);
    final s = (before - seen) * 3.0 + (beats.isEmpty ? 0 : beats.first.gone.length * .3 + beats.first.born.length * 4) + (m.$1 ~/ cols) * .05;
    if (s > top) (top, best) = (s, m);
  }
  return best!;
}
