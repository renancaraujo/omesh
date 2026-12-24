import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const _bgTop = C(0xff1a1108);
const _bgMid = C(0xff1c0c06);
const _bgLow = C(0xff110804);

const _hot = C(0xfffffcf2);
const _cream = C(0xfffff2b0);
const _gold = C(0xffffc436);
const _amber = C(0xffff9a22);
const _orange = C(0xffff6a14);
const _red = C(0xffe82a10);
const _crimson = C(0xffd41430);
const _rose = C(0xffff3a40);
const _peach = C(0xffff8a6a);
const _magenta = C(0xffff3a9a);
const _violet = C(0xff9a2ad8);
const _lime = C(0xffd8f048);

/// Light as it gets stronger: brown, red, orange, amber, gold, yellow,
/// white.
const List<Color> _fire = [
  C(0xff2e0e04),
  C(0xff7a2604),
  C(0xffd03a0a),
  _orange,
  _amber,
  _gold,
  C(0xffffec64),
  _hot,
];

/// The light the bunch throws on the ground, from its rim to its middle:
/// red-brown to orange, never paler, so it glows instead of going muddy.
const _embers = [
  C(0xff4a1606),
  C(0xff8a2a06),
  C(0xffc8460a),
  C(0xfff07012),
  C(0xffff8a1a),
];

/// The same light below the white streak, redder.
const _coals = [
  C(0xff4a1004),
  C(0xff8a1c04),
  C(0xffc83008),
  C(0xffee4a10),
  C(0xffff6418),
];

/// The haze as it gets stronger: orange at its rim, yellow, and pale only
/// at its heart.
const List<Color> _bloom = [
  _orange,
  _amber,
  C(0xffffd030),
  C(0xffffe85a),
  C(0xfffff4c0),
];

/// Where the light comes from: just past the left edge.
const _source = -0.05;

/// Everything off screen sits at least this far past an edge.
const _margin = 0.1;

Color _base(double y) => y < 0.5
    ? mix(_bgTop, _bgMid, smooth((y - 0.15) / 0.35))
    : mix(_bgMid, _bgLow, smooth((y - 0.5) / 0.35));

/// Moves a height away from the middle as Spread grows.
double _y(double y, double spread) => 0.5 + (y - 0.5) * spread;

/// The height the haze is centred on.
const _core = 0.46;

/// How overexposed the light is at a point: most at the source, at the
/// height of the haze, and much longer than it is tall.
double _heat(double x, double y, List<double> k) =>
    math.exp(-math.max(0, x - _source) / (0.4 * k[1])) *
    bell(y - _y(_core, k[0]), 0.07 * k[0]);

/// 0 at the source, easing to 1 at [over] to its right. Moving streaks fade
/// in by it, so none of them pokes in at the left edge as a bright stub.
double _emerge(double x, double over) => smooth((x - _source) / over);

/// How far something [length] long slides in one lap: across the picture
/// and out of sight past both edges.
double _travel(double length) => 1 + 2 * _margin + length;

/// The left end, at [t], of something [length] long that slides right at
/// [speed] from [start]. It goes round once it is out of sight on the
/// right, and comes back out of sight on the left.
double _lap(double start, double length, double speed, double t) =>
    (start + length + _margin + speed * t) % _travel(length) - length - _margin;

/// One row of the ground: its height, how bright it is at the source, and
/// how far right its light carries.
typedef _Row = (double y, double power, double reach);

/// The ground: brown-black, glowing orange around the bunch, most near the
/// source, so the gaps between streaks are lit instead of dark. Each row
/// carries its light its own way, so the glow is banded like the streaks.
OMeshRect _ground(List<double> k) {
  const rows = <_Row>[
    (-0.05, 0, 1),
    (0.16, 0.12, 0.6),
    (0.25, 0.68, 0.8),
    (0.33, 0.42, 0.55),
    (0.42, 0.82, 0.95),
    (0.5, 0.88, 0.75),
    (0.58, 0.72, 1.05),
    (0.66, 0.55, 0.55),
    (0.78, 0.3, 0.6),
    (1.05, 0, 1),
  ];
  return bands(
    [
      for (final (r, (y, power, reach)) in rows.indexed)
        Edge(
          // The first and last rows stay put, past the edges.
          (_) => r == 0 || r == rows.length - 1 ? y : _y(y, k[0]),
          (x) {
            final glow = power * (1 - smooth(x / (reach * k[1])));
            return mix(
              ramp([_base(y), ..._embers], glow),
              ramp([_base(y), ..._coals], glow),
              smooth((y - 0.5) / 0.16),
            );
          },
        ),
    ],
    xs: const [-0.05, 0.22, 0.55, 1.05],
    smoothColors: false,
  );
}

