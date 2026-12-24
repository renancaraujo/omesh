import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// The grain of the steel. Its scatter steps through a grid as large as the
/// picture that a mesh splits evenly between its patches, and each step takes
/// on the shape of its patch. Patches over twice as wide as the picture, in a
/// mesh one row high and 39 across, turn the steps into long dashes a pixel or
/// so thick.
const brushedSteelGrain = OMeshGrain(
  amount: 0.12,
  scatter: 11,
  shadows: 0.4,
  highlights: 0.6,
  seed: 1,
);

/// The light on the metal: rows from top to bottom, each a height and the
/// points along it. The fold runs down from the sixth column, which is dark
/// from the row at 0.545 on.
const List<(double, List<(double, int)>)> _lightRows = [
  (
    -0.04,
    [
      (-0.04, 0x8a8887),
      (0.12, 0x5f666e),
      (0.26, 0x353f47),
      (0.37, 0x2d353d),
      (0.45, 0x2b323a),
      (0.52, 0x272c33),
      (0.59, 0x232a31),
      (0.67, 0x1c242a),
      (0.77, 0x15181e),
      (0.88, 0x080708),
      (1.04, 0x000000),
    ]
  ),
  (
    0.24,
    [
      (-0.04, 0x6a6a72),
      (0.12, 0x6b7480),
      (0.26, 0x606973),
      (0.37, 0x566069),
      (0.45, 0x4b565f),
      (0.52, 0x444f59),
      (0.59, 0x3b454e),
      (0.67, 0x29333c),
      (0.77, 0x171f27),
      (0.88, 0x0a0d14),
      (1.04, 0x000000),
    ]
  ),
  (
    0.35,
    [
      (-0.04, 0x404249),
      (0.12, 0x4e5762),
      (0.26, 0x6e7680),
      (0.37, 0x6e7680),
      (0.45, 0x666e78),
      (0.52, 0x667179),
      (0.59, 0x505c67),
      (0.67, 0x39444f),
      (0.77, 0x232d36),
      (0.88, 0x121821),
      (1.04, 0x000000),
    ]
  ),
  (
    0.42,
    [
      (-0.04, 0x353841),
      (0.12, 0x3d454e),
      (0.26, 0x5f6670),
      (0.37, 0x777b82),
      (0.45, 0x838a90),
      (0.52, 0x88939a),
      (0.58, 0x687582),
      (0.66, 0x53606c),
      (0.76, 0x36414c),
      (0.88, 0x151d25),
      (1.04, 0x010000),
    ]
  ),
  (
    0.47,
    [
      (-0.04, 0x24262d),
      (0.12, 0x303941),
      (0.26, 0x4a535d),
      (0.37, 0x71777f),
      (0.45, 0x929293),
      (0.515, 0xc2c1bd),
      (0.57, 0x9da2a3),
      (0.65, 0x72818a),
      (0.75, 0x4c5965),
      (0.87, 0x222b35),
      (1.04, 0x000004),
    ]
  ),
  (
    0.51,
    [
      (-0.04, 0x23222a),
      (0.11, 0x222b32),
      (0.24, 0x38424b),
      (0.36, 0x5e6a72),
      (0.465, 0x999a98),
      (0.517, 0x929594),
      (0.565, 0xafb7bb),
      (0.65, 0x9ea9b3),
      (0.75, 0x72808d),
      (0.87, 0x2b3641),
      (1.04, 0x01040a),
    ]
  ),
  (
    0.545,
    [
      (-0.04, 0x1c1c24),
      (0.10, 0x1f242c),
      (0.23, 0x303b43),
      (0.355, 0x48535b),
      (0.466, 0x838688),
      (0.516, 0x47545f),
      (0.565, 0x707f8c),
      (0.65, 0xa4b0b8),
      (0.75, 0x8e9ca7),
      (0.86, 0x465360),
      (1.04, 0x0a101b),
    ]
  ),
  (
    0.60,
    [
      (-0.04, 0x1d1a20),
      (0.09, 0x1d2329),
      (0.20, 0x242d35),
      (0.33, 0x3a4550),
      (0.44, 0x626d74),
      (0.497, 0x2b3741),
      (0.56, 0x3f4d58),
      (0.65, 0x71808d),
      (0.75, 0x9ca9b2),
      (0.86, 0x687785),
      (1.04, 0x101b28),
    ]
  ),
  (
    0.67,
    [
      (-0.04, 0x1d1b21),
      (0.06, 0x1c1c22),
      (0.15, 0x1b1f26),
      (0.27, 0x263139),
      (0.397, 0x4a555e),
      (0.47, 0x17212b),
      (0.55, 0x1e2a35),
      (0.65, 0x424f5c),
      (0.79, 0x95a4ae),
      (0.89, 0x8192a0),
      (1.04, 0x1d2b3a),
    ]
  ),
  (
    0.76,
    [
      (-0.04, 0x121212),
      (0.03, 0x18181a),
      (0.11, 0x18191f),
      (0.21, 0x212830),
      (0.32, 0x444d57),
      (0.41, 0x121921),
      (0.52, 0x0d131c),
      (0.65, 0x1d2731),
      (0.80, 0x53626f),
      (0.90, 0x9caab6),
      (1.04, 0x34465a),
    ]
  ),
  (
    0.87,
    [
      (-0.04, 0x191919),
      (0.01, 0x191919),
      (0.05, 0x1d1d1d),
      (0.11, 0x262629),
      (0.20, 0x333439),
      (0.29, 0x1b1b1c),
      (0.40, 0x020303),
      (0.62, 0x0a0c12),
      (0.80, 0x253039),
      (0.92, 0x788997),
      (1.04, 0x90a3b2),
    ]
  ),
  (
    1.04,
    [
      (-0.04, 0x303131),
      (-0.02, 0x303131),
      (0.00, 0x303131),
      (0.02, 0x333534),
      (0.04, 0x3b3a3d),
      (0.16, 0x141515),
      (0.32, 0x030303),
      (0.62, 0x000001),
      (0.80, 0x11171e),
      (0.92, 0x34424f),
      (1.04, 0x9db0bd),
    ]
  ),
];

