import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 4 / 5;

/// Where the rays of the fan meet: on the middle line, a little below the
/// top edge, so the point shows in the square crop too.
const _apex = 0.115;

/// The line the needle stands on.
const _line = 0.72;

/// Walks through [stops], each a place and a color, to the color at [x].
C _along(List<(double, C)> stops, double x) {
  for (var i = 1; i < stops.length; i++) {
    final (x1, c1) = stops[i];
    if (x <= x1) {
      final (x0, c0) = stops[i - 1];
      return mix(c0, c1, (x - x0) / (x1 - x0));
    }
  }
  return stops.last.$2;
}

/// [_along], with its corners rounded off over [blur] to either side.
C _soft(List<(double, C)> stops, double x, double blur) {
  var r = 0.0;
  var g = 0.0;
  var b = 0.0;
  for (var j = -6; j <= 6; j++) {
    final c = _along(stops, x + j * blur / 6);
    r += c.r / 13;
    g += c.g / 13;
    b += c.b / 13;
  }
  return Color.from(alpha: 1, red: r, green: g, blue: b);
}

const _gold = C(0xffffc016);
const _amber = C(0xfffea805);
const _salmon = C(0xfffd8158);
const _rose = C(0xffe56c95);
const _lavender = C(0xff7466d8);
const _electric = C(0xff0465e6);
const _cobalt = C(0xff0a50d4);

/// The fan's colors by degrees off straight down: hot in the middle, blue
/// at the sides. Mirrored at zero, so the middle is smooth.
const _fanStops = <(double, C)>[
  (-10, _amber),
  (0, _gold),
  (10, _amber),
  (23, _salmon),
  (31, _rose),
  (41, _lavender),
  (57, _electric),
  (88, _cobalt),
];

const _ember = C(0xfffe9440);

/// The fan's colors right at its point: the same, but cooler in the middle,
/// so the point does not read as a lamp and the hottest light stays round
/// the needle.
const _pointStops = <(double, C)>[
  (-10, _ember),
  (10, _ember),
  (23, _salmon),
  (31, _rose),
  (41, _lavender),
  (57, _electric),
  (88, _cobalt),
];

/// How far below the point the fan has warmed up to its full colors.
const _warmUp = 0.2;

/// The rays the fan is drawn with, by degrees off straight down, with their
/// color at the point and from [_warmUp] on: closer together where the
/// colors turn.
final _rays = <(double, C, C)>[
  for (final deg in [
    for (var d = 0; d < 60; d += 3) d,
    for (var d = 60; d <= 90; d += 10) d,
  ])
    (
      deg.toDouble(),
      _soft(_pointStops, deg.toDouble(), 4),
      _soft(_fanStops, deg.toDouble(), 4),
    ),
];

/// Rays up to this many degrees all end on one level line, which makes the
/// blend between two of them even across the picture.
const _level = 60.0;

double _tan(double deg) => math.tan(deg * math.pi / 180);

/// Half of the fan of glow, to the right ([side] 1) or the left (-1). Its
/// first row is a single point, so every column is a ray from that point
/// and a color given to a column fills a wedge; the second row is a level
/// line [_warmUp] below it, where the point's cooler colors have given way
/// to the full ones, and the third is far out of the picture. [spread]
/// stretches it sideways.
///
/// It is cut in two because a mesh takes 40 columns at most. Each half runs
/// one ray past the middle, under the other half; the halves are mirror
/// images, so where they overlap they match and no seam shows. Past level
/// one ray goes on, in the last color, up and a little over the top, so the
/// halves cover the sky above the point as well.
OMeshRect _fan(double side, double spread) {
  const far = 1.1;
  final sky = _rays.last.$3;
  final rays = [
    (-_rays[1].$1, _rays[1].$2, _rays[1].$3),
    ..._rays,
    (186.0, sky, sky),
  ];
  return grid(
    rays.length,
    3,
    straight: true,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (c, r) {
      if (r == 0) return (0.5, _apex);
      final deg = rays[c].$1;
      final a = deg * math.pi / 180;
      final length = (r == 1 ? _warmUp : far) /
          math.cos(math.min(deg.abs(), _level) * math.pi / 180);
      return (
        0.5 + side * spread * length * math.sin(a) / _aspect,
        _apex + length * math.cos(a),
      );
    },
    color: (c, r) => r == 0 ? rays[c].$2 : rays[c].$3,
  );
}

