import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;

/// The top of the fold: a smooth curve through a few points, each with a
/// slope, from the soft flank on the left, over a broad crest, and down the
/// ridge to the right edge.
class _Outline {
  /// [fall] stretches everything right of the crest downwards.
  _Outline(double fall)
      : _knots = [
          for (final (x, y, slope) in _shape)
            if (x <= crest)
              (x, y, slope)
            else
              (x, _top + (y - _top) * fall, slope * fall),
        ];

  /// Where the crest is, across the picture.
  static const crest = 0.46;
  static const _top = 0.52;

  /// Each point is an x, a height and a slope: the flank rises gently, the
  /// crest is broad and flat, the ridge falls away from it, levels out, and
  /// rolls over at the right edge.
  static const List<(double, double, double)> _shape = [
    (-0.1, 0.8, -0.6),
    (0.2, 0.605, -0.6),
    (crest, _top, 0.0),
    (0.68, 0.561, 0.22),
    (0.88, 0.594, 0.11),
    (1.1, 0.645, 0.36),
  ];

  final List<(double, double, double)> _knots;

  /// The height of the outline at [x].
  double y(double x) {
    var i = 0;
    while (i < _knots.length - 2 && x > _knots[i + 1].$1) {
      i++;
    }
    final (x0, y0, m0) = _knots[i];
    final (x1, y1, m1) = _knots[i + 1];
    final h = x1 - x0;
    final t = (x - x0) / h;
    final t2 = t * t;
    final t3 = t2 * t;
    return (2 * t3 - 3 * t2 + 1) * y0 +
        (t3 - 2 * t2 + t) * h * m0 +
        (3 * t2 - 2 * t3) * y1 +
        (t3 - t2) * h * m1;
  }
}

/// Distance on screen, in picture heights; [wide] stretches it sideways and
/// [low] squeezes it below [o].
double _dist(
  double x,
  double y,
  Offset o, [
  double wide = 1,
  double low = 1,
]) {
  final dx = (x - o.dx) * _aspect / wide;
  final dy = (y - o.dy) * (y > o.dy ? low : 1);
  return math.sqrt(dx * dx + dy * dy);
}

/// Walks through [stops], each a place and a colour, as [t] grows.
Color _stops(List<(double, Color)> stops, double t) {
  if (t <= stops.first.$1) return stops.first.$2;
  for (var i = 1; i < stops.length; i++) {
    final (at, color) = stops[i];
    if (t <= at) {
      final (from, previous) = stops[i - 1];
      return mix(previous, color, (t - from) / (at - from));
    }
  }
  return stops.last.$2;
}

/// How far right [x] is, from 0 at the crest's right shoulder to 1 near
/// the right edge.
double _far(double x) => smooth((x - 0.5) / 0.45);

/// How wide the light spilling past the ridge is at [x].
double _width(double spill, double x) => spill * (0.028 + 0.132 * _far(x));

/// The light spilling past the ridge at [x], [k] of its widths above it: a
/// wedge that starts as an amber line over the crest and turns paler to
/// the right, white at the ridge and salmon at its fringe. Its colours are
/// all light ones, so it never dims the glow.
Color _spill(double x, double k) {
  final s = math.exp(-k * k / 2) * smooth((x - 0.4) / 0.18);
  final pale = smooth((x - 0.5) / 0.28);
  final tint = [
    for (final (near, away) in const [
      (C(0xffff9a14), C(0xffcc6450)),
      (C(0xffffa41c), C(0xffe49c88)),
      (C(0xffffac28), C(0xffecc4b8)),
      (C(0xffffb434), C(0xfff4e8e6)),
    ])
      mix(near, away, pale),
  ];
  return fade(ramp(tint, s), smooth(s * 1.5));
}

/// The light behind the fold at ([x], [y]).
Color _light(_Outline outline, double x, double y) {
  // A wide glow around the crest, from amber out through orange to red.
  final r = _dist(x, y, const Offset(0.47, 0.49), x < 0.47 ? 1.2 : 1.35, 1.5);
  var c = _stops(
    const [
      (0.0, C(0xffffac30)),
      (0.07, C(0xffff8e04)),
      (0.106, C(0xffff7d02)),
      (0.15, C(0xffff6602)),
      (0.194, C(0xffff4a01)),
      (0.24, C(0xfff72201)),
      (0.31, C(0xffce0203)),
      (0.38, C(0xffb00103)),
      (0.49, C(0xff970103)),
      (0.65, C(0xff800106)),
    ],
    r,
  );
  // Wine over the top right.
  final dusk = smooth((x * 0.8 + (0.4 - y) * 0.9 - 0.35) / 0.72);
  c = mix(c, const C(0xff40000f), dusk * smooth((r - 0.12) / 0.35));
  // The lit flank of the fold, orange down the left side.
  final side = bell(_dist(x, y, const Offset(-0.05, 0.67), 1.5), 0.19);
  c = mix(c, const C(0xffff6a00), side);
  // The overexposed core, blooming to the right of the crest.
  final core = _dist(x, y, const Offset(0.52, 0.5), x < 0.52 ? 1.2 : 2.2, 1.6);
  c = mix(c, const C(0xffffa218), bell(core, 0.08));
  c = mix(c, const C(0xffffba2c), bell(core, 0.05));
  // Above the ridge on the right, where the spilt light meets the wine, a
  // dusty rose haze, so the fade goes through rose instead of grey.
  final above = outline.y(x) - y;
  final dark = smooth((r - 0.15) / 0.15);
  final haze = bell(above, _width(1, x) * 1.4) * dark * _far(x);
  return mix(c, const C(0xffc06050), haze * 0.85);
}

