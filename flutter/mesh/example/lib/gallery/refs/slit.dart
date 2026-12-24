import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const _heat = [
  C(0xff000000),
  C(0xff240700),
  C(0xff6c2402),
  C(0xffc85806),
  C(0xfff5840e),
  C(0xffffb836),
  C(0xffffe98e),
  C(0xfffff6d2),
];

/// The same heat where the swelling spills into the dark gap: redder.
const _ember = [
  C(0xff000000),
  C(0xff2a0500),
  C(0xff801400),
  C(0xffe04404),
  C(0xfff66c0a),
  C(0xffffb030),
  C(0xffffe98e),
  C(0xfffff6d2),
];

const _red = [
  C(0xff000000),
  C(0xff1c0102),
  C(0xff4a0304),
  C(0xff880a07),
  C(0xffc41e0a),
  C(0xfff04a14),
  C(0xffff8e26),
];

const _line = [
  C(0xff0c0100),
  C(0xff8a1205),
  C(0xffd83a0c),
  C(0xfff9781c),
  C(0xffffc058),
  C(0xffffeea4),
  C(0xfffffcd8),
];

const _haze = [
  C(0xff000000),
  C(0xff180902),
  C(0xff3c1905),
  C(0xff7c3908),
  C(0xffbc5c12),
];

const _ym = 0.52;
const _xl = 0.5;
const _xr = 0.632;

/// What lies between the two hairlines, left to right: position across the
/// gap, heat far from the swelling, how much of the swelling it takes, and
/// how far along the slit it stays lit. First the dark gap and the soft
/// shoulder of the band, then the striations.
const _streaks = [
  (0.04, 0.0, 0.60, 0.3),
  (0.11, 0.01, 0.49, 0.3),
  (0.21, 0.10, 0.45, 0.3),
  (0.32, 0.26, 0.38, 0.3),
  (0.42, 0.40, 0.34, 0.32),
  (0.50, 0.52, 0.30, 0.3),
  (0.52, 0.46, 0.38, 0.26),
  (0.54, 0.55, 0.32, 0.3),
  (0.60, 0.56, 0.32, 0.34),
  (0.62, 0.64, 0.26, 0.5),
  (0.64, 0.54, 0.35, 0.26),
  (0.67, 0.57, 0.32, 0.3),
  (0.69, 0.66, 0.24, 0.55),
  (0.71, 0.56, 0.33, 0.3),
  (0.76, 0.54, 0.30, 0.4),
  (0.80, 0.48, 0.28, 0.34),
  (0.825, 0.44, 0.26, 0.3),
  (0.845, 0.34, 0.30, 0.22),
  (0.865, 0.42, 0.24, 0.3),
  (0.915, 0.38, 0.26, 0.36),
  (0.955, 0.41, 0.24, 0.3),
  (0.975, 0.36, 0.26, 0.26),
];

/// The slit itself: columns only, each one a color along the height.
OMeshRect _bar(double swell) {
  final sigma = 0.085 * swell;

  // Distance from mid-height, counted in widths of the swelling. It is a
  // little longer below than above.
  double u(double s) => s / (sigma * (s < 0 ? 0.94 : 1.1));
  // How hot the slit is there: a core and a wider skirt, so it falls off
  // like an overexposed light.
  double hot(double s) => 0.62 * bell(u(s), 1) + 0.38 * bell(u(s), 2.3);
  // What is left far from the swelling; the top end is the dimmer one.
  double far(double s, double len) {
    final floor = s < 0 ? 0.1 : 0.34;
    return floor + (1 - floor) * bell(s, len);
  }

  Color heat(
    double base,
    double core,
    double s, [
    double len = 0.3,
    List<Color> stops = _heat,
  ]) =>
      ramp(stops, base * far(s, len) + core * hot(s));
  // The left hairline stays lit further than the band and dies at the top.
  Color line(double s) {
    final rest = s < 0 ? 0.3 * (1 - smooth(-s / 0.56)) : 0.3;
    return ramp(_line, rest + (1 - rest) * bell(u(s), 1.7));
  }

  Color edge(double s) => heat(0.62, 0.24, s, 0.4);

  final cols = <(double, Color Function(double s))>[
    // The left hairline.
    (_xl - 0.003, (s) => fade(line(s), 0)),
    (_xl - 0.001, line),
    (_xl + 0.001, line),
    for (final (t, base, core, len) in _streaks)
      (
        lerpD(_xl, _xr, t),
        (s) => heat(base, core, s, len, t < 0.4 ? _ember : _heat),
      ),
    // The right hairline.
    (_xr - 0.0013, edge),
    (_xr + 0.0013, edge),
    (_xr + 0.004, (s) => fade(edge(s), 0)),
  ];

  // Rows bunch around mid-height, where the color changes fastest.
  const steps = [0.3, 0.72, 1.15, 1.6, 2.15, 3.0];
  final ys = [
    -0.06,
    for (final s in steps.reversed) _ym - s * sigma * 0.94,
    for (final s in steps) _ym + s * sigma * 1.1,
    1.06,
  ];

  return grid(
    cols.length,
    ys.length,
    straight: true,
    smoothColors: false,
    at: (c, r) => (cols[c].$1, ys[r]),
    color: (c, r) => cols[c].$2(ys[r] - _ym),
  );
}