/// The overexposed core: a glow over the ground that is near white at the
/// source and fades out to orange before the middle, narrowing as it goes.
/// Its rows are level, and the middle one reaches furthest, so it ends in
/// a point like a streak instead of a round blob.
OMeshRect _haze(List<double> k) {
  // Its rows, top to bottom: how far out each sits, as a share of the
  // half-height, how bright it is, and how far right it reaches.
  const rows = [
    (-1.0, 0.0, 0.6),
    (-0.45, 0.75, 0.75),
    (0.0, 1.0, 1.0),
    (0.45, 0.75, 0.85),
    (1.0, 0.0, 0.6),
  ];
  // Its columns: where each sits, as a share of the row, and how bright
  // it is.
  const us = [0.0, 0.3, 0.6, 1.0];
  const along = [1.0, 0.85, 0.42, 0.0];

  return surface(
    cols: us.length,
    rows: rows.length,
    us: us,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (row, u) {
      final (dy, _, reach) = rows[row];
      return Offset(
        lerpD(-_margin, 0.66 * reach * k[1], u),
        _y(_core, k[0]) + dy * 0.12 * k[0] * (1 - 0.4 * u),
      );
    },
    color: (row, col, u) {
      final p = rows[row].$2 * along[col];
      return fade(ramp(_bloom, p), 1.3 * p);
    },
  );
}

/// A streak that starts off screen on the left and runs out of light at
/// [end]: a bright middle row [power] strong at the source, between two
/// clear rows [width] away. With a [glow], those rows are half as bright
/// instead, and clear rows [glow] below and [above] times that above make
/// a soft stripe around a hairline. A [tint] takes over its colour away
/// from the source.
class _Ray {
  const _Ray({
    required this.y,
    required this.width,
    required this.end,
    required this.power,
    this.glow = 0,
    this.above = 1,
    this.tint,
  });

  final double y;
  final double width;
  final double end;
  final double power;
  final double glow;
  final double above;
  final Color? tint;

  /// Its rows, top to bottom: how far from the middle each sits, and how
  /// bright it is.
  List<(double, double)> get rows => glow > 0
      ? [
          (-glow * above, 0),
          (-width, 0.45),
          (0, 1),
          (width, 0.45),
          (glow, 0),
        ]
      : [(-width, 0), (0, 1), (width, 0)];
}

/// Rays drawn as one mesh, and how their light falls off along them: at
/// each of [us], a share of its length, a ray is [alpha] opaque and
/// [bright] times its power.
class _Bunch {
  const _Bunch({
    required this.rays,
    required this.us,
    required this.alpha,
    required this.bright,
  });

  final List<_Ray> rays;
  final List<double> us;
  final List<double> alpha;
  final List<double> bright;
}

/// The rays in the middle of the bunch, and the long lines through it.
const _middle = _Bunch(
  us: [0, 0.38, 1],
  alpha: [1, 0.75, 0],
  bright: [1, 0.75, 0.4],
  rays: [
    _Ray(y: 0.262, width: 0.03, end: 0.78, power: 0.74),
    _Ray(y: 0.292, width: 0.005, end: 1, power: 0.7, tint: _red),
    _Ray(y: 0.392, width: 0.008, end: 1.35, power: 0.74, tint: _red),
    _Ray(y: 0.43, width: 0.003, end: 0.72, power: 0.9, glow: 0.028),
    _Ray(y: 0.466, width: 0.003, end: 1.2, power: 0.95, glow: 0.018),
    _Ray(y: 0.507, width: 0.003, end: 0.66, power: 0.9, glow: 0.024),
  ],
);

/// The lines at the top and the red rays at the bottom.
const _edges = _Bunch(
  us: [0, 0.45, 1],
  alpha: [1, 0.55, 0],
  bright: [1, 0.75, 0.45],
  rays: [
    _Ray(y: 0.208, width: 0.0026, end: 1.15, power: 0.84),
    _Ray(y: 0.243, width: 0.009, end: 1.65, power: 0.88),
    _Ray(y: 0.628, width: 0.03, end: 0.62, power: 0.62),
    _Ray(y: 0.668, width: 0.005, end: 0.95, power: 0.56, tint: _red),
    _Ray(y: 0.77, width: 0.026, end: 0.5, power: 0.48, tint: _crimson),
  ],
);

/// The second hue: faint in the bunch, where it would only muddy the
/// orange, and violet out to the right edge.
const _dusk = _Bunch(
  us: [0, 0.35, 0.6, 1],
  alpha: [0, 0.08, 0.7, 0],
  bright: [0.8, 0.7, 0.6, 0.5],
  rays: [
    _Ray(
      y: 0.612,
      width: 0.01,
      end: 1.6,
      power: 0.5,
      glow: 0.07,
      above: 0.4,
      tint: _violet,
    ),
  ],
);