/// The near side of the fold at ([x], [y]): orange where the light still
/// reaches it, then across a slanted line through red into maroon, with a
/// lit lip just under the edge.
Color _face(_Outline outline, double x, double y) {
  // Where the light turns away, sloping down to the left.
  final turn = 0.35 - 1.1 * (y - 0.65);
  final t = (x - turn) / (1 + 0.8 * math.max(0, y - 0.65));
  final c = _stops(
    const [
      (-0.25, C(0xffff6400)),
      (-0.15, C(0xffff5c00)),
      (-0.07, C(0xffff4200)),
      (0.0, C(0xfff82600)),
      (0.1, C(0xffd00402)),
      (0.2, C(0xffa50202)),
      (0.3, C(0xff7e0005)),
      (0.4, C(0xff600009)),
      (0.5, C(0xff4a000d)),
      (0.65, C(0xff3c0011)),
    ],
    t,
  );
  final below = math.max(y - outline.y(x), 0);
  final lip = mix(
    const C(0xffff3400),
    const C(0xffc00a05),
    smooth((x - _Outline.crest) / 0.3),
  );
  return mix(
    c,
    lip,
    0.85 * math.exp(-below / 0.04) * smooth((x - 0.3) / 0.15),
  );
}

/// How far the fold's edge spreads, from clear to solid, at [x]: a hair on
/// the ridge, widening over the crest and further down the flank.
double _edge(double x) {
  final t = 0.6 - x;
  return 0.004 +
      0.14 * (math.sqrt(t * t + 0.0009) + t) +
      0.1 * smooth((0.4 - x) / 0.4);
}

final GalleryEntry redFoldEntry = stillLayers(
  'Backlit',
  'Light behind one fold. The fold is a mesh on top whose first rows sit a '
      'hair apart along the ridge and drift apart over the crest, so its '
      'edge goes from crisp to soft.',
  (k) {
    final outline = _Outline(0.85 + 0.65 * k[0]);
    final spill = 0.82 + 0.36 * k[1];
    Color light(double x, double y) => _light(outline, x, y);

    // The light: level rows, except near the ridge, which they follow.
    double guide(double x) => outline.y(math.max(x, _Outline.crest));
    Edge level(double y) => Edge((x) => y, (x) => light(x, y));
    Edge guided(double o) =>
        Edge((x) => guide(x) + o, (x) => light(x, guide(x) + o));
    const offsets = [-0.32, -0.22, -0.15, -0.1, -0.06, -0.025, 0.03, 0.1];
    final back = bands(
      [
        for (final y in const [-0.05, 0.1]) level(y),
        for (final o in offsets) guided(o),
        for (final y in const [0.86, 0.95, 1.05]) level(y),
      ],
      xs: const [
        -0.05,
        0.05,
        0.14,
        0.22,
        0.3,
        0.37,
        0.44,
        0.51,
        0.58,
        0.65,
        0.72,
        0.79,
        0.86,
        0.93,
        1.05,
      ],
      smoothColors: false,
    );

    // The spill: rows follow the ridge, spaced by the spill's width, so the
    // wedge widens to the right without leaving its rows. The lowest row,
    // tucked under the fold, is clear.
    const ks = [-0.6, 0.0, 0.35, 0.75, 1.2, 1.7, 2.3, 3.0, 3.8];
    final wedge = bands(
      [
        for (final k in ks)
          Edge(
            (x) => outline.y(x) - k * _width(spill, x),
            (x) => k < 0 ? fade(_spill(x, 0), 0) : _spill(x, k),
          ),
      ],
      xs: const [0.4, 0.47, 0.54, 0.61, 0.68, 0.75, 0.82, 0.89, 0.96, 1.05],
      smoothColors: false,
      space: OMeshColorSpace.linear,
    );

    // The fold: rows are the outline moved down. The first four step from
    // clear to solid across the edge, centred on the outline; the rest
    // share out what is left down to the bottom.
    const step = [(-0.52, 0.0), (-0.17, 0.26), (0.17, 0.74), (0.52, 1.0)];
    const face = [0.033, 0.087, 0.185, 0.33, 0.54, 0.77, 1.0];
    double top(double x) => outline.y(x) + _edge(x) * step.last.$1;
    double depth(int row, double x) => row < step.length
        ? outline.y(x) + _edge(x) * step[row].$1
        : lerpD(top(x), 1.06, face[row - step.length]);

    final fold = bands(
      [
        for (var row = 0; row < step.length + face.length; row++)
          Edge(
            (x) => depth(row, x),
            (x) {
              final c = _face(outline, x, depth(row, x));
              return row < step.length ? fade(c, step[row].$2) : c;
            },
          ),
      ],
      xs: const [
        -0.05,
        0.05,
        0.14,
        0.22,
        0.29,
        0.35,
        0.4,
        0.44,
        0.48,
        0.52,
        0.56,
        0.6,
        0.65,
        0.71,
        0.78,
        0.86,
        0.94,
        1.05,
      ],
      smoothColors: false,
      space: OMeshColorSpace.linear,
    );

    return [back, wedge, fold];
  },
  knobs: const [Knob('Slope', 0.3), Knob('Spill', 0.5)],
  aspect: _aspect,
);
