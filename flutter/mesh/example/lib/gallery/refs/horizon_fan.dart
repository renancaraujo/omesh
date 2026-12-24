import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// The horizon.
const _y0 = 0.52;

/// Where the light pours out of the horizon.
const _apex = 0.975;

/// How much taller the reflection is than the sky it mirrors.
const _stretch = 1.8;

/// Where the columns sit above and below the line. The first is the line.
const _skyLevels = [
  0.0, 0.002, 0.006, 0.013, 0.025, 0.045, 0.08, 0.14, 0.24, 0.4, 0.62, //
];
const _waterLevels = [0.0, 0.002, 0.012, 0.035, 0.08, 0.16, 0.3, 0.55];

typedef _Rgb = (double, double, double);
typedef _Table = List<(double, _Rgb)>;

/// The light that leaves the horizon at each root, as red, green and blue
/// exposures; above about 3 a channel is overexposed. There is a row every
/// 0.05, so each entry is the light of one row.
const _Table _glow = [
  (0.00, (3.0, 1.0, 2.0)),
  (0.05, (3.2, 1.1, 2.1)),
  (0.10, (3.4, 1.2, 2.2)),
  (0.15, (3.4, 1.23, 2.33)),
  (0.20, (3.4, 1.35, 2.64)),
  (0.25, (3.8, 1.7, 3.16)),
  (0.30, (5.04, 2.08, 2.44)),
  (0.35, (5.6, 1.88, 0.8)),
  (0.40, (5.0, 1.2, 0.8)),
  (0.45, (6.0, 1.0, 2.4)),
  (0.50, (1.4, 0.45, 3.0)),
  (0.55, (0.35, 0.14, 1.0)),
  (0.60, (0.18, 0.2, 1.1)),
  (0.65, (0.48, 0.87, 3.44)),
  (0.70, (1.22, 1.97, 5.88)),
  (0.75, (2.08, 2.86, 7.2)),
  (0.80, (1.3, 2.0, 6.8)),
  (0.85, (0.6, 1.15, 6.4)),
  (0.90, (0.2, 0.6, 6.0)),
  (0.95, (0.12, 0.45, 6.4)),
  (_apex, (0.15, 0.5, 7.5)),
  (1.00, (0.0, 0.06, 0.5)),
  (1.05, (0.0, 0.01, 0.08)),
  (1.40, (0.0, 0.0, 0.0)),
];

/// The same light higher up, where the streaks have melted into one haze:
/// magenta on the left, cobalt on the right.
const _Table _haze = [
  (0.30, (4.6, 1.2, 2.6)),
  (0.50, (4.2, 1.0, 2.4)),
  (0.55, (3.0, 0.87, 2.5)),
  (0.60, (2.2, 1.0, 2.9)),
  (0.65, (1.6, 1.3, 3.6)),
  (0.70, (1.2, 1.45, 4.1)),
  (0.75, (1.25, 1.6, 4.8)),
  (0.80, (1.15, 1.6, 5.0)),
  (0.85, (0.9, 1.38, 4.6)),
  (0.90, (0.5, 0.95, 3.7)),
  (0.95, (0.15, 0.6, 2.5)),
  (1.00, (0.02, 0.3, 1.5)),
  (1.05, (0.01, 0.15, 0.8)),
  (1.10, (0.0, 0.07, 0.4)),
  (1.20, (0.0, 0.02, 0.15)),
  (1.30, (0.0, 0.0, 0.0)),
];

_Rgb _at(_Table table, double s) {
  if (s <= table.first.$1) return table.first.$2;
  for (var i = 1; i < table.length; i++) {
    if (s <= table[i].$1) {
      final (s0, (r0, g0, b0)) = table[i - 1];
      final (s1, (r1, g1, b1)) = table[i];
      final t = (s - s0) / (s1 - s0);
      return (lerpD(r0, r1, t), lerpD(g0, g1, t), lerpD(b0, b1, t));
    }
  }
  return (0, 0, 0);
}

/// The light of [table] around root [s], spread over [spread] each way,
/// plus what spills over from the roots before it, gathered over [spill].
/// Blue carries furthest.
_Rgb _light(_Table table, double s, double spread, double spill) {
  var r = 0.0;
  var g = 0.0;
  var b = 0.0;
  var total = 0.0;
  for (var i = -8; i <= 8; i++) {
    final w = math.exp(-(i * i) / 32);
    double from(double carry) =>
        s + i * (spread + (i < 0 ? spill * carry : 0)) / 4;
    r += _at(table, from(0.3)).$1 * w;
    g += _at(table, from(0.6)).$2 * w;
    b += _at(table, from(1.2)).$3 * w;
    total += w;
  }
  return (r / total, g / total, b / total);
}

/// Film: light piles up towards white instead of clipping.
C _film(_Rgb c) => C.from(
      alpha: 1,
      red: 1 - math.exp(-c.$1),
      green: 1 - math.exp(-c.$2),
      blue: 1 - math.exp(-c.$3),
    );

_Rgb _mix(_Rgb a, _Rgb b, double t) =>
    (lerpD(a.$1, b.$1, t), lerpD(a.$2, b.$2, t), lerpD(a.$3, b.$3, t));

_Rgb _scale(_Rgb c, double k) => (c.$1 * k, c.$2 * k, c.$3 * k);