/// One column of the glow behind the slit: where it stands, how far left of
/// the hairline it is, how much its rows have closed in on the axis of the
/// leak, and its color given `s`, the height at which a row left the slit,
/// and `dy`, how far the vertex ended up from the axis.
class _Col {
  const _Col(this.x, this.color, {this.d = 0, this.fan = 1});

  final double x;
  final double d;
  final double fan;
  final Color Function(double s, double dy) color;
}

OMeshRect _glow(double swell, double leak, double lean) {
  final sigma = 0.085 * swell;
  final reach = lerpD(0.55, 1.1, leak);
  final slope = 0.3 * lean;

  // The leak comes from the hottest part only.
  double spill(double s) =>
      0.8 * bell(s, sigma * 0.8) + 0.2 * bell(s, sigma * 2);
  Color haze(double base, double bloom, double s) => ramp(
        _haze,
        base * (0.55 + 0.45 * bell(s, 0.35)) + bloom * bell(s, sigma * 2.4),
      );

  final cols = <_Col>[
    // The leak. Its rows close in on an axis as they leave the line, which
    // makes the bright part a cone; a wide dim haze sits around it.
    for (final (d, cone, wide) in const [
      (0.9, 0.0, 0.0),
      (0.56, 0.05, 0.1),
      (0.43, 0.09, 0.18),
      (0.31, 0.14, 0.27),
      (0.21, 0.23, 0.34),
      (0.13, 0.36, 0.38),
      (0.07, 0.56, 0.4),
      (0.0, 1.0, 0.4),
    ])
      _Col(
        _xl - 0.003 - d * reach,
        (s, dy) {
          final a = cone * lerpD(0.7, 1, leak) * spill(s);
          final b = wide * bell(dy, 0.1 + 0.22 * d);
          return ramp(_red, a + b - a * b);
        },
        d: 0.003 + d * reach,
        fan: 1 - 0.55 * (d / 0.56).clamp(0, 1),
      ),
    // The haze to the right.
    _Col(_xr, (s, _) => haze(0.5, 0.44, s)),
    _Col(_xr + 0.06, (s, _) => haze(0.33, 0.23, s)),
    _Col(_xr + 0.15, (s, _) => haze(0.18, 0.08, s)),
    _Col(_xr + 0.27, (s, _) => haze(0.05, 0, s)),
    _Col(1.06, (_, __) => black),
  ];

  const steps = [0.3, 0.8, 1.35, 2.0, 2.9];
  final inner = [
    for (final s in steps.reversed) -s * sigma,
    for (final s in steps) s * sigma,
  ];
  const outer = [0.0, 0.5];
  final rows = inner.length + outer.length * 2;

  // Where a vertex sits, and the height at which its row left the slit.
  (double, double) place(_Col col, int r) {
    final axis = _ym + slope * col.d;
    final i = r - outer.length;
    if (i >= 0 && i < inner.length) {
      return (axis + inner[i] * col.fan, inner[i]);
    }
    final above = i < 0;
    final near = above ? inner.first : inner.last;
    final f = outer[above ? r : rows - 1 - r];
    final edge = above ? -0.06 : 1.06;
    final first = axis + near * col.fan;
    final end = above
        ? (first - 0.1 < edge ? first - 0.1 : edge)
        : (first + 0.1 > edge ? first + 0.1 : edge);
    return (lerpD(end, first, f), lerpD(edge - _ym, near, f));
  }

  return grid(
    cols.length,
    rows,
    straight: true,
    smoothColors: false,
    bg: black,
    at: (c, r) => (cols[c].x, place(cols[c], r).$1),
    color: (c, r) {
      final col = cols[c];
      final (y, s) = place(col, r);
      return col.color(s, y - _ym - slope * col.d);
    },
  );
}

final GalleryEntry slitEntry = stillLayers(
  'Slit',
  'Two meshes. Behind, a red glow whose rows close in on each other as they '
      'leave the line. In front, columns only: two hairlines and the streaks '
      'between them, all heating up at mid-height.',
  (k) => [_glow(k[0], k[1], k[2]), _bar(k[0])],
  knobs: const [
    Knob('Swell', 1, min: 0.6, max: 1.6),
    Knob('Leak', 0.85),
    Knob('Lean', 0.3, min: -1),
  ],
  tessellation: 4,
  aspect: 2 / 3,
);
