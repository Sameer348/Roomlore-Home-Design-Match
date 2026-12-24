import 'dart:math';

const cols = 8, rows = 9, cells = cols * rows;

enum Power { none, row, col, bomb, rainbow }

enum GoalType { tile, dust, box }

class Goal {
  Goal(this.type, this.left, [this.kind = -1]);
  final GoalType type;
  final int kind;
  int left;
}

class Tile {
  Tile(this.id, this.kind, [this.power = Power.none]);
  final int id;
  int kind;
  Power power;

  /// Stuck under packing tape: cannot move, clears when matched.
  bool taped = false;
}

/// One blast to draw: beams, a bang, or sparks from a rainbow swatch to its targets.
class Fx {
  const Fx(this.power, this.cell, this.delay, {this.size = 1, this.targets = const []});
  final Power power;
  final int cell, delay, size;
  final List<int> targets;
}

/// Everything that happens in one beat: things clear, power tiles appear, then tiles fall.
/// Delays are in ticks. A fall path holds (tick, row, col) stops.
class Beat {
  final gone = <(Tile, int, int)>[]; // tile, cell, delay
  final boxes = <(int, int, int)>[]; // cell, hits left, delay
  final dust = <(int, int, int)>[];
  final fx = <Fx>[];
  final born = <(Tile, int, List<int>)>[]; // tile, cell, cells that merge into it
  final falls = <Tile, List<(int, int, int)>>{};
  int ticks = 0;
  late List<int> goals;
  int get lastDelay => [0, for (final g in gone) g.$3, for (final b in boxes) b.$3].reduce(max);
}

/// The rules of the puzzle. No drawing and no clocks, so tests and the level tuner can play it.
class Board {
  Board({required this.kinds, required this.goals, required this.hole, required this.box, required this.dust, required Set<int> taped, int? seed}) : _rng = Random(seed) {
    for (var i = 0; i < cells; i++) {
      if (hole[i] || box[i] > 0) continue;
      do {
        tiles[i] = _spawn();
      } while (_makesRun(i));
      tiles[i]!.taped = taped.contains(i);
    }
    if (!hasMove()) shuffle();
  }

  Board._copy(Board b, int seed) : kinds = b.kinds, goals = [for (final g in b.goals) Goal(g.type, g.left, g.kind)], hole = b.hole, box = [...b.box], dust = [...b.dust], _rng = Random(seed), _id = b._id {
    for (var i = 0; i < cells; i++) {
      final t = b.tiles[i];
      if (t != null) tiles[i] = Tile(t.id, t.kind, t.power)..taped = t.taped;
    }
  }
  Board copy(int seed) => Board._copy(this, seed);

  final int kinds;
  final List<Goal> goals;
  final List<bool> hole;
  final List<int> box, dust;
  final tiles = List<Tile?>.filled(cells, null);
  final Random _rng;
  int _id = 0;

  bool get won => goals.every((g) => g.left == 0);
  Tile _spawn() => Tile(_id++, _rng.nextInt(kinds));
  bool free(int i) => tiles[i] != null && !tiles[i]!.taped;
  static bool adjacent(int a, int b) => (a ~/ cols == b ~/ cols && (a - b).abs() == 1) || (a - b).abs() == cols;
  int _kind(int r, int c) => r < 0 || c < 0 || r >= rows || c >= cols ? -1 : tiles[r * cols + c]?.kind ?? -1;

  bool _makesRun(int i) {
    final r = i ~/ cols, c = i % cols, k = _kind(r, c);
    if (k < 0) return false;
    int reach(int dr, int dc) {
      var n = 0;
      while (_kind(r + dr * (n + 1), c + dc * (n + 1)) == k) {
        n++;
      }
      return n;
    }
    return reach(0, 1) + reach(0, -1) >= 2 || reach(1, 0) + reach(-1, 0) >= 2;
  }

  void _flip(int a, int b) {
    final t = tiles[a];
    tiles[a] = tiles[b];
    tiles[b] = t;
  }