final GalleryEntry horizonFanEntry = stillLayers(
  'Waterline',
  'Rows that run along the horizon and peel away from it, each carrying the '
      'light of where it touches. The reflection is the same rows mirrored, '
      'stretched and dimmed.',
  (k) {
    final lean = k[0];
    final reach = k[1];
    final mirror = k[2];

    // A row touches the line at its root s and peels away to the left: a
    // distance t from the root it is m t² / (t + 0.06) high, so it starts
    // flat along the line and settles to the slope m. Rows further right
    // lean steeper, so they never cross.
    double slope(double s) => (0.11 + 0.45 * s).clamp(0.12, 0.6) * lean;
    // How far left of its root a row has gone when it is h above the line.
    double run(double m, double h) =>
        (h + math.sqrt(h * h + 0.24 * m * h)) / (2 * m);
    // How high the light of each root climbs. The roots next to the apex
    // keep theirs close to the line, so the fan narrows into the point.
    double rise(double s) => 1 - 0.6 * smooth((s - 0.78) / 0.2);

    // The light h above the line: the streaks' own colors near it, the
    // haze further up, fading as it climbs. Reach is how far up the rows
    // the streaks run before they melt into the haze. Right along the
    // line the light is overexposed by [bloom].
    _Rgb above(double s, double h, double blur, double bloom) {
      // How far up its own streak this point is.
      final x = h / (reach * rise(s));
      _Rgb fall(_Rgb c, double x) {
        double one(double c, double h0) => c / (1 + math.pow(x / h0, 1.4));
        return (one(c.$1, 0.11), one(c.$2, 0.12), one(c.$3, 0.125));
      }

      final spread = 0.006 + 0.8 * x * x / (x + 0.03) + blur;
      final near = _scale(
        _light(_glow, s, spread, 0.3 * x),
        1 + bloom * math.exp(-h / 0.01),
      );
      final far = _light(_haze, s, 0.04 + 0.2 * h + blur, 0.7 * h);
      return _mix(fall(near, x), fall(far, h), smooth((x - 0.02) / 0.16));
    }

    // The horizon itself: the light where it touches, its brightness
    // squeezed so it is a hair darker than the brightest light and a hair
    // brighter than the dark. At both ends it keeps all its light; under
    // the warm light it is an orange thread, and across the dark gap
    // between the two wedges a violet one.
    C line(double s) {
      final light = _light(_glow, s, 0.01, 0);
      final (r, g, b) = light;
      final top = math.max(r, math.max(g, b)) + 1e-6;
      final squeezed = _scale(light, 0.9 * math.pow(top, 0.6) / top);
      final warm = smooth((s - 0.1) / 0.14) * (1 - smooth((s - 0.44) / 0.06));
      final gap = bell(s - 0.555, 0.035);
      final thread = _mix(
        _mix(squeezed, (3.4, 1.15, 0.4), warm * 0.85),
        (0.3, 0.17, 1.3),
        gap * 0.8,
      );
      final ends = 1 - smooth((s - 0.08) / 0.17) + bell(s - _apex, 0.02);
      return _film(_mix(thread, _scale(light, 1.4), ends));
    }

    C sky(double s, double h) => _film(above(s, h, 0, 0.7));

    C water(double s, double d) {
      final deep = smooth(d / 0.065);
      final (r, g, b) = above(s, d / _stretch, 0.03 * deep + 0.06 * d, 0.2);
      final f = mirror * 0.8 * math.exp(-d / 0.5);
      // Deeper down the water keeps blue, loses green, and keeps red only
      // where red is the strongest. Warm light that would go brown there
      // takes on blue instead and turns rose.
      final top = math.max(r, math.max(g, b)) + 1e-6;
      final red = lerpD(1, 0.17 + 0.5 * (r / top) * (r / top), deep);
      final blue = math.max(b * lerpD(1, 0.85, deep), r * red * 0.7 * deep);
      return _film(
        (f * r * red, f * g * lerpD(0.92, 0.62, deep), f * blue),
      );
    }

    // One half of the picture: a row per root, a column per height. The
    // water is the sky turned over and stretched downwards.
    OMeshRect side(List<double> levels, double sign, double stretch) {
      final deepest = levels.last;
      final far = 1.1 + run(0.6 * lean, deepest / stretch);
      // A root every 0.05, one more at the apex, then a few far to the
      // right so the last row still covers the right edge at the top.
      final roots = [
        for (var i = -1; i <= 19; i++) i * 0.05,
        _apex,
        1.0,
        1.05,
        1.1,
        for (var i = 1; i <= 4; i++) lerpD(1.1, far, i / 4),
      ];
      return surface(
        cols: levels.length,
        rows: roots.length,
        // h = deepest u², so each column sits at its level. Near the line
        // run() grows like √h, which makes it about linear in u.
        us: [for (final l in levels) math.sqrt(l / deepest)],
        smoothColors: false,
        at: (row, u) {
          final s = roots[row];
          final h = deepest * u * u;
          // The kit samples just before u = 0 to aim the handles; mirroring
          // there lets the row leave its root along the line instead of
          // with a zero-length handle.
          final t = run(slope(s), h / stretch) * u.sign;
          return Offset(s - t, _y0 + sign * h);
        },
        color: (row, col, u) {
          final s = roots[row];
          final h = deepest * u * u;
          if (col == 0) return line(s);
          return sign < 0 ? sky(s, h) : water(s, h);
        },
      );
    }

    return [
      side(_skyLevels, -1, 1),
      side(_waterLevels, 1, _stretch),
    ];
  },
  knobs: const [
    Knob('Lean', 1, min: 0.6, max: 1.6),
    Knob('Reach', 1, min: 0.6, max: 1.5),
    Knob('Reflection', 0.8, min: 0.55, max: 1),
  ],
  aspect: 4 / 5,
);
