import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const _top = C(0xff000302);
const _bg = C(0xff040d08);
const _green = C(0xff13a050);

/// Light of brightness [b]: emerald that only gets more opaque up to 0.75,
/// then paler, white at 1.4. Over the dark ground it reads as added light.
Color _light(double b) {
  if (b < 0.75) return fade(_green, b / 0.75);
  return ramp(
    const [_green, C(0xff20ad58), C(0xff62cc8a), C(0xffc6efd3), white],
    (b - 0.75) / 0.65,
  );
}

/// Where the light lands.
const _floor = 0.79;

/// Where every layer of the column except the side hairlines has a row: the
/// top, low down where the light is fully in, the floor, and just below it,
/// where it is gone.
const List<double> _rows = [-0.05, _floor - 0.12, _floor, _floor + 0.016];

/// How much of the dark lanes is left on each of [_rows]: they fill with
/// light lower down, before the lines either side burn white.
const _laneDepth = [1.0, 0.6, 0.25, 0.0];

/// The row of [rows] nearest to [y]. The y has been through lerpD, so it is
/// close to a row but not always equal to it.
int _nearest(List<double> rows, double y) {
  var best = 0;
  for (var i = 1; i < rows.length; i++) {
    if ((rows[i] - y).abs() < (rows[best] - y).abs()) best = i;
  }
  return best;
}

/// Brightness [b] on [row] of [_rows]: at the top no line is paler than a
/// pale emerald; lower down they may burn white.
double _tint(int row, double b) {
  final knee = row == 0 ? 0.95 : double.infinity;
  return b < knee ? b : knee + (b - knee) * 0.3;
}