  bool canSwap(int a, int b) {
    if (!adjacent(a, b) || !free(a) || !free(b)) return false;
    if (tiles[a]!.power != Power.none || tiles[b]!.power != Power.none) return true;
    _flip(a, b);
    final ok = _makesRun(a) || _makesRun(b);
    _flip(a, b);
    return ok;
  }

  /// Every move open to the player: swaps, and taps on power tiles (as a pair of equal cells).
  List<(int, int)> moves() => [
    for (var i = 0; i < cells; i++) ...[
      if (free(i) && tiles[i]!.power != Power.none) (i, i),
      if (i % cols < cols - 1 && canSwap(i, i + 1)) (i, i + 1),
      if (i + cols < cells && canSwap(i, i + cols)) (i, i + cols),
    ]
  ];
  bool hasMove() => moves().isNotEmpty;

  List<Beat> play(int a, int b) {
    if (a == b) return _resolve([(a, 0)]);
    assert(canSwap(a, b));
    _flip(a, b);
    final at = tiles[b]!, bt = tiles[a]!; // at is the dragged tile, now on b
    if (at.power == Power.none && bt.power == Power.none) return _resolve([], swapped: [b, a]);
    if (at.power != Power.none && bt.power != Power.none) return _combo(a, b);
    final p = at.power != Power.none ? b : a, other = p == b ? bt : at;
    if (tiles[p]!.power == Power.rainbow) return _resolve([(p, 0)], swapped: [b, a], rainbowKind: other.kind);
    return _resolve([(p, 0)], swapped: [b, a]);
  }

  List<Beat> hammer(int i) => _resolve([], struck: i);

  List<Beat> _combo(int from, int at) {
    final x = tiles[at]!, y = tiles[from]!, ps = {x.power, y.power}, r = at ~/ cols, c = at % cols;
    final beat = Beat(), hits = <(int, int)>[];
    beat.gone..add((x, at, 0))..add((y, from, 0));
    tiles[at] = tiles[from] = null;
    void line(bool row, int k) {
      if (k < 0 || k >= (row ? rows : cols)) return;
      final o = row ? k * cols + c : r * cols + k;
      beat.fx.add(Fx(row ? Power.row : Power.col, o, 0));
      for (var j = 0; j < (row ? cols : rows); j++) {
        hits.add(row ? (k * cols + j, (j - c).abs()) : (j * cols + k, (j - r).abs()));
      }
    }
    if (ps.contains(Power.rainbow)) {
      if (ps.length == 1) {
        beat.fx.add(Fx(Power.rainbow, at, 0, size: 2, targets: [for (var i = 0; i < cells; i++) if (!hole[i]) i]));
        hits.addAll([for (var i = 0; i < cells; i++) (i, ((i ~/ cols - r).abs() + (i % cols - c).abs()))]);
      } else {
        // The commonest kind turns into the other power tile, then all of them go off.
        final p = x.power == Power.rainbow ? y.power : x.power, k = _commonest();
        final targets = [for (var i = 0; i < cells; i++) if (tiles[i]?.kind == k) i];
        beat.fx.add(Fx(Power.rainbow, at, 0, targets: targets));
        for (final (n, i) in targets.indexed) {
          tiles[i]!.power = p == Power.bomb ? p : (n.isEven ? Power.row : Power.col);
          _count(GoalType.tile, k);
          tiles[i]!.kind = -1;
          hits.add((i, 5 + n));
        }
      }
    } else if (ps.length == 1 && ps.first == Power.bomb) {
      beat.fx.add(Fx(Power.bomb, at, 0, size: 3));
      _square(at, 3, 0, hits);
    } else if (ps.contains(Power.bomb)) {
      for (final d in const [0, -1, 1]) {
        line(true, r + d);
        line(false, c + d);
      }
    } else {
      line(true, r);
      line(false, c);
    }
    return _resolve(hits, first: beat);
  }

  void _square(int at, int reach, int delay, List<(int, int)> out) {
    final r = at ~/ cols, c = at % cols;
    for (var y = max(0, r - reach); y <= min(rows - 1, r + reach); y++) {
      for (var x = max(0, c - reach); x <= min(cols - 1, c + reach); x++) {
        out.add((y * cols + x, delay + max((y - r).abs(), (x - c).abs())));
      }
    }
  }

