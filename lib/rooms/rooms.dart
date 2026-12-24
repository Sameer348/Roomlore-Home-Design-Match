import 'package:flutter/painting.dart';
import 'iso.dart';
import 'items.dart';

typedef Draw = void Function(Iso i);

class Slot {
  const Slot(this.name, this.spot, this.styles, {this.old, this.wall = false});
  final String name;

  /// Where the piece stands, for the dust puff and its pop: x, y, z.
  final (double, double, double) spot;
  final List<(String, Draw)> styles;

  /// The unloved version; the first style, faded, when absent.
  final Draw? old;
  final bool wall;
}

enum Who { mira, theo }

class Room {
  const Room(this.name, this.slots, {required this.intro, required this.outro, required this.page});
  final String name;

  /// In paint order, back to front.
  final List<Slot> slots;
  final List<(Who, String)> intro, outro;

  /// A page of Odile's notebook, found when the room is finished.
  final String page;
}

const slotsPerRoom = 8, undone = 3;

/// Eight jobs cost what ten wins pay. Levels never run out, so nobody can get stuck.
const costs = [100, 100, 120, 120, 130, 130, 150, 150];

void paintSlot(Iso i, Slot s, int style) {
  if (style == undone) {
    i.drab = true;
    (s.old ?? s.styles.first.$2)(i);
    i.drab = false;
  } else {
    s.styles[style].$2(i);
  }
}

void _nothing(Iso i) {}

const _pink = Color(0xFFF2A7B5), _sky = Color(0xFF8CC7E8), _teal = Color(0xFF2F7F86), _plum = Color(0xFF7D5A8C), _sage = Color(0xFFA9C2A0), _rose = Color(0xFFD9687C), _navy = Color(0xFF34507A), _mustard = Color(0xFFE8B23F), _cream = Color(0xFFF6E8CF), _mint = Color(0xFFBFE0D0);

Slot _walls(List<(String, Wall, Color, Color, Color)> s) => Slot('Walls', (3.5, 0, 4), [for (final (n, w, a, b, t) in s) (n, (i) => walls(i, w, a, b, trim: t))], wall: true);
Slot _floor(List<(String, Ground, Color, Color)> s) => Slot('Floor', (5, 5, 0), [for (final (n, g, a, b) in s) (n, (i) => ground(i, g, a, b))], wall: true);

void _dining(Iso i, Color top, Color frame, Color seat, int style) {
  const x = 3.1, y = 3.7;
  for (final u in const [.5, 2.0, 3.5]) {
    chair(i, x + u, y - .75, frame, seat, 0, style: style);
  }
  chair(i, x - .85, y + .7, frame, seat, 1, style: style);
  table(i, x, y, 5, 2.4, top, style);
  i.box(x + .4, y + .75, 1.95, 4.2, .9, .04, light(seat, .45), r: .01);
  for (final u in const [.5, 2.0, 3.5]) {
    for (final v in const [.32, 2.05]) {
      i.c.drawOval(Iso.ring(i.p(x + u + .5, y + v, 1.97), .33), i.fill(white));
      i.c.drawOval(Iso.ring(i.p(x + u + .5, y + v, 1.98), .22), i.fill(light(seat, .3)));
    }
  }
  i.cyl(x + 2.5, y + 1.2, 1.98, .26, .5, .2, style == 1 ? _teal : white, open: true);
  flowers(i, x + 2.5, y + 1.2, 2.48, .85, seat, n: 7);
  chair(i, x + 4.8, y + .7, frame, seat, 3, style: style);
  for (final u in const [.5, 2.0, 3.5]) {
    chair(i, x + u, y + 2.15, frame, seat, 2, style: style);
  }
}

void _piano(Iso i, Color k, int style) {
  const x = 5.9;
  i.shadow(x, 0, 3.6, 1.7);
  i.box(x, .05, 0, 3.6, .95, 3.2, k, r: style == 1 ? .16 : .06);
  i.box(x + .1, .9, 1.45, 3.4, .75, .28, k);
  for (final u in const [.1, 3.3]) {
    i.box(x + u, 1.4, 0, .2, .2, 1.5, k);
  }
  i.flat(x + .22, 1.0, 1.75, (c) {
    c.drawRect(const Rect.fromLTWH(0, 0, 3.16, .6), i.fill(white));
    for (var n = 0; n < 16; n++) {
      c.drawLine(Offset(n * .2, 0), Offset(n * .2, .6), i.line(steel, .02));
      if (n % 7 != 2 && n % 7 != 6) c.drawRect(Rect.fromLTWH(n * .2 + .14, 0, .12, .36), i.fill(black));
    }
  });
  i.face(x + 1.2, 1.02, 2.95, (c) {
    c.drawRect(const Rect.fromLTWH(0, 0, 1.2, .85), i.fill(white));
    for (var n = 0; n < 4; n++) {
      c.drawLine(Offset(.12, .2 + n * .15), Offset(1.08, .2 + n * .15), i.line(black, .025));
    }
  });
  i.cyl(x + .5, .5, 3.2, .18, .5, .24, style == 2 ? brass : _teal, open: true);
  flowers(i, x + .5, .5, 3.7, .6, _pink);
  tableLamp(i, x + 3, .5, 3.2, brass, _cream, s: .75);
  i.shade(x + 1.8, 2.6, .5);
  i.cyl(x + 1.8, 2.6, 0, .4, .1, .36, black);
  i.cyl(x + 1.8, 2.6, .1, .1, .8, .1, black);
  i.cyl(x + 1.8, 2.6, .9, .52, .24, .52, style == 1 ? _rose : _navy);
}