/// The color of the palest dashes and of the hairlines.
const _pale = C(0xfff2f8ff);

/// The color of the shadow under each line.
const _ink = C(0xff03070c);

/// How much light the darkest dash takes away.
const _strength = 0.94;

/// The mean brightness of the weave, without the lines that cross it.
double _plateLight(double depth) => 1 - 0.5 * math.min(1, _strength * depth);

/// The shade over the brushed plate: a thin film where the light falls and
/// near black where it does not. What the film lets through and its own
/// color add up to the light, with dashes of [depth].
OMeshRect _shade(double depth) {
  final plate = mix(black, _pale, _plateLight(depth));

  Color film(int hex) {
    final light = C(hex);
    var through = 0.99;
    for (final (l, p) in [
      (light.r, plate.r),
      (light.g, plate.g),
      (light.b, plate.b),
    ]) {
      through = math.min(through, math.min(l / p, (1 - l) / (1 - p)));
    }
    double own(double l, double p) =>
        ((l - p * through) / (1 - through)).clamp(0, 1);
    return C.from(
      alpha: 1 - through,
      red: own(light.r, plate.r),
      green: own(light.g, plate.g),
      blue: own(light.b, plate.b),
    );
  }

  return surface(
    cols: _lightRows.first.$2.length,
    rows: _lightRows.length,
    flow: true,
    space: OMeshColorSpace.linear,
    at: (row, u) {
      final (y, points) = _lightRows[row];
      final at = u * (points.length - 1);
      final c = at.floor().clamp(0, points.length - 2);
      return Offset(lerpD(points[c].$1, points[c + 1].$1, at - c), y);
    },
    color: (row, col, _) => film(_lightRows[row].$2[col].$2),
  );
}

/// How far a brush mark has risen or dropped at [x]: almost level at the
/// sides, climbing to the right through the middle with a slope of [climb].
double _sweep(double x, double climb) {
  const level = 0.49;
  final d = x - 0.53;
  return climb * (d * d * d / (3 * level * level) - d);
}

/// One upright edge of a brush mesh, from [top] to [bottom]. Heights are
/// those the marks have at the middle of the sweep.
class _End {
  const _End(this.top, this.bottom, this.upper, [Color? lower, this.bulge = 0])
      : lower = lower ?? upper;

  final Offset top;
  final Offset bottom;
  final Color upper;
  final Color lower;

  /// How far the patch to the right of this edge swells up and down.
  final double bulge;
}