/// A [_Bunch] as one mesh. Along a ray the light dims through the fire
/// colours toward its end, and its rows close in a little; the end of each
/// ray slowly comes and goes.
///
/// Colours blend linearly, not with the usual smoothstep, so a ray has a
/// peaked cross-section like a real streak instead of a flat top. The rows
/// at the top and bottom of every ray must stay clear: the patch that
/// bridges one ray to the next may overlap or fold.
OMeshRect _bunch(double t, List<double> k, _Bunch bunch) {
  final rows = [
    for (final ray in bunch.rays)
      for (final (dy, strength) in ray.rows) (ray, dy, strength),
  ];
  double x(_Ray ray, double u) {
    final end = ray.end * k[1] * (1 + 0.08 * math.sin(t * 0.35 + ray.y * 40));
    return -_margin + u * (end + _margin);
  }

  return surface(
    cols: bunch.us.length,
    rows: rows.length,
    us: bunch.us,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (row, u) {
      final (ray, dy, _) = rows[row];
      return Offset(x(ray, u), _y(ray.y, k[0]) + dy * (1 - 0.35 * u));
    },
    color: (row, col, u) {
      final (ray, _, strength) = rows[row];
      final px = x(ray, u);
      final heat = _heat(px, _y(ray.y, k[0]), k);
      var lit = ramp(_fire, bunch.bright[col] * ray.power + 0.45 * heat);
      // A hairline stays whiter than its glow, so it shows in the haze.
      if (ray.glow > 0 && strength == 1) lit = mix(lit, _hot, 0.5 + heat);
      final tint = ray.tint;
      if (tint != null) lit = mix(lit, tint, _emerge(px, 0.8) * (1 - heat));
      return fade(lit, bunch.alpha[col] * strength);
    },
  );
}

/// A streak sliding right: a long tail that gathers into a bright head
/// with a short end. Near the source it is [near] in colour, and [color]
/// further out. With a [glow], a dim stripe runs either side of it.
class _Streak {
  const _Streak({
    required this.y,
    required this.length,
    required this.speed,
    required this.start,
    required this.color,
    required this.width,
    this.power = 1,
    this.glow = 0,
    this.near = _amber,
  });

  final double y;
  final double length;
  final double speed;
  final double start;
  final Color color;
  final double width;
  final double power;
  final double glow;
  final Color near;

  /// Its rows, top to bottom: how many widths out each sits, and how bright
  /// it is.
  List<(double, double)> get rows => glow > 0
      ? [(-glow / width, 0), (-1, 0.35), (0, 1), (1, 0.35), (glow / width, 0)]
      : const [(-1, 0), (0, 1), (1, 0)];

  double left(double t) => _lap(start, length, speed, t);
}

/// Broad dim smears under the bright lines, drifting slowly.
const _smears = [
  _Streak(
    y: 0.3,
    length: 1.6,
    speed: 0.016,
    start: 0.4,
    color: _orange,
    width: 0.026,
    power: 0.3,
  ),
  _Streak(
    y: 0.482,
    length: 1.8,
    speed: 0.012,
    start: 1.5,
    color: C(0xffe86018),
    width: 0.032,
    power: 0.32,
  ),
  _Streak(
    y: 0.655,
    length: 1.5,
    speed: 0.02,
    start: 2.2,
    color: _red,
    width: 0.026,
    power: 0.3,
    near: _orange,
  ),
];

/// Thin lines sliding over the bunch, the thinnest the fastest. They are
/// paler than the light around them near the source, so they show on it.
const _lines = [
  _Streak(
    y: 0.278,
    length: 1,
    speed: 0.06,
    start: 0.2,
    color: _lime,
    width: 0.0016,
    glow: 0.01,
  ),
  _Streak(
    y: 0.35,
    length: 0.7,
    speed: 0.13,
    start: 0.9,
    color: _gold,
    width: 0.0028,
    near: _cream,
  ),
  _Streak(
    y: 0.415,
    length: 0.85,
    speed: 0.11,
    start: 0.2,
    color: _hot,
    width: 0.002,
  ),
  _Streak(
    y: 0.488,
    length: 0.6,
    speed: 0.15,
    start: 1.4,
    color: _gold,
    width: 0.0026,
    near: _cream,
  ),
  _Streak(
    y: 0.586,
    length: 0.75,
    speed: 0.08,
    start: 2,
    color: _magenta,
    width: 0.003,
    power: 0.6,
    near: _peach,
  ),
  _Streak(
    y: 0.705,
    length: 0.8,
    speed: 0.12,
    start: 1,
    color: _amber,
    width: 0.0028,
    near: _cream,
  ),
  _Streak(
    y: 0.752,
    length: 1.5,
    speed: 0.04,
    start: 2,
    color: _violet,
    width: 0.009,
    power: 0.45,
    near: _crimson,
  ),
];