/// Night closing in on the top corners and over the point: three quarters
/// of a turn of rings around the apex, from the left over the top to the
/// right. Clear near the apex and low down; wherever the rays run level or
/// higher, one navy that deepens with distance, sooner the higher it is.
OMeshRect _dusk() {
  const night = C(0xff0a1150);
  // Degrees off straight down, from the left side up to straight up.
  const degs = <double>[45, 60, 75, 90, 135, 180];
  const radii = <double>[0, 0.15, 0.3, 0.5, 1];
  final us = [
    for (final d in degs) (d - 45) / 270,
    for (final d in degs.reversed.skip(1)) (315 - d) / 270,
  ];
  return polar(
    segments: us.length - 1,
    rings: radii.length,
    us: us,
    start: math.pi * 3 / 4,
    sweep: math.pi * 3 / 2,
    squash: _aspect,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    center: (_) => const Offset(0.5, _apex),
    radius: (ring, _) => radii[ring],
    color: (ring, _, angle) {
      final deg = turn(angle, math.pi / 2).abs() * 180 / math.pi;
      final level = smooth((deg - 50) / 38);
      final up = math.max(-math.cos(deg * math.pi / 180), 0);
      final reach = radii[ring] * (1 + up);
      final far = smooth((reach - 0.05) / 0.45);
      return fade(night, 0.7 * level * far);
    },
  );
}

/// The fan's color at a place under the needle, exactly as its mesh blends
/// it. The dusk over the fan is clear this near the middle.
C _fanAt(double x, double y, double spread) {
  final across = (x - 0.5).abs() * _aspect / spread;
  final reach = across / math.max(y - _apex, 0.001);
  var i = 1;
  while (_rays[i].$1 < _level && reach > _tan(_rays[i].$1)) {
    i++;
  }
  final from = _tan(_rays[i - 1].$1);
  final t = (reach - from) / (_tan(_rays[i].$1) - from);
  return mix(
    mix(_rays[i - 1].$2, _rays[i].$2, t),
    mix(_rays[i - 1].$3, _rays[i].$3, t),
    (y - _apex) / _warmUp,
  );
}

/// The needle's columns, from its middle out to the edge of its glow. Each
/// stands a fixed distance off the middle, which keeps a hairline open all
/// the way up, plus a share of how far the needle has swollen.
const _cols = <(double, double)>[
  (0, 0),
  (0.0012, 0),
  (0.0026, 0.01),
  (0.0032, 0.045),
  (0.0035, 0.1),
  (0.0035, 0.17),
  (0.0035, 0.25),
  (0.0035, 0.34),
  (0.0035, 0.44),
  (0.0035, 0.55),
  (0.0035, 0.67),
  (0.0035, 1),
];

/// The needle's colors across its body, column by column: a white hairline
/// in a thin lilac sheath, in a wider white one; past these, its glow.
const _body = <C>[
  C(0xfffff9ff),
  C(0xfffff5ff),
  C(0xffd99aff),
  C(0xffeebffd),
  C(0xfffcdffa),
  C(0xfffff0f5),
];

/// The color of the glow, and of the thread the needle is near its tip.
const _warm = C(0xfffff0d4);
const _thread = C(0xfffffbe6);

/// The swell up to which all of the needle widens; past it only the pale
/// outer glow does, so the white never grows into a tent.
const _full = 0.18;

/// How far off the middle the column [f] across is at the foot.
double _footOffset(double f, double swell) {
  final more = math.max(swell - _full, 0) * smooth((f - 0.3) / 0.4);
  return f * (math.min(swell, _full) + more);
}