/// A mesh one patch high that goes back and forth along the brushing, one
/// patch from each of [ends] to the next. Where patches overlap, the first
/// ones lie on top.
OMeshRect _brush(List<_End> ends, double climb) {
  Offset swept(Offset p) => Offset(p.dx, p.dy + _sweep(p.dx, climb));

  // The handle at [from] of a mark to [to], moved off the mark by [bulge].
  OVertex along(Offset from, Offset to, double bulge) {
    const d = 0.001;
    final p = swept(from);
    final slope =
        (_sweep(from.dx + d, climb) - _sweep(from.dx - d, climb)) / (2 * d);
    final run = (to.dx - from.dx) / 3;
    final rise = (to.dy - from.dy) / 3;
    return OVertex(p.dx + run, p.dy + run * slope + rise + bulge);
  }

  final last = ends.length - 1;
  BezierOVertex vertex(int i, {required bool upper}) {
    Offset at(int i) => upper ? ends[i].top : ends[i].bottom;
    final side = upper ? -1 : 1;
    final p = swept(at(i));
    final inward = along(at(i), upper ? ends[i].bottom : ends[i].top, 0);
    return BezierOVertex(
      p.dx,
      p.dy,
      north: upper ? null : inward,
      south: upper ? inward : null,
      west: i > 0 ? along(at(i), at(i - 1), side * ends[i - 1].bulge) : null,
      east: i < last ? along(at(i), at(i + 1), side * ends[i].bulge) : null,
    );
  }

  return OMeshRect(
    width: ends.length,
    height: 2,
    colorSpace: OMeshColorSpace.linear,
    vertices: [
      for (final upper in const [true, false])
        for (var i = 0; i <= last; i++) vertex(i, upper: upper),
    ],
    colors: [
      for (final end in ends) end.upper,
      for (final end in ends) end.lower,
    ],
  );
}

/// The top and the bottom of the brushing, past those of the picture.
const _top = -0.40;
const _bottom = 1.45;

/// How many patches one layer of the weave has from side to side. More
/// patches make shorter dashes.
const _waves = 2;

/// How many strips the weave is cut into, one below the other. More strips
/// make thinner dashes.
const _strips = 3;

/// How far the sides of the weave lean, which staggers the ends of the dashes.
const _slant = 0.5;

/// The brushed plate: three layers of dashes over one another, each made of
/// patches that turn from pale to dark and back along the brushing. Scatter
/// picks a shade for each dash. The layers are a third of a turn apart and
/// equally strong, so the shades even out and only the dashes stay.
List<_End> _weave(double depth) {
  final dark = mix(_pale, black, _strength * depth);
  const step = (1.06 + _slant) / (_waves - 4 / 3);
  final ends = <_End>[];
  for (var layer = 0; layer < 3; layer++) {
    for (var strip = 0; strip < _strips; strip++) {
      for (var i = 0; i <= _waves; i++) {
        final column = (layer * _strips + strip).isEven ? i : _waves - i;
        final x = -0.03 - _slant + step * (column + 2 * layer / 3 - 4 / 3);
        Offset at(double t) =>
            Offset(x + _slant * (1 - t), lerpD(_top, _bottom, t));
        ends.add(
          _End(
            at(strip / _strips),
            at((strip + 1) / _strips),
            fade(column.isEven ? _pale : dark, 1 / (3 - layer)),
          ),
        );
      }
    }
  }
  return ends;
}

/// How many lines cross the picture under the shade.
const _lines = 167;

/// The upright end of a line at [at], [width] thick. A mark across the
/// picture keeps that thickness from side to side.
_End _lineEnd(
  Offset at,
  double width,
  Color upper, [
  Color? lower,
  double bulge = 0,
]) {
  final half = Offset(0, width / 2);
  return _End(at - half, at + half, upper, lower, bulge);
}

/// The lines from [first] on, one patch each, that cross the whole picture to
/// the right and back in turn. Each is bright along the upper side and dark
/// along the lower one, and its strength runs from that of one end to that of
/// the other. The ends lie outside the picture. The left ones are thicker and
/// weaker, which keeps the lines whole where they run level.
List<_End> _crossings(int first, int count, double depth, double climb) {
  final spare = 0.01 + 0.33 * climb;
  final ends = <_End>[];
  for (var i = first; i <= first + count; i++) {
    double pick(int slot) => hash(20 + slot, i);
    final y = lerpD(-spare, 1 + spare, (i + 0.7 * (pick(0) - 0.5)) / _lines);
    final x = i.isEven ? -0.30 - 0.35 * pick(1) : 1.20 + 0.35 * pick(1);
    // Most lines are faint and a few are strong.
    final strong = math.pow(pick(2), 3).toDouble();
    final force = i.isEven ? 0.7 * depth : depth;
    ends.add(
      _lineEnd(
        Offset(x, y),
        (i.isEven ? 0.0030 : 0.0024) + 0.0016 * strong,
        fade(_pale, (0.42 + 0.58 * pick(4) * pick(4)) * force),
        fade(_ink, (0.48 + 0.47 * strong) * force),
      ),
    );
  }
  return ends;
}