/// [streaks] as one mesh; with [taper], each thins toward its tail. The
/// rows at the top and bottom of every streak must stay clear: the patch
/// that bridges one streak to the next may overlap or fold.
OMeshRect _slide(
  double t,
  List<double> k,
  List<_Streak> streaks, {
  bool taper = true,
}) {
  const us = [0.0, 0.75, 1.0];
  const along = [0.0, 1.0, 0.0];
  // How thick a streak is along its length, as a share of its width.
  double thick(double u) => !taper
      ? 1
      : u < 0.75
          ? lerpD(0.3, 1, u / 0.75)
          : lerpD(1, 0.5, (u - 0.75) / 0.25);
  final rows = [
    for (final s in streaks)
      for (final (offset, strength) in s.rows) (s, offset, strength),
  ];

  return surface(
    cols: us.length,
    rows: rows.length,
    us: us,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (row, u) {
      final (s, offset, _) = rows[row];
      return Offset(
        s.left(t) + u * s.length,
        _y(s.y, k[0]) + offset * s.width * thick(u),
      );
    },
    color: (row, col, u) {
      final (s, offset, strength) = rows[row];
      final px = s.left(t) + u * s.length;
      final heat = _heat(px, _y(s.y, k[0]), k);
      final own = mix(s.near, s.color, smooth((px - 0.1) / 0.5));
      // Inside the haze a streak shows at once, whitened by it.
      final a = along[col] * s.power * math.max(_emerge(px, 0.4), 2 * heat);
      if (offset == 0) return fade(mix(own, _hot, heat), a);
      return fade(own, a * strength);
    },
  );
}

/// The white-hot streak: a flat white core in a red glow, wider below than
/// above, with a tail that dims through red. Two take turns on the same
/// row, half a lap apart, so one is in view while the other goes round.
/// The rows at the top and bottom of each stay clear, since the patch
/// between the two may fold.
OMeshRect _heroes(double t, List<double> k) {
  const y = 0.545;
  // No longer than half a lap, so the two never overlap.
  const length = 1.15;
  const speed = 0.03;
  final half = _travel(length) / 2;
  // Its rows, top to bottom: how far from the middle each sits, and how
  // bright it is.
  const rows = [
    (-0.016, 0.0),
    (-0.0035, 1.0),
    (0.0035, 1.0),
    (0.014, 0.6),
    (0.04, 0.0),
  ];
  // A long soft tail that gathers into a bright head; the core is white
  // only where it is bright, so its tail never fades through grey.
  const us = [0.0, 0.32, 0.84, 1.0];
  const envelope = [0.0, 0.4, 1.0, 0.0];
  const core = [_red, C(0xffff5a3a), _hot, _hot];

  // At the start one runs from the left edge out past the right one.
  double left(int hero) => _lap(2.33 + hero * half, length, speed, t);

  return surface(
    cols: us.length,
    rows: rows.length * 2,
    us: us,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (row, u) => Offset(
      left(row ~/ rows.length) + u * length,
      _y(y, k[0]) + rows[row % rows.length].$1,
    ),
    color: (row, col, u) {
      final px = left(row ~/ rows.length) + u * length;
      final heat = _heat(px, _y(y, k[0]), k);
      final strength = rows[row % rows.length].$2;
      final a = envelope[col] * strength * _emerge(px, 0.35);
      if (strength < 1) return fade(mix(_rose, _gold, heat), a);
      return fade(mix(core[col], _gold, heat), a);
    },
  );
}

final GalleryEntry streaksEntry = animatedLayers(
  'Slipstream',
  'Fixed streaks run from off the left edge over a level haze that is '
      'near white there, each a bright row between two clear ones that '
      'cools toward red as it fades; thin lines slide right across them, '
      'faster than the broad smears below. The white streak is a flat core '
      'in a red glow, relayed by two copies half a lap apart.',
  (t, k) => [
    _ground(k),
    _haze(k),
    _slide(t, k, _smears, taper: false),
    _bunch(t, k, _middle),
    _bunch(t, k, _edges),
    _bunch(t, k, _dusk),
    _slide(t, k, _lines),
    _heroes(t, k),
  ],
  knobs: const [
    Knob('Spread', 1, min: 0.85, max: 1.1),
    Knob('Reach', 1, min: 0.7, max: 1.2),
  ],
  tessellation: 4,
);