/// How much of the column [f] across shows near the tip, where the needle
/// is a bare thread in a faint, tight glow.
double _threadShow(double f) => math.pow(1 - f, 12).toDouble();

/// How much of the column [f] across shows lower down: all of it out to
/// `solid`, then a bloom that softly falls away into a long, dim tail.
double _bodyShow(double f) {
  const solid = 0.16;
  if (f <= solid) return 1;
  final tail = math.pow((1 - f) / (1 - solid), 2);
  return 0.8 * bell(f - solid, 0.22) + 0.2 * tail;
}

/// The needle's light in column [i], [s] down it from the tip (0) to the
/// foot (1): its color, and how much of it shows over the fan. A bare
/// white thread near the tip, a lilac core and a wide bloom below.
(C, double) _light(int i, double s) {
  final f = _cols[i].$2;
  final body = smooth((s - 0.04) / 0.45);
  final color = i < _body.length ? _body[i] : _warm;
  return (
    mix(_thread, color, body),
    lerpD(_threadShow(f), _bodyShow(f), body) * smooth((s + 0.06) / 0.1),
  );
}

/// The needle: columns that leave one point and swell apart, [swell] wide
/// at the foot. Its colors are mixed over [under], the picture beneath.
OMeshRect _needle({
  required double tip,
  required double foot,
  required double swell,
  required C Function(double x, double y) under,
}) {
  // How far above the tip the columns meet, in needle heights.
  const lead = 0.1;
  // How wide the thread's own glow is.
  const glow = 0.006;
  // The needle grows like a hyperbola: hardly at all above `start`, then
  // with straight sides; `bend` is how gently it turns.
  const start = 0.15;
  const bend = 0.15;
  final norm = (1 - start) + math.sqrt((1 - start) * (1 - start) + bend * bend);
  const along = <double>[-lead, 0, 0.06, 0.15, 0.28, 0.45, 0.7, 1.03];
  final n = _cols.length - 1;

  double place(int c, double y) {
    final i = c - n;
    final (h, f) = _cols[i.abs()];
    final s = (y - tip) / (foot - tip);
    final open = smooth(s / lead + 1);
    final u = s - start;
    final grown = (u + math.sqrt(u * u + bend * bend)) / norm;
    return 0.5 + i.sign * open * (h + f * glow + _footOffset(f, swell) * grown);
  }

  return vbands(
    [
      for (var c = 0; c <= 2 * n; c++)
        Edge((y) => place(c, y), (y) {
          final (color, show) = _light((c - n).abs(), (y - tip) / (foot - tip));
          // Mixed here, and opaque wherever it is bright: see-through
          // colors speckle where the columns crowd together. Below a
          // quarter the alpha takes over, so it shows by `show` throughout.
          return fade(
            mix(under(place(c, y), y), color, math.max(show, 0.25)),
            4 * show,
          );
        }),
    ],
    ys: [for (final s in along) lerpD(tip, foot, s)],
    from: lerpD(tip, foot, along.first),
    to: lerpD(tip, foot, along.last),
    smoothColors: false,
    space: OMeshColorSpace.linear,
  );
}

/// The dark under the line, by degrees off straight down.
const _cold = <(double, C)>[
  (0, C(0xff010104)),
  (24, C(0xff020309)),
  (37, C(0xff040919)),
  (48, C(0xff0a1c58)),
  (58, C(0xff1040a8)),
  (67, C(0xff1a62dc)),
  (75, C(0xff2c80ea)),
  (81.5, C(0xff4c9cf0)),
  (86, C(0xff7ab8f4)),
  (89, C(0xff98c9f7)),
  (90, C(0xffa4d0f8)),
];

