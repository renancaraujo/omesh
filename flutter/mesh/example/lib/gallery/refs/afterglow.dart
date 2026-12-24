import 'dart:math';
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

final GalleryEntry afterglowEntry = stillLayers(
  'Afterglow',
  'A sunset dragged sideways. Every row is one straight streak that puts '
      'its columns wherever its own colors change, so edges are soft along '
      'the motion and torn across it, and the ground is cut by the same '
      'streaks as the sun.',
  (k) {
    final (tear, drag, tilt) = (k[0], k[1], k[2]);
    return [
      _sky(tilt),
      for (final smear in _smears) _smear(smear, tilt, drag),
      _sun(tilt, tear, drag),
      _bloom(tilt, drag),
      _smoke(tilt, tear, drag),
      for (final glint in _glints) _smear(glint, tilt, drag),
    ];
  },
  knobs: const [
    Knob('Tear', 1, min: 0.7, max: 1.4),
    Knob('Drag', 1.1, min: 0.9, max: 1.7),
    Knob('Tilt', 0.06, min: 0.04, max: 0.1),
  ],
  aspect: 3 / 4,
);

/// The height at [x] of the streak that crosses the picture's center line
/// at height [v]. Every layer goes through here, so the whole frame moves
/// one way.
double _y(double v, double x, double tilt) => v + tilt * (x - 0.5);

/// A mesh of streaks: each row is a straight line along the motion and puts
/// its columns wherever its own colors need to change.
OMeshRect _streaks({
  required int rows,
  required int stops,
  required double tilt,
  required double Function(int row, int stop) v,
  required double Function(int row, int stop) x,
  required Color? Function(int row, int stop) color,
  bool smoothColors = true,
}) =>
    grid(
      stops,
      rows,
      straight: true,
      smoothColors: smoothColors,
      space: OMeshColorSpace.linear,
      at: (stop, row) {
        final px = x(row, stop);
        return (px, _y(v(row, stop), px, tilt));
      },
      color: (stop, row) => color(row, stop),
    );

/// The sky behind everything: a slow fall from deep red at the top to gold
/// by the sun, sampled finely and blended in straight lines so no row shows.
OMeshRect _sky(double tilt) {
  const heights = [
    -0.2, -0.06, 0.04, 0.12, 0.2, 0.27, 0.34, 0.4, 0.46, 0.52, 0.58, //
  ];
  const xs = [-0.05, 0.2, 0.45, 0.7, 1.05];
  const fall = [
    C(0xff200302),
    C(0xff520604),
    C(0xff941606),
    C(0xffc8340a),
    C(0xffea5a10),
    C(0xfff87018),
    C(0xffff8a22),
    C(0xffffa232),
  ];
  return _streaks(
    rows: heights.length,
    stops: xs.length,
    tilt: tilt,
    smoothColors: false,
    v: (row, _) => heights[row],
    x: (_, stop) => xs[stop],
    color: (row, stop) {
      final (v, x) = (heights[row], xs[stop]);
      final base = ramp(fall, (v + 0.2) / 0.82);
      // Redder away from the sun, and gold close to it.
      final red = 0.45 * smooth((x - 0.15) / 0.9) * smooth((v + 0.1) / 0.5);
      final glow = bell(x + 0.05, 0.5) * bell(v - 0.56, 0.15);
      final bloom = bell(x + 0.1, 0.3) * bell(v - 0.54, 0.07);
      final lit =
          mix(mix(base, const C(0xffc8340a), red), const C(0xffffb848), glow);
      return mix(lit, const C(0xffffe8b0), bloom);
    },
  );
}

/// A smear across the sky: its height, how far it reaches above and below
/// that at its start, peak and end, where those three are, and its color.
typedef _Smear = ({
  double y,
  List<double> above,
  List<double> below,
  List<double> xs,
  Color color,
});