/// A clear point far to the left of the picture. The patches to it and from it
/// draw nothing inside the picture.
const _hidden = _End(Offset(-1.5, 0.5), Offset(-1.5, 0.5), C(0x00000000));

/// The slope of the brush marks when the sweep is as it starts out.
const _climb = 0.43;

/// Hairlines that go back and forth between the tips of each group, a tip
/// being a place on the brushing and a light. They are thinnest at both ends
/// and widest between. Clear tips take the way from one group to the next.
List<_End> _hairs(List<List<(Offset, double)>> groups) {
  _End tip(Offset at, double light) =>
      _lineEnd(at, 0.0008, fade(_pale, light), null, 0.0009);
  return [
    for (final tips in groups) ...[
      tip(tips.first.$1, 0),
      for (final (at, light) in tips) tip(at, light),
      tip(tips.last.$1, 0),
    ],
  ];
}

/// Hairlines that run from the middle to the right and fade out in the black
/// there at different lengths.
List<(Offset, double)> _fading(double depth) => [
      for (var i = 0; i <= 11; i++)
        () {
          double pick(int slot) => hash(50 + slot, i);
          return (
            Offset(
              i.isEven ? 0.10 + 0.35 * pick(1) : 0.93 + 0.16 * pick(1),
              0.07 + 0.50 * (i + 0.4 * (pick(0) - 0.5)) / 11,
            ),
            i.isEven ? 0.14 * depth : 0.0,
          );
        }(),
    ];

/// Hairlines that start in the dark below the fold and run into the light at
/// the right.
List<(Offset, double)> _rising(double depth) => [
      for (var i = 0; i <= 37; i++)
        () {
          double pick(int slot) => hash(70 + slot, i);
          final y = 0.70 + 0.46 * (i + 0.9 * (pick(0) - 0.5)) / 37;
          return (
            Offset(
              i.isEven ? 0.06 + 0.5 * y + 0.2 * pick(1) : 1.08 + 0.2 * pick(1),
              y,
            ),
            (i.isEven ? 0.02 : 0.22) * depth,
          );
        }(),
    ];

/// Where the short hairlines gather, how many there are at each place and how
/// strong they are.
const _spots = [
  (Offset(0.54, 0.495), 3, 0.35),
  (Offset(0.70, 0.565), 6, 0.35),
  (Offset(0.98, 0.81), 8, 0.4),
];

/// Short hairlines on the brightest places of the light, one below the other.
List<List<(Offset, double)>> _sheen(double depth, double climb) => [
      for (final (n, (spot, count, light)) in _spots.indexed)
        [
          for (var i = 0; i <= count; i++)
            () {
              double pick(int slot) => hash(90 + slot, 20 * n + i);
              final side = i.isEven ? -1 : 1;
              return (
                Offset(
                  spot.dx + side * (0.03 + 0.08 * pick(1)),
                  spot.dy -
                      _sweep(spot.dx, climb) +
                      0.011 * (i - count / 2 + 0.8 * (pick(0) - 0.5)),
                ),
                light * (0.7 + 0.3 * pick(2)) * depth,
              );
            }(),
        ],
    ];

final GalleryEntry brushedSteelEntry = stillLayers(
  'Brushed Steel',
  'Scatter breaks wide patches into fine dashes, some 160 one-patch lines '
      'cross them under a film of shade, and thin lines of light lie on top.',
  (k) {
    final [depth, sweep] = k;
    final climb = _climb * sweep;
    // How many patches a full mesh holds in a row. The first mesh takes the
    // weave and the lines that do not fill a whole one.
    const run = 39;
    const full = _lines ~/ run;
    const rest = _lines % run;
    return [
      _brush(
        [..._crossings(0, rest, depth, climb), _hidden, ..._weave(depth)],
        climb,
      ),
      for (var i = 0; i < full; i++)
        _brush(_crossings(rest + i * run, run, depth, climb), climb),
      _shade(depth),
      _brush(_hairs([_rising(depth)]), climb),
      _brush(_hairs([_fading(depth), ..._sheen(depth, climb)]), climb),
    ];
  },
  tessellation: 30,
  knobs: const [
    Knob('Brushing', 1, min: 0.75, max: 1.15),
    Knob('Sweep', 1, min: 0.5, max: 1.5),
  ],
);
