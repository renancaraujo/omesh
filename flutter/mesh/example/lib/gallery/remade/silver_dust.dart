import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// The grain that breaks the stripes of [_dust] into specks. The scatter is
/// longer than a stripe is wide, so each speck lands on a white stripe or a
/// black one by chance.
const silverDustGrain = OMeshGrain(
  amount: 1,
  scatter: 36,
  shadows: 1,
  midtones: 1,
  highlights: 1,
);

/// Where the columns of the light stand.
const List<double> _across = [0, .13, .28, .43, .55, .66, .77, .88, 1];

/// A row of the light: how far below the crest of the upper band it runs at
/// the left and at the right edge of the frame, and its color at each column.
typedef _Row = ({double left, double right, List<int> colors});

const List<_Row> _light = [
  (
    left: -.345,
    right: -.755,
    colors: [
      0x5f5953, 0x4e4842, 0x282423, 0x191615, 0x1f1c19, //
      0x3f362f, 0x6f655c, 0xa3998e, 0x8e887f,
    ],
  ),
  (
    left: -.28,
    right: -.625,
    colors: [
      0x645c56, 0x47423d, 0x24211f, 0x191716, 0x1d1a18, //
      0x302824, 0x50463d, 0x5b514a, 0x45403c,
    ],
  ),
  (
    left: -.21,
    right: -.49,
    colors: [
      0x605a55, 0x403b38, 0x1d1c1b, 0x0c0c0c, 0x060606, //
      0x080808, 0x100d0d, 0x161412, 0x352e2a,
    ],
  ),
  (
    left: -.145,
    right: -.35,
    colors: [
      0x6c6761, 0x413e3c, 0x1a1a1a, 0x080808, 0x030303, //
      0x010101, 0x010101, 0x000000, 0x010101,
    ],
  ),
  (
    left: -.09,
    right: -.21,
    colors: [
      0x9b968f, 0x5e5b59, 0x302f2f, 0x191919, 0x0e0e0e, //
      0x0b0b0b, 0x040404, 0x010101, 0x000000,
    ],
  ),
  (
    left: -.045,
    right: -.1,
    colors: [
      0xa7a39c, 0x908b85, 0x6b6967, 0x545352, 0x3a3938, //
      0x2b2a29, 0x1f1d1b, 0x1c1918, 0x1f1a19,
    ],
  ),
  (
    left: 0,
    right: 0,
    colors: [
      0xb2aba2, 0xb0a89f, 0xaeaaa2, 0x9b9893, 0x7e7c79, //
      0x5b5957, 0x373433, 0x191717, 0x26221f,
    ],
  ),
  (
    left: .03,
    right: .03,
    colors: [
      0xa59a90, 0x9b9084, 0x9a9288, 0x837e78, 0x64625f, //
      0x52514e, 0x353332, 0x1e1c1b, 0x312c28,
    ],
  ),
  (
    left: .06,
    right: .06,
    colors: [
      0x7f7267, 0x73675d, 0x61574e, 0x504b47, 0x383735, //
      0x2c2b29, 0x2b2928, 0x242220, 0x37312d,
    ],
  ),
  (
    left: .095,
    right: .095,
    colors: [
      0x483e36, 0x352d28, 0x231e1c, 0x111110, 0x0d0d0c, //
      0x0c0b0b, 0x191818, 0x252221, 0x3f3833,
    ],
  ),
  (
    left: .15,
    right: .15,
    colors: [
      0x100e0e, 0x080808, 0x050505, 0x030303, 0x030403, //
      0x080808, 0x121111, 0x2b2726, 0x544a44,
    ],
  ),
  (
    left: .24,
    right: .24,
    colors: [
      0x020202, 0x040404, 0x0c0b0b, 0x1a1817, 0x322f2c, //
      0x423f3d, 0x433f3d, 0x5e5852, 0x7b7168,
    ],
  ),
  (
    left: .325,
    right: .365,
    colors: [
      0x000000, 0x040403, 0x191513, 0x463d37, 0x998c80, //
      0xd6d3cc, 0xd3d0c9, 0x908980, 0x7f766c,
    ],
  ),
  (
    left: .43,
    right: .46,
    colors: [
      0x020202, 0x000000, 0x040303, 0x100e0d, 0x342c27, //
      0x9e968b, 0xd3d0c8, 0x908980, 0x7f766c,
    ],
  ),
  (
    left: .55,
    right: .55,
    colors: [
      0x131212, 0x050505, 0x010101, 0x010101, 0x231e1a, //
      0x9e968b, 0xd3d0c8, 0x908980, 0x7f766c,
    ],
  ),
  (
    left: .68,
    right: .68,
    colors: [
      0x413b37, 0x121010, 0x020202, 0x010101, 0x231e1a, //
      0x9e968b, 0xd3d0c8, 0x908980, 0x7f766c,
    ],
  ),
];