final rooms = <Room>[
  Room('Living Room', [
    _walls([('Garden Leaf', Wall.leaf, const Color(0xFFDCEAD9), const Color(0xFFB4D0B4), white), ('Coral Panels', Wall.panel, const Color(0xFFFBE3D3), const Color(0xFFEFA98E), white), ('Midnight Stripe', Wall.stripe, const Color(0xFF3F6484), const Color(0xFF48708F), const Color(0xFFF2E3C2))]),
    _floor([('Honey Planks', Ground.planks, const Color(0xFFE3B47D), const Color(0xFFD39C62)), ('Walnut Zigzag', Ground.herring, const Color(0xFFA96F4A), const Color(0xFF8A563A)), ('Pale Terrazzo', Ground.terrazzo, const Color(0xFFF1EADD), const Color(0xFFB8AFA6))]),
    Slot('Window', (6.4, 0, 4.4), [('White Arch', (i) => window(i, 5.1, 2.8, white, _rose, style: 1)), ('Classic Oak', (i) => window(i, 5.1, 2.8, wood, _teal)), ('Clean Blind', (i) => window(i, 4.9, 3.2, black, _cream, style: 2))], wall: true),
    Slot('Rug', (5.2, 5.2, 0), [('Sunny Diamonds', (i) => rug(i, 2.9, 3.2, 5.6, 4.4, const Color(0xFFE8705A), const Color(0xFFF6C667), 0)), ('Round Ripple', (i) => rug(i, 2.7, 2.9, 5.8, 5.2, _teal, _mint, 1)), ('Harbour Stripe', (i) => rug(i, 2.9, 3.2, 5.6, 4.4, _cream, _navy, 2))]),
    Slot('Fireplace', (.6, 5, 2), [('White Mantel', (i) => i.turn(() => fireplace(i, 3.2, white, _teal, 0))), ('Red Brick', (i) => i.turn(() => fireplace(i, 3.2, const Color(0xFFC96F55), const Color(0xFFB85C46), 1))), ('Sage Arch', (i) => i.turn(() => fireplace(i, 3.2, _sage, const Color(0xFF5E8069), 2)))]),
    Slot('Lamp and plants', (1.2, 1.2, 2), [('Linen Drum', (i) { floorLamp(i, 1.3, 1.3, _cream, 0); plant(i, 9.3, .9, 0, 1.1, clay, 0); }), ('Brass Arc', (i) { floorLamp(i, 1.1, 1.1, _mustard, 1); plant(i, 9.3, .9, 0, 1.1, white, 1); }), ('Paper Moon', (i) { floorLamp(i, 1.3, 1.3, _cream, 2); plant(i, 9.3, .9, 0, 1.15, _navy, 2); })], old: (i) => clutter(i, .7, .6)),
    Slot('Sofa', (6, 1.4, 1), [('Teal Lounger', (i) => sofa(i, 3.4, .35, 4.9, _teal, _mustard, 0)), ('Rolled Rose', (i) => sofa(i, 3.4, .35, 4.9, const Color(0xFFE58D93), _cream, 1)), ('Shell Velvet', (i) => sofa(i, 3.4, .35, 4.9, _mustard, _plum, 2))]),
    Slot('Coffee table', (5.4, 5.2, .8), [('Oak Slab', (i) => coffeeTable(i, 4.3, 4.6, oak, 0)), ('Walnut Drum', (i) => coffeeTable(i, 4.4, 4.5, const Color(0xFF9A6244), 1)), ('Marble and Brass', (i) => coffeeTable(i, 4.3, 4.6, white, 2))]),
  ], intro: const [
    (Who.theo, 'You must be the new designer! I am Theo. My grandmother Odile left me this house: Number 8, Lantern Row.'),
    (Who.mira, 'And I am Mira. We run Roomlore together now, you and I. Every room has a story. We help it tell a better one.'),
    (Who.theo, 'This one mostly tells me the roof leaks. Can we save it?'),
    (Who.mira, 'Solve puzzles, earn coins, and pick every piece yourself. Shall we?'),
  ], outro: const [
    (Who.theo, 'I used to nap in front of that fire. I had forgotten how warm it felt.'),
    (Who.mira, 'Look, something was tucked behind the mantel. A page in her handwriting.'),
  ], page: 'I bought this house for its fireplace. The seller said it had not been lit in years. I lit it that same night, sat on a crate and ate cold soup. It was the best dinner of my life.'),

  Room('Kitchen', [
    _walls([('Butter Tile', Wall.tile, const Color(0xFFFBEFD2), const Color(0xFFF3CF85), white), ('Old Brick', Wall.brick, const Color(0xFFD98F74), const Color(0xFFBE6E56), _cream), ('Mint Dots', Wall.dots, const Color(0xFFCDE8DC), white, white)]),
    _floor([('Checkerboard', Ground.check, const Color(0xFFF6EFE2), const Color(0xFF7DA79D)), ('Honey Planks', Ground.planks, const Color(0xFFE3B47D), const Color(0xFFD39C62)), ('Terracotta Hex', Ground.hex, const Color(0xFFE09A76), const Color(0xFFF0C6A4))]),
    Slot('Window', (4.9, 0, 4.8), [('Cafe Curtains', (i) => window(i, 3.1, 3, white, const Color(0xFFE2574C), z: 5.9, h: 2.5, beam: false)), ('Green Frame', (i) => window(i, 3.1, 3, const Color(0xFF5E8069), _cream, z: 5.9, h: 2.5, beam: false)), ('Roman Blind', (i) => window(i, 3.1, 3, wood, _sky, style: 2, z: 5.9, h: 2.5, beam: false))], wall: true),
    Slot('Counter', (4, .9, 1.5), [('Sage Shaker', (i) => counter(i, .2, 6.6, const Color(0xFF8DB09A), oak, 0)), ('Blue Beadboard', (i) => counter(i, .2, 6.6, const Color(0xFF6FA0C2), white, 1)), ('Plum and Brass', (i) => counter(i, .2, 6.6, _plum, _cream, 2))]),
    Slot('Cooker', (8.2, .9, 2), [('Cream Range', (i) => stove(i, 7.1, _cream, steel, 0)), ('Retro Red', (i) => stove(i, 7.1, const Color(0xFFE2705F), white, 1)), ('Navy Chef', (i) => stove(i, 7.1, _navy, brass, 2))]),
    Slot('Fridge and shelf', (.9, 4, 2.4), [
      ('Silver Classic', (i) => i.turn(() { fridge(i, 2.6, const Color(0xFFD3DCE0), 0); shelf(i, 5.4, 0, 3.4, 4.4, oak, 0, fill: 3, levels: 3); })),
      ('Round Retro', (i) => i.turn(() { fridge(i, 2.6, const Color(0xFF8ED0C6), 1); shelf(i, 5.4, 0, 3.4, 4.4, white, 1, fill: 3, levels: 3); })),
      ('Tall Larder', (i) => i.turn(() { fridge(i, 2.6, const Color(0xFF5E8069), 2); shelf(i, 5.4, 0, 3.4, 4.4, walnut, 0, fill: 1, levels: 3); })),
    ]),
    Slot('Island', (5.6, 5, 1.6), [('Oak Block', (i) => island(i, 3.7, 4.2, _cream, oak, clay, 0)), ('Farmhouse Blue', (i) => island(i, 3.7, 4.2, const Color(0xFF6FA0C2), white, _mustard, 1)), ('Bistro Brass', (i) => island(i, 3.7, 4.2, const Color(0xFF4A5F58), white, _rose, 2))]),
    Slot('Lights', (5.6, 5, 4.6), [('Enamel Domes', (i) => pendants(i, const [(4.6, 5), (6.9, 5)], clay, 0)), ('Woven Baskets', (i) => pendants(i, const [(4.6, 5), (6.9, 5)], oak, 1)), ('Glass Globes', (i) => pendants(i, const [(4.2, 5), (5.7, 5), (7.2, 5)], const Color(0xFFFFF1CF), 2))], old: _nothing),
  ], intro: const [
    (Who.theo, 'The oven door fell off when I said hello to it.'),
    (Who.mira, 'Then it was waiting for a dramatic exit. Kitchens are the heart of a house. Let us get this one beating.'),
  ], outro: const [
    (Who.theo, 'I made toast. I only burned half of it. This room is magic.'),
    (Who.mira, 'Odile hid a page inside the recipe tin. Very sensible.'),
  ], page: 'Recipe for friends: leave the back door open, put too much soup on the stove, and never count the chairs. By winter I knew everyone on Lantern Row by the way they knocked.'),

  Room('Bedroom', [
    _walls([('Lilac Stripe', Wall.stripe, const Color(0xFFE6DCF0), const Color(0xFFDBCDE9), white), ('Dusk Hills', Wall.arch, const Color(0xFFF9DCC9), const Color(0xFFE9A48E), white), ('Forest Leaf', Wall.leaf, const Color(0xFF4F7568), const Color(0xFF63897A), _cream)]),
    _floor([('Walnut Planks', Ground.planks, const Color(0xFFB98258), const Color(0xFFA06C46)), ('Soft Carpet', Ground.carpet, const Color(0xFFEBDCCB), const Color(0xFFD8C4AE)), ('Pale Zigzag', Ground.herring, const Color(0xFFEBCB9F), const Color(0xFFDDB585))]),
    Slot('Window', (0, 7, 4.4), [('Lace White', (i) => i.turn(() => window(i, 5.2, 2.9, white, const Color(0xFFF7F0E6)))), ('Rose Arch', (i) => i.turn(() => window(i, 5.2, 2.9, white, _rose, style: 1))), ('Navy Drapes', (i) => i.turn(() => window(i, 5.2, 2.9, wood, _navy)))], wall: true),
    Slot('Rug', (5.6, 5.5, 0), [('Cloud Round', (i) => rug(i, 2.6, 2.8, 6.8, 5.2, const Color(0xFFF7F0E6), const Color(0xFFD9C7E6), 1)), ('Blush Diamonds', (i) => rug(i, 2.8, 3.6, 6.4, 4.2, const Color(0xFFE99B93), _cream, 0)), ('Ink Stripe', (i) => rug(i, 2.8, 3.6, 6.4, 4.2, _cream, _navy, 2))]),
    Slot('Wardrobe', (1.8, .8, 2.4), [('White Panel', (i) => cabinet(i, .5, 0, 2.7, 1.5, 5, white, 2, 0)), ('Louvred Sage', (i) => cabinet(i, .5, 0, 2.7, 1.5, 5, _sage, 2, 1)), ('Walnut Tall', (i) => cabinet(i, .5, 0, 2.7, 1.5, 5, const Color(0xFF94603F), 2, 2))]),
    Slot('Bed', (5.7, 2.6, 1), [('Quiet Oak', (i) => bed(i, 3.9, .2, 3.7, 5, oak, _plum, const Color(0xFFCDB6E0), 0)), ('Tufted Coral', (i) => bed(i, 3.9, .2, 3.7, 5, const Color(0xFFE98A78), _cream, _teal, 1)), ('Canopy Dream', (i) => bed(i, 3.9, .2, 3.7, 5, walnut, _sage, _cream, 2))]),
    Slot('Bedside table', (8.8, .9, 1), [('Little White', (i) => nightstand(i, 8.2, .2, white, _cream, 0)), ('Beadboard Blue', (i) => nightstand(i, 8.2, .2, const Color(0xFF86B1C9), _pink, 1)), ('Brass Foot', (i) => nightstand(i, 8.2, .2, const Color(0xFF94603F), _mustard, 2))]),
    Slot('Reading chair', (1.3, 5.4, 1), [('Square Grey-Blue', (i) => i.turn(() => armchair(i, 3.1, .5, const Color(0xFF7FA3B8), _mustard, 0))), ('Wingback Rose', (i) => i.turn(() => armchair(i, 3.1, .5, _rose, _cream, 1))), ('Velvet Green', (i) => i.turn(() => armchair(i, 3.1, .5, const Color(0xFF3F7F68), _pink, 2)))]),
  ], intro: const [
    (Who.theo, 'I have been sleeping in the bathtub. Please hurry.'),
    (Who.mira, 'A good bedroom should feel like a deep breath. Soft things first, then a proper bed.'),
  ], outro: const [
    (Who.theo, 'I slept eleven hours. I missed two meetings. Worth it.'),
    (Who.mira, 'There was a page pressed under the drawer lining.'),
  ], page: 'I painted the ceiling dark so I could imagine stars. Then I fixed the window, looked out, and found the real ones had been there all along.'),

  Room('Bathroom', [
    _walls([('Aqua Tile', Wall.tile, const Color(0xFFEFF6F3), const Color(0xFF8CCBC6), white), ('Blush Panels', Wall.panel, const Color(0xFFFCEBE4), const Color(0xFFEDB9AC), white), ('Deep Sea Leaf', Wall.leaf, const Color(0xFF2F6E7A), const Color(0xFF428490), _cream)]),
    _floor([('Pearl Hex', Ground.hex, const Color(0xFFF2EFE8), const Color(0xFF8CCBC6)), ('Black and Cream', Ground.check, const Color(0xFFF6EFE2), const Color(0xFF55505C)), ('Pebble Terrazzo', Ground.terrazzo, const Color(0xFFEFE6DA), const Color(0xFF9CB7B4))]),
    Slot('Window', (0, 5, 5), [('White Arch', (i) => i.turn(() => window(i, 4.3, 2.5, white, white, style: 1, z: 6.3, h: 2.9, beam: false))), ('Rose Curtain', (i) => i.turn(() => window(i, 4.3, 2.5, white, _pink, z: 6.3, h: 2.9, beam: false))), ('Linen Blind', (i) => i.turn(() => window(i, 4.3, 2.5, wood, _cream, style: 2, z: 6.3, h: 2.9, beam: false)))], wall: true),
    Slot('Sink and mirror', (3.4, .7, 2.6), [('Oak and Square', (i) => vanity(i, 1.8, 3.2, oak, white, 0)), ('Blue and Oval', (i) => vanity(i, 1.8, 3.2, const Color(0xFF86B1C9), brass, 1)), ('Plum and Round', (i) => vanity(i, 1.8, 3.2, _plum, brass, 2))]),
    Slot('Towels', (6.8, .5, 2), [('Oak Ladder', (i) => towels(i, 6, .1, wood, const Color(0xFF6DB7B4), 0)), ('Brass Ladder', (i) => towels(i, 6, .1, brass, _rose, 1)), ('Woven Basket', (i) => towels(i, 6, .1, oak, const Color(0xFF6FA0C2), 2))]),
    Slot('Tall plant', (8.9, 1, 1.4), [('Big Leaf', (i) => plant(i, 8.9, 1, 0, 1.35, clay, 0)), ('Little Palm', (i) => plant(i, 8.9, 1, 0, 1.35, _teal, 1)), ('Green Blades', (i) => plant(i, 8.9, 1, 0, 1.35, white, 2))], old: (i) => clutter(i, 8.2, .4)),
    Slot('Bath', (1.4, 5.2, 1), [('Panelled White', (i) => i.turn(() => bath(i, 3.1, .3, white, _teal, 0))), ('Claw-foot Coral', (i) => i.turn(() => bath(i, 3.1, .3, const Color(0xFFEE9A86), brass, 1))), ('Smooth Stone', (i) => i.turn(() => bath(i, 3.1, .3, const Color(0xFFD9E2DE), brass, 2)))]),
    Slot('Bath mat', (4.8, 5.2, 0), [('Shell Round', (i) => mat(i, 3.8, 4.4, const Color(0xFFF2A999), white, 1)), ('Sea Stripe', (i) => mat(i, 3.8, 4.4, white, const Color(0xFF5FB0B4), 2)), ('Lemon Diamonds', (i) => mat(i, 3.8, 4.4, _mustard, white, 0))]),
  ], intro: const [
    (Who.theo, 'The tap sings. Not well, but loudly.'),
    (Who.mira, 'We will give it an early retirement. Think steam, plants, and one very good bath.'),
  ], outro: const [
    (Who.theo, 'I brought my duck. He approves.'),
    (Who.mira, 'And behind the mirror, wrapped in wax paper, page four.'),
  ], page: 'The pipes froze in my first January. Half the street came with kettles. We never did get the water hot, but we laughed until midnight. That is when I stopped feeling new here.'),

  Room('Study', [
    _walls([('Library Green', Wall.panel, const Color(0xFF7FA38D), const Color(0xFF55806B), _cream), ('Biscuit Stripe', Wall.stripe, const Color(0xFFF3E2C6), const Color(0xFFEAD3AE), white), ('Quiet Brick', Wall.brick, const Color(0xFFE6D8C8), const Color(0xFFCDB8A4), white)]),
    _floor([('Dark Zigzag', Ground.herring, const Color(0xFF9A6244), const Color(0xFF7A4B32)), ('Honey Planks', Ground.planks, const Color(0xFFE3B47D), const Color(0xFFD39C62)), ('Moss Carpet', Ground.carpet, const Color(0xFFA7B892), const Color(0xFF8FA37A))]),
    Slot('Window', (0, 5, 4.4), [('Tall Oak', (i) => i.turn(() => window(i, 3.6, 3, wood, _mustard))), ('White Arch', (i) => i.turn(() => window(i, 3.6, 3, white, _teal, style: 1))), ('Black Steel', (i) => i.turn(() => window(i, 3.5, 3.2, black, _cream, style: 2)))], wall: true),
    Slot('Rug', (5.6, 5.4, 0), [('Old Red', (i) => rug(i, 3.2, 3, 5.6, 5, const Color(0xFFB5485D), _mustard, 0)), ('Forest Round', (i) => rug(i, 3.1, 2.8, 5.8, 5.4, const Color(0xFF3F7F68), _sage, 1)), ('Sailor Stripe', (i) => rug(i, 3.2, 3, 5.6, 5, _cream, const Color(0xFF6FA0C2), 2))]),
    Slot('Bookcase', (3.4, .5, 3), [('Walnut Wall', (i) => shelf(i, .6, 0, 5.6, 5.6, const Color(0xFF94603F), 0)), ('Painted White', (i) => shelf(i, .6, 0, 5.6, 5.6, white, 1, fill: 1)), ('Blue Classic', (i) => shelf(i, .6, 0, 5.6, 5.2, const Color(0xFF4A7A9A), 2, fill: 1))]),
    Slot('Armchair', (8.1, 1.5, 1), [('Tan Leather', (i) => armchair(i, 7.1, .5, const Color(0xFFC07A45), _cream, 0)), ('Wingback Green', (i) => armchair(i, 7.1, .5, const Color(0xFF4F8A6E), _mustard, 1)), ('Velvet Plum', (i) => armchair(i, 7.1, .5, _plum, _pink, 2))]),
    Slot('Desk', (1.6, 5.2, 1.6), [
      ('Writer\'s Oak', (i) { i.turn(() => desk(i, 3.1, .5, oak, const Color(0xFF3F7F68), 0)); chair(i, 2.7, 4.4, oak, clay, 3); }),
      ('Painted Blue', (i) { i.turn(() => desk(i, 3.1, .5, const Color(0xFF86B1C9), _cream, 1)); chair(i, 2.7, 4.4, white, _rose, 3, style: 1); }),
      ('Marble Slim', (i) { i.turn(() => desk(i, 3.1, .5, white, _mustard, 2)); chair(i, 2.7, 4.4, black, _teal, 3, style: 2); }),
    ]),
    Slot('Curiosity', (6.8, 6.6, 1.4), [('Ocean Globe', (i) => globe(i, 6.8, 6.6, const Color(0xFF5FA8CF), 0)), ('Antique Globe', (i) => globe(i, 6.8, 6.6, const Color(0xFFE9D3A4), 1)), ('Star Telescope', (i) => globe(i, 6.8, 6.6, _navy, 2))], old: (i) => clutter(i, 6.1, 6)),
  ], intro: const [
    (Who.theo, 'Gran wrote letters in here. Hundreds of them. She never said to whom.'),
    (Who.mira, 'Then this room should be ready for the next letter. Books, light, and a chair that forgives long evenings.'),
  ], outro: const [
    (Who.theo, 'I wrote my first letter today. To you two. It is mostly thank you.'),
    (Who.mira, 'This page was marking her place in an atlas.'),
  ], page: 'I write to every person who ever lived in this house, even the ones I cannot find. A house should keep in touch with its people.'),

  Room('Playroom', [
    _walls([('Sunrise Hills', Wall.arch, const Color(0xFFFFEFC9), const Color(0xFFF9C98B), white), ('Sky Dots', Wall.dots, const Color(0xFFBFE0F2), white, white), ('Candy Stripe', Wall.stripe, const Color(0xFFFCE4E4), const Color(0xFFF8CFD2), white)]),
    _floor([('Pale Planks', Ground.planks, const Color(0xFFF0D2A4), const Color(0xFFE4BE88)), ('Grass Carpet', Ground.carpet, const Color(0xFFA9D18F), const Color(0xFF8FBF78)), ('Jelly Check', Ground.check, const Color(0xFFFDF3E0), const Color(0xFFF7C5A8))]),
    Slot('Garland', (3, 0, 5.8), [('Party Bunting', (i) => garland(i, _rose, _sky, 0)), ('Little Clouds', (i) => garland(i, _sky, _pink, 1)), ('Paper Stars', (i) => garland(i, _pink, _rose, 2))], old: _nothing, wall: true),
    Slot('Rug', (5.6, 5.8, 0), [('Rainbow Round', (i) => rug(i, 2.9, 3, 6, 5.6, const Color(0xFFF2836B), const Color(0xFFFFD36B), 1)), ('Picnic Diamonds', (i) => rug(i, 3, 3.3, 5.8, 5, _sky, white, 0)), ('Mint Stripe', (i) => rug(i, 3, 3.3, 5.8, 5, white, const Color(0xFF7CC9AE), 2))]),
    Slot('Bed', (5.6, 1.4, 1.4), [('Little House', (i) => kidBed(i, 3, .2, oak, const Color(0xFF7CC9AE), 0)), ('Brave Boat', (i) => kidBed(i, 3, .2, const Color(0xFF5E9FD0), const Color(0xFFF2836B), 1)), ('Red Racer', (i) => kidBed(i, 3, .2, const Color(0xFFE2574C), _sky, 2))]),
    Slot('Toy shelf', (.6, 5, 1.8), [('Oak Cubes', (i) => i.turn(() => shelf(i, 3.2, 0, 4.2, 3.4, oak, 0, fill: 2, levels: 3))), ('White Cottage', (i) => i.turn(() => shelf(i, 3.2, 0, 4.2, 3.4, white, 1, fill: 2, levels: 3))), ('Yellow Tower', (i) => i.turn(() => shelf(i, 3.2, 0, 4.2, 3.4, const Color(0xFFF7C948), 2, fill: 2, levels: 3)))]),
    Slot('Big toy', (4.6, 5.6, 1.2), [('Adventure Tent', (i) => toy(i, 3.4, 4.2, _cream, clay, 0)), ('Rocking Horse', (i) => toy(i, 3.4, 4.4, const Color(0xFFD9A05F), const Color(0xFFE2574C), 1)), ('Wooden Train', (i) => toy(i, 3.6, 4.2, const Color(0xFFE2574C), const Color(0xFF5E9FD0), 2))], old: (i) => clutter(i, 3.8, 4.8)),
    Slot('Little table', (8.4, 5.4, 1), [
      ('Round Oak', (i) { chair(i, 7.9, 3.6, oak, _rose, 0, h: 1.9); table(i, 7.5, 4.5, 1.9, 1.9, oak, 1, h: 1.35); chair(i, 7.9, 6.4, oak, _sky, 2, h: 1.9); }),
      ('White Square', (i) { chair(i, 7.9, 3.6, white, _mustard, 0, h: 1.9, style: 1); table(i, 7.5, 4.6, 1.9, 1.8, white, 0, h: 1.35); chair(i, 7.9, 6.4, white, _mustard, 2, h: 1.9, style: 1); }),
      ('Bright Metal', (i) { chair(i, 7.9, 3.6, _sky, const Color(0xFF7CC9AE), 0, h: 1.9, style: 2); table(i, 7.5, 4.6, 1.9, 1.8, _mustard, 2, h: 1.35); chair(i, 7.9, 6.4, _sky, _rose, 2, h: 1.9, style: 2); }),
    ]),
  ], intro: const [
    (Who.theo, 'My niece visits next week. She is six and has very firm opinions.'),
    (Who.mira, 'The best clients always do. Bring colour, and leave plenty of floor for adventures.'),
  ], outro: const [
    (Who.theo, 'She gave the room nine out of ten. She is keeping one point for a dragon.'),
    (Who.mira, 'Fair. And look, a page folded into a paper boat.'),
  ], page: 'I never had children, yet this room was always full of them. The rule was simple: any fort built before lunch was allowed to stay until Sunday.'),

  Room('Garden Room', [
    Slot('Glass walls', (3.5, 0, 4), [('White Orangery', (i) => glassWalls(i, white, const Color(0xFFE6EFE4), 0)), ('Green Arches', (i) => glassWalls(i, const Color(0xFF5E8069), const Color(0xFFD99A7C), 1)), ('Black Steel', (i) => glassWalls(i, black, const Color(0xFFE9DCC3), 2))], wall: true),
    _floor([('Warm Terracotta', Ground.hex, const Color(0xFFDE9470), const Color(0xFFEDB795)), ('Garden Check', Ground.check, const Color(0xFFF2EBDB), const Color(0xFF9DBD9A)), ('Deck Planks', Ground.planks, const Color(0xFFCFA57A), const Color(0xFFBD9066))]),
    Slot('Hanging plants', (5, 1, 4.6), [('Clay Pots', (i) => hanging(i, const [(2.2, .8), (5.2, .8), (8.4, .8)], clay, 0)), ('Woven Baskets', (i) => hanging(i, const [(2.2, .8), (5.2, .8), (8.4, .8)], oak, 1)), ('White Bowls', (i) => hanging(i, const [(2.2, .8), (5.2, .8), (8.4, .8)], white, 2))], old: _nothing, wall: true),
    Slot('Flower beds', (6, .9, 1), [('Timber Trough', (i) => planter(i, 2.2, .2, 7.4, wood, _rose, 0)), ('Glazed Blue', (i) => planter(i, 2.2, .2, 7.4, const Color(0xFF5E9FD0), _mustard, 1)), ('Stone Meadow', (i) => planter(i, 2.2, .2, 7.4, const Color(0xFFD8D2C6), _plum, 2))]),
    Slot('Garden seat', (1.2, 5, 1.4), [('Swing Bench', (i) => i.turn(() => gardenSeat(i, 3, .5, white, const Color(0xFF7CC9AE), 0))), ('Egg Chair', (i) => i.turn(() => gardenSeat(i, 3.4, .3, oak, _rose, 1))), ('Slow Daybed', (i) => i.turn(() => gardenSeat(i, 3, .5, walnut, _cream, 2)))]),
    Slot('Water', (7.8, 3.8, 1), [('Tiered Fountain', (i) => fountain(i, 7.9, 3.9, const Color(0xFFE6DFD2), 0)), ('Lily Pond', (i) => fountain(i, 7.9, 3.9, const Color(0xFFB9A48C), 1)), ('Bird Bath', (i) => fountain(i, 7.9, 3.9, const Color(0xFFCFD6D2), 2))]),
    Slot('Tea table', (5.3, 7, 1), [
      ('White Bistro', (i) { chair(i, 3, 6.6, white, const Color(0xFF7CC9AE), 1, style: 1); table(i, 4.1, 6.1, 2.1, 2.1, white, 1, h: 1.5); _tea(i, clay); chair(i, 6.3, 6.6, white, const Color(0xFF7CC9AE), 3, style: 1); }),
      ('Rustic Oak', (i) { chair(i, 3, 6.6, wood, clay, 1); table(i, 4.1, 6.1, 2.1, 2.1, oak, 0, h: 1.5); _tea(i, _teal); chair(i, 6.3, 6.6, wood, clay, 3); }),
      ('Blue Metal', (i) { chair(i, 3, 6.6, _navy, _mustard, 1, style: 2); table(i, 4.1, 6.1, 2.1, 2.1, const Color(0xFF5E9FD0), 2, h: 1.5); _tea(i, _rose); chair(i, 6.3, 6.6, _navy, _mustard, 3, style: 2); }),
    ]),
    Slot('String lights', (4.5, 4.5, 6), [('Golden Bulbs', (i) => stringLights(i, const Color(0xFFFFDF8E), 0)), ('Party Colours', (i) => stringLights(i, brass, 1)), ('Paper Lanterns', (i) => stringLights(i, const Color(0xFFF7B267), 2))], old: _nothing),
  ], intro: const [
    (Who.theo, 'Something in here moved. I think it was a fern.'),
    (Who.mira, 'Ferns are very shy before noon. Clean glass, good soil, and somewhere to drink tea.'),
  ], outro: const [
    (Who.theo, 'The neighbours came to look. Then they stayed. Then they brought cake.'),
    (Who.mira, 'Just like the notebook said. This page was in a seed packet.'),
  ], page: 'Everything I planted from kindness grew. The roses I planted to impress people died in a week. I have tried to remember that.'),

  Room('Dining Hall', [
    _walls([('Wine Panels', Wall.panel, const Color(0xFFF3DCD2), const Color(0xFFA9505F), _cream), ('Gold Leaf', Wall.leaf, const Color(0xFFFBF0D9), const Color(0xFFEBCF94), white), ('Blue Hour', Wall.arch, const Color(0xFF6C93B5), const Color(0xFF4C739A), _cream)]),
    _floor([('Grand Zigzag', Ground.herring, const Color(0xFFD9A36B), const Color(0xFFC08850)), ('Ballroom Check', Ground.check, const Color(0xFFF6EFE2), const Color(0xFF8A7F91)), ('Rich Walnut', Ground.planks, const Color(0xFF9A6244), const Color(0xFF85523A))]),
    Slot('Window', (2.8, 0, 4.4), [('Grand Arch', (i) => window(i, 1.7, 3, white, const Color(0xFFA9505F), style: 1)), ('Golden Drapes', (i) => window(i, 1.7, 3, wood, _mustard)), ('Evening Blue', (i) => window(i, 1.7, 3, white, _navy))], wall: true),
    Slot('Sideboard', (.8, 5, 1.4), [
      ('Walnut and Art', (i) => i.turn(() { picture(i, 3.9, 6, 2.6, 2.2, brass, _teal, _mustard, 0); cabinet(i, 3, 0, 4.4, 1.4, 2.3, const Color(0xFF94603F), 3, 0); _dresser(i); })),
      ('Painted Green', (i) => i.turn(() { picture(i, 4.1, 6.1, 2.2, 2.4, white, _rose, _mustard, 1); cabinet(i, 3, 0, 4.4, 1.4, 2.3, const Color(0xFF6E9B86), 3, 1); _dresser(i); })),
      ('Ivory and Brass', (i) => i.turn(() { picture(i, 3.9, 6, 2.6, 2.2, black, _navy, clay, 2); cabinet(i, 3, 0, 4.4, 1.4, 2.3, _cream, 3, 2); _dresser(i); })),
    ]),
    Slot('Piano', (7.7, .7, 2), [('Walnut Upright', (i) => _piano(i, const Color(0xFF94603F), 0)), ('Ivory Parlour', (i) => _piano(i, _cream, 1)), ('Glossy Black', (i) => _piano(i, const Color(0xFF45404F), 2))]),
    Slot('Rug', (5.6, 5, 0), [('Royal Diamonds', (i) => rug(i, 1.9, 2.7, 7.4, 5.2, const Color(0xFFA9505F), _mustard, 0)), ('Sage Oval', (i) => rug(i, 1.7, 2.5, 7.8, 5.6, _sage, _cream, 1)), ('Evening Stripe', (i) => rug(i, 1.9, 2.7, 7.4, 5.2, _cream, const Color(0xFF6C93B5), 2))]),
    Slot('Dining table', (5.6, 5, 1.6), [('Family Oak', (i) => _dining(i, oak, wood, const Color(0xFFD9687C), 0)), ('Farmhouse White', (i) => _dining(i, white, white, const Color(0xFF7CB59A), 1)), ('Velvet Supper', (i) => _dining(i, const Color(0xFF94603F), black, const Color(0xFF5E86B8), 2))]),
    Slot('Chandelier', (5.6, 5, 5.4), [('Candle Arms', (i) => chandelier(i, 5.6, 4.9, brass, 0)), ('Iron Ring', (i) => chandelier(i, 5.6, 4.9, black, 1)), ('Glass Bubbles', (i) => chandelier(i, 5.6, 4.9, brass, 2))], old: _nothing),
  ], intro: const [
    (Who.theo, 'Last room. I have invited everyone. Everyone. Is that too many?'),
    (Who.mira, 'For Odile\'s table? She would call it a quiet evening. Let us finish this properly.'),
  ], outro: const [
    (Who.theo, 'Every chair was full. Someone played the piano. I think the house was smiling.'),
    (Who.mira, 'The last page was under the head of the table. It has your name on it, Theo. And ours.'),
  ], page: 'To whoever fixed the rooms: thank you. A house is only wood and glass until someone cares for it. Then it is a story. Keep adding pages. Love, Odile.'),
];

void _tea(Iso i, Color k) {
  i.cyl(5.1, 7.1, 1.68, .3, .4, .2, k);
  i.ball(5.1, 7.1, 2.15, .08, brass);
  i.cyl(4.7, 7.5, 1.68, .13, .2, .18, white, open: true);
  i.cyl(5.7, 6.9, 1.68, .13, .2, .18, white, open: true);
}

void _dresser(Iso i) {
  tableLamp(i, 3.6, .6, 2.3, brass, _cream);
  i.cyl(6.6, .6, 2.3, .2, .6, .26, _teal, open: true);
  flowers(i, 6.6, .6, 2.9, .7, _pink);
  i.box(4.7, .4, 2.3, 1.1, .6, .1, oak);
  for (final (u, k) in const [(4.95, clay), (5.3, _mustard), (5.55, _rose)]) {
    i.ball(u, .7, 2.52, .15, k);
  }
}

/// Paints a whole room. [styles] holds one digit per slot; [undone] means not yet renovated.
void paintRoom(Canvas c, Room r, List<int> styles, {int? skip, int? only}) {
  final i = Iso(c);
  for (final (n, s) in r.slots.indexed) {
    if (n != skip && (only == null || n == only)) paintSlot(i, s, styles[n]);
  }
}