const _smears = <_Smear>[
  // The top darkens toward the right.
  (
    y: 0.05,
    above: [0.06, 0.08, 0.1],
    below: [0.04, 0.06, 0.08],
    xs: [0.1, 0.95, 1.7],
    color: C(0x80380402),
  ),
  // A wide, soft, pale smear.
  (
    y: 0.15,
    above: [0.04, 0.07, 0.03],
    below: [0.03, 0.06, 0.02],
    xs: [-0.5, 0.4, 1.3],
    color: C(0x58ffa868),
  ),
  // The one cool streak.
  (
    y: 0.232,
    above: [0.016, 0.024, 0.01],
    below: [0.02, 0.03, 0.016],
    xs: [0.15, 0.9, 1.6],
    color: C(0x948890ac),
  ),
  // A broad band of darker red under it.
  (
    y: 0.305,
    above: [0.03, 0.045, 0.05],
    below: [0.03, 0.05, 0.05],
    xs: [0.2, 1.0, 1.7],
    color: C(0x60701406),
  ),
  // The glow over the sun, wide and low.
  (
    y: 0.39,
    above: [0.05, 0.06, 0.01],
    below: [0.03, 0.04, 0.01],
    xs: [-0.5, 0.15, 1.1],
    color: C(0x80ffbc70),
  ),
];

/// Faint pale streaks inside the white core, so it is not one flat value.
const _glints = <_Smear>[
  (
    y: 0.566,
    above: [0.002, 0.003, 0.002],
    below: [0.003, 0.004, 0.002],
    xs: [-0.4, 0.12, 0.42],
    color: C(0x60ffd890),
  ),
  (
    y: 0.586,
    above: [0.003, 0.005, 0.003],
    below: [0.002, 0.003, 0.002],
    xs: [0.02, 0.26, 0.46],
    color: C(0x50ffc878),
  ),
  (
    y: 0.6,
    above: [0.002, 0.003, 0.002],
    below: [0.003, 0.005, 0.004],
    xs: [-0.3, -0.02, 0.3],
    color: C(0x58ffe0a8),
  ),
];

/// One smear: three rows, clear, colored and clear, that fades in and out
/// along its length. Each is its own mesh, so smears may overlap freely.
OMeshRect _smear(_Smear smear, double tilt, double drag) {
  final peak = smear.xs[1];
  return _streaks(
    rows: 3,
    stops: 3,
    tilt: tilt,
    v: (row, stop) => switch (row) {
      0 => smear.y - smear.above[stop],
      1 => smear.y,
      _ => smear.y + smear.below[stop],
    },
    x: (_, stop) => peak + (smear.xs[stop] - peak) * drag,
    color: (row, stop) => fade(smear.color, row == 1 && stop == 1 ? 1 : 0),
  );
}

/// Where the sun's streaks start, fading in.
const _sunTop = 0.515;

/// Where the sun's streaks are fully opaque. The smoke, drawn over the sun,
/// fades out just below this, so it covers where the sun is see-through.
const double _sunOpaque = _sunTop + 0.03;

/// The black edge of the ground and of the sun's torn end, as a height
/// along the picture: shallow where the ground runs under the sun, steep
/// where it tears it.
double _ground(double x) {
  const points = [
    (-0.10, 0.722),
    (0.03, 0.712),
    (0.15, 0.697),
    (0.27, 0.682),
    (0.40, 0.68),
    (0.52, 0.664),
    (0.60, 0.635),
    (0.68, 0.595),
    (0.76, 0.550),
    (0.90, 0.500),
    (1.10, 0.460),
  ];
  var i = 1;
  while (i < points.length - 1 && x > points[i].$1) {
    i++;
  }
  final (x0, y0) = points[i - 1];
  final (x1, y1) = points[i];
  return lerpD(y0, y1, (x - x0) / (x1 - x0));
}