  int _commonest() {
    final n = List.filled(kinds, 0);
    for (final t in tiles) {
      if (t != null && t.kind >= 0) n[t.kind]++;
    }
    return n.indexOf(n.reduce(max));
  }

  void _count(GoalType type, [int kind = -1]) {
    for (final g in goals) {
      if (g.type == type && g.kind == kind && g.left > 0) g.left--;
    }
  }

  /// Runs of three or more, joined where they cross.
  List<(Set<int> cells, int longest, bool rowRun, bool cross)> _groups() {
    final runs = <(List<int>, bool)>[];
    for (final row in const [true, false]) {
      for (var a = 0; a < (row ? rows : cols); a++) {
        var run = <int>[];
        for (var b = 0; b <= (row ? cols : rows); b++) {
          final i = row ? a * cols + b : b * cols + a, end = b == (row ? cols : rows);
          final k = end ? -1 : tiles[i]?.kind ?? -1;
          if (run.isNotEmpty && k == tiles[run.first]!.kind) {
            run.add(i);
            continue;
          }
          if (run.length > 2) runs.add((run, row));
          run = k < 0 ? [] : [i];
        }
      }
    }
    final out = <(Set<int>, int, bool, bool)>[];
    while (runs.isNotEmpty) {
      final (first, row) = runs.removeLast();
      final set = {...first};
      var longest = first.length, longRow = row, cross = false;
      for (var grew = true; grew;) {
        grew = false;
        for (final r in runs.toList()) {
          if (!r.$1.any(set.contains)) continue;
          runs.remove(r);
          set.addAll(r.$1);
          if (r.$1.length > longest) (longest, longRow) = (r.$1.length, r.$2);
          cross = grew = true;
        }
      }
      out.add((set, longest, longRow, cross));
    }
    return out;
  }

  List<Beat> _resolve(List<(int, int)> hits, {List<int> swapped = const [], int? rainbowKind, int? struck, Beat? first}) {
    final beats = <Beat>[];
    var fire = hits, beat = first ?? Beat();
    while (true) {
      final queue = [...fire], done = <int, int>{}, born = <(int, Power, Set<int>)>[], boxHit = <int, int>{};
      for (final (set, longest, row, cross) in _groups()) {
        final p = longest > 4 ? Power.rainbow : cross ? Power.bomb : longest == 4 ? (row ? Power.row : Power.col) : Power.none;
        if (p != Power.none) {
          final at = swapped.where(set.contains).firstOrNull ?? set.where((i) => !tiles[i]!.taped).firstOrNull ?? set.first;
          born.add((at, p, set));
        }
        for (final i in set) {
          queue.add((i, 0));
          for (final n in [if (i % cols > 0) i - 1, if (i % cols < cols - 1) i + 1, i - cols, i + cols]) {
            if (n >= 0 && n < cells && box[n] > 0) boxHit[n] = 0;
          }
        }
      }
      if (struck != null) queue.add((struck, 0));
      if (queue.isEmpty && beat.gone.isEmpty) break;
      // Earliest first, so chains spread outwards and each cell is hit once a beat.
      while (queue.isNotEmpty) {
        queue.sort((a, b) => b.$2.compareTo(a.$2));
        final (i, d) = queue.removeLast();
        if (hole[i] || done.containsKey(i)) continue;
        done[i] = d;
        if (box[i] > 0) {
          boxHit[i] = min(d, boxHit[i] ?? d);
          continue;
        }
        if (dust[i] > 0) {
          beat.dust.add((i, --dust[i], d));
          _count(GoalType.dust);
        }
        final t = tiles[i];
        if (t == null) continue;
        tiles[i] = null;
        beat.gone.add((t, i, d));
        if (t.kind >= 0) _count(GoalType.tile, t.kind);
        switch (t.power) {
          case Power.none:
            break;
          case Power.row:
            beat.fx.add(Fx(t.power, i, d));
            queue.addAll([for (var c = 0; c < cols; c++) (i - i % cols + c, d + (c - i % cols).abs())]);
          case Power.col:
            beat.fx.add(Fx(t.power, i, d));
            queue.addAll([for (var r = 0; r < rows; r++) (r * cols + i % cols, d + (r - i ~/ cols).abs())]);
          case Power.bomb:
            beat.fx.add(Fx(t.power, i, d, size: 2));
            _square(i, 2, d, queue);
          case Power.rainbow:
            final k = rainbowKind ?? _commonest(), at = [for (var j = 0; j < cells; j++) if (tiles[j]?.kind == k) j];
            rainbowKind = null;
            beat.fx.add(Fx(t.power, i, d, targets: at));
            queue.addAll([for (final (n, j) in at.indexed) (j, d + 3 + n ~/ 2)]);
        }
      }
      for (final MapEntry(key: i, value: d) in boxHit.entries) {
        beat.boxes.add((i, --box[i], d));
        if (box[i] == 0) _count(GoalType.box);
      }
      for (final (at, p, set) in born) {
        final t = Tile(_id++, -1, p);
        tiles[at] = t;
        beat.born.add((t, at, set.toList()));
      }
      _fall(beat);
      beat.goals = [for (final g in goals) g.left];
      beats.add(beat);
      beat = Beat();
      fire = [];
      swapped = const [];
      struck = null;
    }
    return beats;
  }