/// What the needle stands on: half a turn of rings around its foot, black
/// straight down and pale along the line, and darker the nearer the foot.
OMeshRect _floor() {
  const rays = <double>[0, 37, 48, 58, 67, 75, 81.5, 86, 89, 90];
  const radii = <double>[0, 0.025, 0.06, 0.13, 0.24, 0.9];
  final us = [
    for (final d in rays.reversed) (90 - d) / 180,
    for (final d in rays.skip(1)) (90 + d) / 180,
  ];
  return polar(
    segments: us.length - 1,
    rings: radii.length,
    us: us,
    sweep: math.pi,
    squash: _aspect,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    center: (_) => const Offset(0.5, _line),
    radius: (ring, _) => radii[ring],
    color: (ring, _, angle) {
      final deg = (angle - math.pi / 2).abs() * 180 / math.pi;
      return _soft(_cold, deg - 90 * math.exp(-radii[ring] / 0.04), 3);
    },
  );
}

/// The needle's core carried on below the line: a lilac-white hairline in
/// a narrow, dim lilac sheath, fading steadily all the way down.
OMeshRect _reflection() {
  const core = C(0xfff4e8ff);
  const lilac = C(0xffb08aff);
  // From the middle out: how far off the middle each column is at the line
  // and at the bottom, its color, and how much of it shows.
  const cols = <(double, double, C, double)>[
    (0, 0, core, 1),
    (0.0015, 0.0012, lilac, 0.55),
    (0.0045, 0.003, lilac, 0.22),
    (0.011, 0.006, lilac, 0.07),
    (0.024, 0.011, lilac, 0),
  ];
  const along = <double>[0, 0.4, 1];
  const depth = 1.04 - _line;
  final n = cols.length - 1;

  Edge column(int i) {
    final (top, bottom, color, show) = cols[i.abs()];
    return Edge(
      (y) => 0.5 + i.sign * lerpD(top, bottom, (y - _line) / depth),
      (y) {
        final d = ((y - _line) / depth).clamp(0.0, 1.0);
        return fade(color, show * (1 - d));
      },
    );
  }

  return vbands(
    [for (var i = -n; i <= n; i++) column(i)],
    ys: [for (final s in along) _line + s * depth],
    from: _line,
    to: _line + depth,
    smoothColors: false,
    space: OMeshColorSpace.linear,
  );
}

/// The line itself, by how far from the middle: white at the sides, gone
/// before it reaches the needle.
const _edge = <(double, C)>[
  (0, C(0x005fa8f0)),
  (0.05, C(0x005fa8f0)),
  (0.1, C(0x4d5fa8f0)),
  (0.18, C(0xbf86c0f5)),
  (0.27, C(0xffb4d9f9)),
  (0.38, C(0xffe0effd)),
  (0.5, C(0xffffffff)),
  (0.6, C(0xffffffff)),
];

/// The hairline on top of the floor: two level rows a hair apart.
OMeshRect _hairline() {
  final n = _edge.length - 1;
  return grid(
    2 * n + 1,
    2,
    straight: true,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (c, r) =>
        (0.5 + (c - n).sign * _edge[(c - n).abs()].$1, _line + r * 0.004),
    color: (c, r) => _edge[(c - n).abs()].$2,
  );
}

final GalleryEntry prismFanEntry = stillLayers(
  'Meridian',
  'A needle of light on a horizon, in front of a fan of glow, with its '
      'reflection below. The fan is two mirrored meshes whose top row is a '
      'single point, so their columns are rays; the needle is columns that '
      'leave its tip and swell apart; the line is two level rows a hair '
      'apart.',
  (k) => [
    _fan(-1, k[0]),
    _fan(1, k[0]),
    _dusk(),
    _needle(
      tip: _line - k[1],
      foot: _line,
      swell: k[2],
      under: (x, y) => _fanAt(x, y, k[0]),
    ),
    _floor(),
    _reflection(),
    _hairline(),
  ],
  knobs: const [
    Knob('Spread', 1, min: 0.6, max: 1.3),
    Knob('Height', 0.41, min: 0.29, max: 0.43),
    Knob('Swell', 0.18, min: 0.12, max: 0.21),
  ],
  aspect: _aspect,
);