/// Where a streak at [v] meets the ground. The streak falls to the right
/// and the ground rises, so there is one place, found by halving.
double _meet(double v, double tilt) {
  var (lo, hi) = (-2.0, 3.0);
  for (var i = 0; i < 24; i++) {
    final mid = (lo + hi) / 2;
    if (_y(v, mid, tilt) < _ground(mid)) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  return (lo + hi) / 2;
}

/// How far past the ground streak [i] is torn: most a little short or a
/// little long, in clumps, and a few dragged out far.
double _jag(int i, int seed, {double nicks = 0.02}) =>
    0.12 * (noise(i * 0.32, seed) - 0.5) +
    0.11 * pow(noise(i * 0.3 + 3, seed + 1), 3) +
    nicks * (hash(seed + 2, i) - 0.5) -
    0.02;

/// The dark mass that rises on the right, over the top of the sun and the
/// light it spills, so nothing see-through lies on its black: every
/// streak of it darkens over a long run before the ground, so it comes on
/// as a haze along a ragged diagonal.
OMeshRect _smoke(double tilt, double tear, double drag) {
  const heights = [
    0.30, 0.36, 0.40, 0.43, 0.455, 0.475, //
    0.488, 0.50, 0.512, 0.524, 0.536, _sunOpaque + 0.004, _sunOpaque + 0.02,
  ];
  return _streaks(
    rows: heights.length,
    stops: 6,
    tilt: tilt,
    smoothColors: false,
    v: (row, _) => heights[row],
    x: (row, stop) {
      // Some streaks of it are dragged far out into the glow.
      final v = heights[row];
      final wisp = 0.2 * pow(hash(25, row), 3);
      final edge = _meet(v, tilt) + tear * (_jag(row, 21) - wisp);
      // Shorter over the sun, so it does not tint the white core.
      final over = smooth((v - 0.5) / 0.04);
      final soft = (0.34 + 0.12 * hash(23, row)) * drag * (1 - 0.45 * over);
      return switch (stop) {
        0 => min(edge - soft - 0.05, -0.06),
        1 => edge - soft,
        2 => edge - soft * 0.55,
        3 => edge - soft * 0.2,
        4 => edge,
        _ => max(edge + 0.05, 1.06),
      };
    },
    // The first and last rows are clear all along, so the mass fades in
    // from above however long the drag, and out over the opaque sun.
    color: (row, stop) => switch (stop) {
      _ when row == 0 || row == heights.length - 1 => const C(0x00c02008),
      0 || 1 => const C(0x00c02008),
      2 => const C(0x60c02008),
      3 => const C(0xd8480a04),
      _ => black,
    },
  );
}

/// Heat to color: black, through deep red-brown and orange, to white.
const _heat = [
  C(0xff000000),
  C(0xff2a0703),
  C(0xff761606),
  C(0xffcc3a0a),
  C(0xffff7418),
  C(0xffffaa3c),
  C(0xffffe6b0),
  C(0xfffffdf6),
];

/// The heights of the sun's streaks, from where it starts down into the
/// ground: thin and uneven in the core, wider below it.
final List<double> _heights = () {
  final gaps = [
    for (var i = 0; i < 35; i++)
      lerpD(1, 2.2, smooth((i - 16) / 8)) * (0.6 + 0.8 * hash(7, i)),
  ];
  final unit = (0.75 - _sunTop) / gaps.fold(0.0, (a, b) => a + b);
  final heights = [_sunTop];
  for (final gap in gaps) {
    heights.add(heights.last + gap * unit);
  }
  return heights;
}();

/// How bright streak [i] of the sun is, at height [v]: the core is burnt
/// out, but unevenly, so its streaks stay white for different lengths and
/// a few are faintly cream all along; below it the sun cools.
double _exposure(double v, int i) {
  if (v < _sunOpaque) {
    return lerpD(0.55, 0.92, (v - _sunTop) / (_sunOpaque - _sunTop));
  }
  final cool = ((v - 0.612) / 0.125).clamp(0.0, 1.0);
  return v < 0.612 ? 0.94 + 0.5 * hash(5, i) : lerpD(1.15, 0.45, cool);
}

/// The sun and the ground that tears it: every streak is white-hot from
/// the left, cools, and burns down to black where the ground starts.
OMeshRect _sun(double tilt, double tear, double drag) {
  // Where along its fall each column of a streak sits, from where it
  // starts to cool to where it is black.
  const along = [1.0, 0.8, 0.6, 0.42, 0.22, 0.0];

  // Height, heat, where the streak is black, and how long it falls to get
  // there. The camera drags the core's streaks by one long length, and the
  // torn ends of neighbors are never more than about half of it apart (in
  // these knob ranges), so a streak torn short is darker than its
  // neighbors, not a black sliver beside a bright one. Under the core the
  // fall is shorter, so the ground cuts the bottom of the sun cleaner.
  final rows = <(double, double, double, double)>[];
  for (final (i, v) in _heights.indexed) {
    final under = smooth((v - 0.6) / 0.05);
    final jag =
        lerpD(1, 0.5, under) * _jag(i, 3, nicks: lerpD(0.02, 0.1, under));
    final end = _meet(v, tilt) + tear * jag;
    rows.add((v, _exposure(v, i), end, drag * lerpD(0.36, 0.13, under)));
  }
  // The black floor, and a last row far below it, both on the columns of
  // the last streak, so nothing under the ground is stretched. That makes
  // 38 rows, under the 40 a mesh may have.
  final (_, _, end, fall) = rows.last;
  rows
    ..add((_heights.last + 0.02, 0, end, fall))
    ..add((1.25, 0, end, fall));

  return _streaks(
    rows: rows.length,
    stops: along.length + 2,
    tilt: tilt,
    // Straight blends, so a streak's color falls evenly along it.
    smoothColors: false,
    v: (row, _) => rows[row].$1,
    x: (row, stop) {
      final (_, _, end, fall) = rows[row];
      if (stop == 0) return min(end - fall - 0.05, -0.06);
      if (stop > along.length) return max(end + 0.05, 1.06);
      return end - fall * along[stop - 1];
    },
    color: (row, stop) {
      final (v, heat, _, _) = rows[row];
      final s = along[(stop - 1).clamp(0, along.length - 1)];
      final h = stop > along.length ? 0.0 : min<double>(heat * s, 1);
      // The first streaks come in clear, so no line shows where the layer
      // starts, and die into the sky instead of burning to black, which
      // the smoke drawn over them does there.
      final opacity = smooth((v - _sunTop) / (_sunOpaque - _sunTop));
      if (h == 0) return opacity < 1 ? const C(0x00000000) : black;
      return mix(
        fade(ramp(_clear, h), opacity),
        ramp(_heat, h),
        opacity * opacity,
      );
    },
  );
}

/// The light that spills over the top of the sun: streaks that are white
/// near it and cream, gold and orange above, each dragged out to its own
/// length and dying into the sky, so the top of the sun is torn too.
OMeshRect _bloom(double tilt, double drag) {
  // Height, heat, how far the streak stays at its heat, how long it dies.
  const rows = [
    (0.448, 0.0, 0.6, 0.3),
    (0.468, 0.26, 0.55, 0.3),
    (0.484, 0.36, 0.42, 0.28),
    (0.493, 0.6, 0.3, 0.3),
    (0.497, 0.42, 0.5, 0.25),
    (0.506, 0.62, 0.34, 0.22),
    (0.514, 0.72, 0.18, 0.24),
    (0.519, 0.95, 0.06, 0.16),
    (0.524, 0.8, 0.26, 0.2),
    (0.529, 1.0, 0.14, 0.16),
    (0.534, 1.0, 0.3, 0.14),
    (0.539, 0.9, 0.22, 0.16),
    (0.545, 1.0, 0.3, 0.12),
    (0.556, 0.0, 0.3, 0.12),
  ];
  return _streaks(
    rows: rows.length,
    stops: 6,
    tilt: tilt,
    smoothColors: false,
    v: (row, _) => rows[row].$1,
    x: (row, stop) {
      final (_, _, reach, die) = rows[row];
      final d = die * drag;
      return switch (stop) {
        0 => -0.06,
        1 => reach,
        2 => reach + d * 0.3,
        3 => reach + d * 0.65,
        4 => reach + d,
        _ => max(reach + d + 0.05, 1.06),
      };
    },
    // The last row fades out to clear white, so it melts into the core.
    color: (row, stop) => row == rows.length - 1
        ? const C(0x00fffdf6)
        : ramp(_clear, rows[row].$2 * const [1, 1, 0.66, 0.3, 0, 0][stop]),
  );
}

/// Heat to color, for streaks that fade into the sky.
const _clear = [
  C(0x00ff6a12),
  C(0x80ff7a18),
  C(0xe0ffa030),
  C(0xffffc458),
  C(0xfffff0c8),
  C(0xfffffdf6),
];