final GalleryEntry beamPoolEntry = stillLayers(
  'Landfall',
  'Streaks are columns a random distance apart, each its own brightness, '
      'over a wide dim glow; hairlines are a bright column between two clear '
      'ones a hair away, and the middle ones turn white lower down. They land '
      'on flat ellipses, green under the lines and white over them.',
  (k) {
    const cx = 0.5;
    // Spread: a tight shaft, densely filled, or a broad curtain that thins
    // out to hairlines at its sides.
    final half = 0.14 + k[0] * 0.24;
    final dense = 0.8 - k[0] * 0.3;
    // Pool: how big the white pool and the bright floor right around it are.
    final size = 0.75 + k[1] * 0.5;

    // Two dark lanes either side of the middle bundle: where, how wide and
    // how dark.
    final lanes = [
      (cx - half * 0.42, 0.012, 0.85),
      (cx + half * 0.45, 0.009, 0.75),
    ];
    double lane(double x, int row) => lanes.fold(
          1,
          (a, l) => a * (1 - l.$3 * _laneDepth[row] * bell(x - l.$1, l.$2)),
        );

    // How bright the column is across, on average.
    double body(double x) {
      final d = (x - cx).abs();
      return 0.45 * smooth((half + 0.04 - d) / 0.18) + 0.5 * bell(d, 0.08);
    }

    // Half bright at the top, full low down, gone below the floor. Each
    // line [i] of a [seed] drifts a little brighter or dimmer.
    double gain(int row, int seed, int i) => switch (row) {
          0 => 0.5 + 0.25 * hash(seed + 1, i),
          1 => 0.8 + 0.4 * hash(seed + 2, i),
          2 => 0.9 + 0.4 * hash(seed + 3, i),
          _ => 0,
        };
    // How much the middle burns out: a little at the top, most low down
    // and at the floor, over about the middle six lines.
    double whiten(double x, int row) {
      final d = x - cx;
      return switch (row) {
        0 => 0.15 * bell(d, 0.06),
        1 => 0.5 * bell(d, 0.06) + 0.12 * bell(d, 0.12),
        2 => 0.9 * bell(d, 0.06) + 0.25 * bell(d, 0.12),
        _ => 0,
      };
    }

    // A column of light [level] bright at [x], whose middle burns out by
    // [burn]; [seed] and [i] pick its drift. A [laned] one is dimmed by the
    // dark lanes, and only [land] of it reaches the floor.
    Edge beam(
      double x,
      double level,
      int seed,
      int i,
      double burn, {
      bool laned = false,
      double land = 1,
    }) =>
        Edge((_) => x, (y) {
          final row = _nearest(_rows, y);
          final shade = (laned ? lane(x, row) : 1.0) * (row == 2 ? land : 1);
          final b = math.min(level * shade * gain(row, seed, i), 1.1);
          return _light(_tint(row, b * (1 + burn * whiten(x, row))));
        });

    // Behind everything, a wide dim glow, brightest under the middle and
    // falling off evenly to both sides: the haze the lines stand in. Low
    // down its middle turns mint, and it sinks into the floor a little past
    // where the lines end.
    const glowRows = [-0.05, _floor - 0.12, _floor, _floor + 0.05];
    final under = vbands(
      [
        for (var j = -4; j <= 4; j++)
          Edge((_) => cx + j / 4 * (half + 0.14), (y) {
            final p = math.pow(1 - j * j / 16, 2);
            final row = _nearest(glowRows, y);
            final mint = j == 0 ? const [0.0, 0.5, 0.55, 0.0][row] : 0;
            return _light(const [0.15, 0.55, 0.62, 0.0][row] * p + mint);
          }),
      ],
      ys: glowRows,
      space: OMeshColorSpace.linear,
    );

    // Where each of 30 streaks sits along the core: a running sum of random
    // gaps.
    final along = <double>[0];
    for (var i = 1; i < 30; i++) {
      along.add(along.last + 0.25 + math.pow(hash(12, i - 1), 2) * 2);
    }
    // Streak [i], [a] along: its own brightness, but the two outermost are
    // bright, so the core has an edge.
    Edge streak(int i, double a) {
      final u = a / along.last * 2 - 1;
      final x = cx + half * dense * u.sign * math.pow(u.abs(), 1.2);
      final f = i == 0 || i == along.length - 1
          ? 0.9
          : 0.2 + 1.35 * math.pow(hash(13, i), 1.4);
      return beam(x, f * body(x), 30, i, 1.2, laned: true);
    }

    // The core: the streaks, so neighbours blend into streaks of every
    // width. Past its outermost streaks it goes on dim out to the last
    // hairlines, then fades out wide: the faint haze around the column,
    // which thins out before the floor so it leaves no shelf there.
    final core = vbands(
      [
        beam(cx - half - 0.2, 0, 30, -2, 0),
        beam(cx - half, 0.18, 30, -1, 0, land: 0.2),
        for (final (i, a) in along.indexed) streak(i, a),
        beam(cx + half, 0.18, 30, -1, 0, land: 0.2),
        beam(cx + half + 0.2, 0, 30, -2, 0),
      ],
      ys: _rows,
      space: OMeshColorSpace.linear,
    );

    // Out-of-focus streaks in front: wide and soft, each its own
    // brightness, clear between them. Each is (where across and half its
    // width, both in column half-widths; brightness).
    final haze = vbands(
      [
        for (final (i, (u, w, b)) in const [
          (-0.6, 0.06, 0.5),
          (-0.36, 0.077, 0.8),
          (0.1, 0.077, 0.7),
          (0.44, 0.058, 0.65),
          (0.66, 0.077, 0.7),
        ].indexed) ...[
          beam(cx + (u - w) * half, 0, 20, i, 0),
          beam(cx + u * half, b * body(cx + u * half), 20, i, 0.6),
          beam(cx + (u + w) * half, 0, 20, i, 0),
        ],
      ],
      ys: _rows,
      space: OMeshColorSpace.linear,
    );

    // Crisp hairlines, each (x, half its width, strength), with its own
    // clear sides. [fall] dims each of the [rows]; [heat] is how much of
    // the overexposed core they pick up and [shade] how much the dark lanes
    // dim them, both on [_rows] only.
    OMeshRect hairlines(
      List<(double, double, double)> lines, {
      required List<double> rows,
      required List<double> fall,
      double heat = 0,
      double Function(double x, int row)? shade,
    }) {
      assert(
        (heat == 0 && shade == null) || identical(rows, _rows),
        'whiten, _tint and lane read rows of _rows',
      );
      List<Edge> line(double x, double w, double s) {
        Color lit(double y) {
          final row = _nearest(rows, y);
          final b =
              (body(x) * 0.3 + s) * fall[row] * (shade?.call(x, row) ?? 1);
          return _light(
            heat == 0 ? b : _tint(row, b + heat * whiten(x, row)),
          );
        }

        return [
          Edge((_) => x - w, (y) => fade(lit(y), 0)),
          Edge((_) => x, lit),
          Edge((_) => x + w, (y) => fade(lit(y), 0)),
        ];
      }

      return vbands(
        [for (final (x, w, s) in lines) ...line(x, w, s)],
        ys: rows,
        space: OMeshColorSpace.linear,
      );
    }

    // Out to the sides the two flanks differ: lines in close pairs, then a
    // wide gap, one bright among faint ones, and one soft and wide. Each is
    // (how far out, in column half-widths; half its width; strength), from
    // the outside in.
    const left = [
      (1.07, 0.0015, 0.26),
      (0.99, 0.0024, 0.8),
      (0.955, 0.0015, 0.32),
      (0.77, 0.006, 0.3),
      (0.64, 0.0018, 0.6),
      (0.6, 0.0014, 0.26),
    ];
    const right = [
      (1.12, 0.0022, 0.72),
      (0.9, 0.006, 0.28),
      (0.83, 0.0015, 0.26),
      (0.8, 0.0018, 0.55),
      (0.57, 0.0016, 0.4),
    ];
    final sides = hairlines(
      [
        // Left to right, so no patch folds back.
        for (final (d, w, s) in left) (cx - d * half, w, s),
        for (final (d, w, s) in right.reversed) (cx + d * half, w, s),
      ],
      // No row halfway, so they brighten all the way down, then dissolve
      // into the glow over the last stretch.
      rows: const [-0.05, _floor - 0.1, _floor + 0.03],
      fall: const [0.85, 1.0, 0.0],
    );

    // In the middle they bunch and turn white lower down. Line [i] of
    // [n]:
    const n = 12;
    (double, double, double) bunched(int i) {
      final u = -1 + 2 * (i + 0.5) / n + (hash(51, i) - 0.5) * 1.2 / n;
      final x = cx + u.sign * half * 0.56 * math.pow(u.abs(), 1.1);
      // A few are soft and wider, less so in a tight column, so none touch.
      final w =
          hash(55, i) < 0.15 ? half * 0.019 : 0.0016 + 0.002 * hash(54, i);
      // The middle is bright already; lines there add less.
      final s = (0.4 + 0.5 * math.pow(hash(53, i), 1.5)) *
          (0.5 + 0.5 * smooth((x - cx).abs() / 0.15));
      return (x, w, s * (0.8 + 0.4 * hash(50, i)));
    }

    final middle = hairlines(
      [for (var i = 0; i < n; i++) bunched(i)],
      rows: _rows,
      fall: const [1.0, 1.0, 1.1, 0.0],
      heat: 2.2,
      shade: (x, row) => 0.4 + 0.6 * lane(x, row),
    );

    final ground = bands(
      [Edge.flat(-0.05, _top), Edge.flat(0.5, _bg), Edge.flat(1.05, _bg)],
      cols: 2,
    );

    // Flat ellipses around the spot where the light lands, each ring
    // (half its width, colour); for its width a ring rises by [rise] and
    // sinks by [sink], like a circle on the floor seen from a little above.
    OMeshRect ellipses(
      List<(double, Color)> rings, {
      required double rise,
      required double sink,
    }) =>
        surface(
          cols: 9,
          rows: rings.length,
          closed: true,
          smoothColors: false,
          space: OMeshColorSpace.linear,
          at: (ring, u) {
            final a = rings[ring].$1;
            final s = math.sin(tau * u);
            return Offset(
              cx + a * math.cos(tau * u),
              _floor + a * s * (s > 0 ? sink : rise),
            );
          },
          color: (ring, _, __) => rings[ring].$2,
        );

    // The light lying on the floor, under the lines: bright right around
    // the pool, then a flat sheet whose top stays low and whose sides fade
    // out before the edges of the picture, along a curve, so no ring shows.
    final near = 0.18 * size;
    final wide = math.max(0.3 + half * 0.45, near + 0.13);
    final spill = ellipses(
      [
        (0, const C(0xff86d8a6)),
        (0.11 * size, const C(0xff3cbd70)),
        for (var j = 0; j <= 4; j++)
          (
            lerpD(near, wide, j / 4),
            mix(const C(0xff26b466), const C(0xff129a4a), j / 4)
                .withValues(alpha: 1 - smooth(j / 4)),
          ),
      ],
      rise: 0.085,
      sink: 0.17,
    );

    // The overexposed pool itself, over the ends of the lines.
    const hot = C(0xffeafaf0);
    final pool = ellipses(
      [
        for (final (a, c) in [
          (0.0, white),
          (0.1, white),
          (0.15, fade(hot, 0.8)),
          (0.2, fade(hot, 0.24)),
          (0.25, fade(hot, 0)),
        ])
          (a * size, c),
      ],
      rise: 0.07,
      sink: 0.1,
    );

    return [ground, under, spill, core, haze, sides, middle, pool];
  },
  knobs: const [Knob('Spread', 0.5), Knob('Pool', 0.5)],
  aspect: 2 / 3,
);