  /// Straight down first; under a box or a taped tile, sideways from above.
  void _fall(Beat beat) {
    for (var tick = 1; ; tick++) {
      final moved = <Tile>{};
      void move(int? from, int to, int fromRow, int fromCol) {
        final t = from == null ? _spawn() : tiles[from]!;
        if (from != null) tiles[from] = null;
        tiles[to] = t;
        moved.add(t);
        final path = beat.falls.putIfAbsent(t, () => []);
        if (path.isEmpty || path.last.$1 < tick - 1) path.add((tick - 1, fromRow, fromCol));
        path.add((tick, to ~/ cols, to % cols));
      }
      bool ready(int i) => free(i) && !moved.contains(tiles[i]);
      for (var i = cells - 1; i >= 0; i--) {
        if (hole[i] || box[i] > 0 || tiles[i] != null) continue;
        final r = i ~/ cols, c = i % cols;
        var up = r - 1;
        while (up >= 0 && hole[up * cols + c]) {
          up--;
        }
        if (up < 0) {
          move(null, i, r - 1, c);
          continue;
        }
        if (ready(up * cols + c)) {
          move(up * cols + c, i, up, c);
          continue;
        }
        // Shaded: nothing can ever arrive from straight above.
        var s = up;
        while (s >= 0 && (hole[s * cols + c] || (box[s * cols + c] == 0 && tiles[s * cols + c] == null))) {
          s--;
        }
        if (s < 0 || free(s * cols + c) || r == 0) continue;
        for (final d in tick.isEven ? const [-1, 1] : const [1, -1]) {
          final x = c + d, from = (r - 1) * cols + x;
          if (x < 0 || x >= cols || !ready(from)) continue;
          move(from, i, r - 1, x);
          break;
        }
      }
      if (moved.isEmpty) return;
      beat.ticks = tick;
    }
  }

  /// Rearranges the loose tiles until there is a move and no ready-made match.
  void shuffle() {
    final at = [for (var i = 0; i < cells; i++) if (free(i) && tiles[i]!.power == Power.none) i];
    if (at.isEmpty) return;
    for (var n = 0; n < 400; n++) {
      if (n < 200) {
        final kinds = [for (final i in at) tiles[i]!.kind]..shuffle(_rng);
        for (final (k, i) in at.indexed) {
          tiles[i]!.kind = kinds[k];
        }
      } else {
        for (final i in at) {
          tiles[i]!.kind = _rng.nextInt(kinds);
        }
      }
      if (_groups().isEmpty && hasMove()) return;
    }
    // shortcut: a board too cramped for any match gets a rainbow swatch, so play always goes on.
    tiles[at.first]!
      ..kind = -1
      ..power = Power.rainbow;
  }
}