/// The row on the crest of the upper band.
const _crest = 6;

/// The row in the dark between the two bands.
const _valley = 10;

/// The row along the lower band.
const _lower = 12;

/// How far below the crest [row] runs at [x].
double _below(int row, double x) =>
    lerpD(_light[row].left, _light[row].right, x);

/// The height of [row] at [x].
///
/// [spread] moves the rows near the crest away from it, or closer when it is
/// negative; the top row and the lower band stay. [sag] moves the middle of
/// the crest down and the other rows with it, less the nearer they are to the
/// top or the bottom row, which stay.
double _height(int row, double x, double spread, double sag) {
  final below = _below(row, x);
  final toBand = below / _below(row < _crest ? 0 : _lower, x);
  final toEnd = below / _below(row < _crest ? 0 : _light.length - 1, x);
  return .335 +
      .175 * x +
      .23 * x * x +
      below * (1 + spread * math.max(0.0, 1 - toBand)) +
      sag * 4 * x * (1 - x) * (1 - toEnd);
}

/// The light from row [first] to row [last], laid over the dust.
///
/// The scatter reaches less far in a mesh that covers less of the frame, so
/// the light is cut into parts, which keeps it soft from row to row.
OMeshRect _part(int first, int last, double spread, double sag) => surface(
      cols: _across.length,
      rows: last - first + 1,
      us: _across,
      space: OMeshColorSpace.linear,
      at: (row, x) => Offset(x, _height(first + row, x, spread, sag)),
      color: (row, col, _) =>
          _veil(C(0xff000000 | _light[first + row].colors[col])),
    );

/// What to lay over dust that is grey on average to make it average [light]:
/// black over the dark parts, white over the brightest. It lets through as
/// much of the dust as [light] has room for, and a little less where [light]
/// is brown.
Color _veil(Color light) {
  final least = math.min(light.r, math.min(light.g, light.b));
  final most = math.max(light.r, math.max(light.g, light.b));
  final double brown = math.max(most - least - .06, 0);
  final dust = 2 * math.min(least, 1.0 - most) * (1 - 8 * brown);
  double channel(double value) =>
      ((value - dust / 2) / (1 - dust)).clamp(0.0, 1.0);
  return Color.from(
    alpha: 1 - dust,
    red: channel(light.r),
    green: channel(light.g),
    blue: channel(light.b),
  );
}

/// Black and white upright stripes over the frame, one a row of the mesh.
///
/// The [turned] mesh starts from the lower right corner, which puts its white
/// stripes on the black ones of the other mesh and gives the same point
/// another scatter. At half opacity over the other it adds up to an even
/// grey.
OMeshRect _dust(double opacity, {required bool turned}) {
  const rows = 40;
  double place(double along) => turned ? 1 - along : along;
  return grid(
    2,
    rows,
    straight: true,
    space: OMeshColorSpace.linear,
    at: (col, row) => (place(row / (rows - 1)), place(col.toDouble())),
    color: (_, row) => fade(row.isOdd ? white : black, opacity),
  );
}

final GalleryEntry silverDustEntry = stillLayers(
  'Silver Dust',
  'Two meshes of black and white stripes, broken into specks by scatter and '
      'grain, under a smooth mesh in three parts that carries the light.',
  (k) {
    final spread = lerpD(-.65, .65, k[0]);
    final sag = lerpD(-.12, .12, k[1]);
    return [
      _dust(1, turned: false),
      _dust(.5, turned: true),
      _part(0, _crest, spread, sag),
      _part(_crest, _valley, spread, sag),
      _part(_valley, _light.length - 1, spread, sag),
    ];
  },
  knobs: const [Knob('Spread', .5), Knob('Sag', .5)],
);
