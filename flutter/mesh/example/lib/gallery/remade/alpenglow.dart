import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// The dark the whole picture sinks into.
const _night = C(0xff000f15);

/// Where the columns and the rows of the sky sit, and how far each row sinks
/// towards the right edge.
const _skyXs = [0.0, 0.16, 0.29, 0.38, 0.48, 0.58, 0.68, 0.82, 1.0];
const _skyYs = [
  0.0, 0.12, 0.23, 0.27, 0.31, 0.39, 0.47, 0.54, 0.59, 0.64, 0.72, //
];
const _skyTilt = [0.0, 0.0, 0.02, 0.03, 0.04, 0.05, 0.02, 0.0, 0.0, 0.0, 0.0];

/// How far the last inner column of the sky moves to the right on each row.
const _skySlant = [
  0.0, 0.0, -0.01, -0.015, -0.02, 0.0, 0.015, 0.035, 0.04, 0.03, 0.0, //
];

/// The light of the sky, a line per row.
const _sky = [
  0x5d5fa4, 0x6b5f9f, 0x8c5f87, 0xd0665c, 0xe87843, 0xdb6a4e, 0xab5c6a,
  0x6c527b, 0x434980, //
  0x775e94, 0x7d5c8c, 0x9b5971, 0xd2604b, 0xe36f3a, 0xda6440, 0xb15555,
  0x6d506e, 0x464670, //
  0x965468, 0x9c515e, 0xaf4d4a, 0xd35833, 0xe2622b, 0xd9592e, 0xb4493c,
  0x754147, 0x493744, //
  0xa74e52, 0xae4a46, 0xb94a3a, 0xd5552c, 0xe25d28, 0xd8552a, 0xb64432,
  0x803a34, 0x503031, //
  0xb74b3b, 0xb94832, 0xbd482d, 0xd65229, 0xdf5b2a, 0xd5502b, 0xb94028,
  0x8a3526, 0x592c1f, //
  0xd5562a, 0xd4542a, 0xda5729, 0xe05c28, 0xe25e2a, 0xd9542b, 0xc7432a,
  0xa43825, 0x6e2c1a, //
  0xef762a, 0xec7129, 0xed7028, 0xee7027, 0xec6c27, 0xe56329, 0xd64e2d,
  0xb03b26, 0x7d2e1c, //
  0xf78828, 0xf58327, 0xf47d25, 0xf17627, 0xec6c27, 0xe05c2a, 0xc44128,
  0x95321f, 0x70291a, //
  0xf88927, 0xf68226, 0xf67e25, 0xee7126, 0xec6c27, 0xe5612a, 0x462018,
  0x4a2016, 0x3a1c15, //
  0xed6e29, 0xf57a25, 0xf47a25, 0xee7126, 0xec6c27, 0xe5612a, 0x021314,
  0x0a1714, 0x0a1612, //
  0xb83c26, 0xd85026, 0xf07225, 0xee7126, 0xec6c27, 0xe5612a, 0x000f15,
  0x000f15, 0x000f15, //
];

/// The outline of the mountain from left to right.
const _crest = [
  (-0.012, 0.678), (0.012, 0.67), (0.028, 0.6555), (0.037, 0.6465), //
  (0.047, 0.64), (0.06, 0.635), (0.0981, 0.6287), (0.109, 0.6259), //
  (0.125, 0.6216), (0.133, 0.6203), (0.139, 0.6207), (0.148, 0.6171), //
  (0.1575, 0.6143), (0.1655, 0.613), (0.1812, 0.6088), (0.1868, 0.605), //
  (0.199, 0.6008), (0.2168, 0.5966), (0.2225, 0.5934), (0.24, 0.5868), //
  (0.2555, 0.5814), (0.264, 0.576), (0.2765, 0.5699), (0.288, 0.5662), //
  (0.3125, 0.5595), (0.3205, 0.5556), (0.3403, 0.5492), (0.354, 0.541), //
  (0.3599, 0.5403), (0.3804, 0.5326), (0.3911, 0.5243), (0.4009, 0.5183), //
  (0.4058, 0.5172), (0.4175, 0.5104), (0.4224, 0.5047), (0.4282, 0.5007), //
  (0.4331, 0.4946), (0.4419, 0.4911), (0.4556, 0.4883), (0.4634, 0.4896), //
  (0.4712, 0.4887), (0.4868, 0.4901), (0.5103, 0.4882), (0.5229, 0.4901), //
  (0.5327, 0.4949), (0.5445, 0.51), (0.5505, 0.5165), (0.563, 0.5208), //
  (0.5775, 0.5307), (0.5874, 0.5365), (0.6138, 0.5478), (0.6255, 0.5549), //
  (0.6313, 0.5565), (0.642, 0.564), (0.6519, 0.5724), (0.6577, 0.5746), //
  (0.6685, 0.5836), (0.6765, 0.594), (0.697, 0.625), (0.74, 0.69), //
];

/// The point of [_crest] where the unlit side starts.
const _dusk = 32;

/// The last point of [_crest] on the lit side.
const _turn = 39;

/// The color of the slope right under the outline, by x.
const _rimStops = [
  (0.0, 0xc84329), (0.04, 0xdc5628), (0.09, 0xdd5728), (0.14, 0xd04b29), //
  (0.18, 0xc4412b), (0.215, 0xaf3924), (0.26, 0xa03524), (0.28, 0xa43323), //
  (0.31, 0x8c3020), (0.345, 0x7e2d1f), (0.365, 0x5a221c), (0.385, 0x431c18), //
  (0.42, 0x3a1d17), (0.442, 0x2e1b16), (0.4635, 0x1c1813), //
  (0.505, 0x041413), (0.7, 0x000f15), //
];

/// Where the columns of the body leave the outline, and how far down the
/// light reaches along each.
const _reach = [
  (-0.012, 0.25),
  (0.045, 0.28),
  (0.1, 0.295),
  (0.155, 0.295),
  (0.185, 0.305),
  (0.2325, 0.32),
  (0.262, 0.325),
  (0.305, 0.325),
  (0.352, 0.31),
  (0.378, 0.3),
  (0.405, 0.267),
  (0.45, 0.22),
  (0.51, 0.14), //
];

/// Where the rows of the body sit, as a share of the reach.
const _depths = [0.0, 0.11, 0.24, 0.4, 0.62, 1.0];

/// The light on the body, a line per row.
const _body = [
  0xbf3f28, 0xe15c29, 0xde5828, 0xd55029, 0xc74b28, 0xb63e25, 0xaa3c21,
  0x943320, 0x953b20, 0x60291b, 0x462317, 0x241914, 0x061513, //
  0x9d3421, 0xcc4829, 0xc54428, 0xb73b26, 0xa53524, 0x9c3322, 0x882f1f,
  0x762a1d, 0x68271c, 0x461f1b, 0x2b1a17, 0x1e1814, 0x041413, //
  0x742b1c, 0x983321, 0x9d3421, 0x8a3020, 0x7b2b1c, 0x742b1c, 0x6c281b,
  0x5e251a, 0x4c201b, 0x351d1b, 0x231816, 0x171613, 0x041413, //
  0x4e221d, 0x63281a, 0x6a291b, 0x69291c, 0x60271a, 0x59261b, 0x4d211b,
  0x491f1b, 0x391e1c, 0x2e1a18, 0x141613, 0x081512, 0x041413, //
  0x281b19, 0x321d1b, 0x341d1a, 0x3d1d1b, 0x3c1e1b, 0x3e1f1c, 0x3b1d1a,
  0x331d1a, 0x271b18, 0x1c1815, 0x051513, 0x011413, 0x041413, //
  0x001111, 0x001212, 0x001112, 0x011211, 0x011211, 0x011211, 0x021311,
  0x061412, 0x0a1513, 0x071513, 0x001214, 0x001016, 0x031314, //
];

C _solid(int rgb) => C(0xff000000 | rgb);

/// The value at [x] of a line straight from point to point of [points].
double _along(List<(double, double)> points, double x) {
  var i = 1;
  while (i < points.length - 1 && x > points[i].$1) {
    i++;
  }
  final (x0, y0) = points[i - 1];
  final (x1, y1) = points[i];
  return lerpD(y0, y1, (x - x0) / (x1 - x0));
}

/// The color of the rim at [x].
C _rimColor(double x) {
  var i = 1;
  while (i < _rimStops.length - 1 && x > _rimStops[i].$1) {
    i++;
  }
  final (x0, from) = _rimStops[i - 1];
  final (x1, to) = _rimStops[i];
  return mix(_solid(from), _solid(to), (x - x0) / (x1 - x0));
}

/// A smooth curve through evenly spaced [points].
Offset _through(List<Offset> points, double u) {
  final s = u * (points.length - 1);
  final i = s.floor().clamp(0, points.length - 2);
  final t = s - i;
  final b = points[i];
  final c = points[i + 1];
  final a = i > 0 ? points[i - 1] : b * 2 - c;
  final d = i + 2 < points.length ? points[i + 2] : c * 2 - b;
  return (b * 2 +
          (c - a) * t +
          (a * 2 - b * 5 + c * 4 - d) * (t * t) +
          (b * 3 - a - c * 3 + d) * (t * t * t)) *
      0.5;
}

/// The light and the shade of the ash.
const _lit = C(0xffff8b38);
const _shaded = C(0xffb42e1c);

/// Where the rows of ash start, down to the left, and where they end, around
/// the beam, from the upper border to the slope.
const _ashFrom = [
  Offset(0.195, 0.475),
  Offset(0.19, 0.515),
  Offset(0.19, 0.55),
  Offset(0.2, 0.575),
  Offset(0.215, 0.587),
  Offset(0.24, 0.583),
];
const _ashTo = [
  Offset(0.38, 0.248),
  Offset(0.45, 0.22),
  Offset(0.52, 0.225),
  Offset(0.53, 0.29),
  Offset(0.52, 0.375),
  Offset(0.5, 0.445),
];

/// How strongly the strokes of ash show.
const _ashDepth = 0.15;

final GalleryEntry alpenglowEntry = stillLayers(
  'Alpenglow',
  'A sky with one beam of light, faint strokes of ash in the glow, and a '
      'mountain whose rows follow its outline under a thin crisp rim.',
  (k) {
    final beam = k[0];
    final summit = k[1];
    final spill = k[2];

    // How far the summit rises, with the crater level, and the same with small
    // breaks that grow with the height.
    double rise(double x) =>
        summit * bell(math.max((x - 0.49).abs() - 0.04, 0), 0.105);
    double lift(double x) =>
        rise(x) * (1 + 0.05 * (noise(x * 47, 3) + noise(x * 90, 8) - 1));
    double crest(double x) => _along(_crest, x) - lift(x);

    // Half the width of the soft edge along the outline: a hair, and a
    // little more at the left end, where the outline fades away.
    double hair(double x) => lerpD(0.007, 0.00125, smooth((x - 0.03) / 0.07));

    // The columns of the sky close in on the beam at the top and stand
    // evenly again at the height of the summit.
    double lean(double x, double y) {
      const axis = 0.48;
      final p = lerpD(1, beam, 1 - smooth(y / 0.5));
      final side = x < axis ? axis : 1 - axis;
      final d = (x - axis).abs() / side;
      return axis + (x - axis).sign * side * math.pow(d, p);
    }

    final sky = surface(
      cols: _skyXs.length,
      rows: _skyYs.length,
      round: false,
      flow: true,
      bg: _night,
      at: (row, u) {
        final x = _skyXs[(u * (_skyXs.length - 1)).round()];
        final y = _skyYs[row];
        final sink = _skyTilt[row] * smooth((x - 0.58) / 0.42);
        final slant = x == _skyXs[_skyXs.length - 2] ? _skySlant[row] : 0;
        return Offset(lean(x, y) + slant, y + sink);
      },
      color: (row, col, _) => _solid(_sky[row * _skyXs.length + col]),
    );

    // Short thin flecks of light and shade that rake along the border of the
    // ash at the top and along the slope at the foot. Light and shade take
    // turns along the rows and across them, so every fleck stands alone. They
    // rise with the summit.
    const strokes = 17;
    const steps = 10;
    final ash = surface(
      cols: steps,
      rows: strokes,
      round: false,
      smoothColors: false,
      at: (row, u) {
        final col = (u * (steps - 1)).round();
        // Rows sit in close pairs, which gives a fleck one crisp side.
        final pair = row ~/ 2;
        final wander =
            0.5 * (hash(pair, 9) - 0.5) + 0.6 * (hash(pair, col + 40) - 0.5);
        final close = row.isEven ? 0.0 : -0.74;
        final v = (row + wander + close) / (strokes - 1);
        final slide =
            0.7 * (hash(pair, 4) - 0.5) + 0.6 * (hash(pair, col + 80) - 0.5);
        final s = (u + slide / (steps - 1)).clamp(0.0, 1.0);
        final p = Offset.lerp(_through(_ashFrom, v), _through(_ashTo, v), s)!;
        final bow = 0.05 * (1 - v) * s * (1 - s);
        return p - Offset(0.5 * bow, bow + rise(p.dx));
      },
      color: (row, col, u) {
        if (row == 0 || row == strokes - 1 || col == 0 || col == steps - 1) {
          return fade(_lit, 0);
        }
        final v = row / strokes;
        final ends = smooth(u / 0.25) * smooth((1 - u) / lerpD(0.15, 0.35, v));
        final glow =
            0.13 * math.pow(1 - v, 2.5) * (0.4 + 1.2 * hash(row, col + 20));
        final stroke =
            _ashDepth * smooth(0.4 + v) * (0.1 + 0.9 * hash(row, col));
        final lit = (row + col).isEven;
        final light = (glow + (lit ? stroke : -stroke)) * ends;
        return light > 0 ? fade(_lit, light) : fade(_shaded, -light);
      },
    );

    // A far ridge, sinking into the haze on the right.
    final ridge = surface(
      cols: 3,
      rows: 3,
      at: (row, u) {
        final x = lerpD(0.64, 0.78, u);
        final y = 0.575 + 0.5 * (x - 0.64) - math.min(lift(x), 0);
        return Offset(x, row == 2 ? 0.69 : y + (row == 0 ? -0.003 : 0.003));
      },
      color: (row, col, _) =>
          fade(const C(0xff04110f), row == 1 ? const [0.3, 0.5, 0.0][col] : 0),
    );

    // One stretch of the outline with a crisp edge: a clear row, a row of
    // color, and a last row placed and colored by the caller.
    OMeshRect edge(
      List<(double, double)> points, {
      required double Function(double x) foot,
      required double Function(double x) show,
      required Color Function(Color color) end,
    }) {
      final x0 = points.first.$1;
      final x1 = points.last.$1;
      return surface(
        cols: points.length,
        rows: 3,
        round: false,
        us: [for (final p in points) (p.$1 - x0) / (x1 - x0)],
        at: (row, u) {
          final x = lerpD(x0, x1, u);
          return Offset(
            x,
            switch (row) {
              0 => crest(x) - hair(x),
              1 => crest(x) + hair(x),
              _ => foot(x),
            },
          );
        },
        color: (row, col, _) {
          final x = points[col].$1;
          final color = fade(_rimColor(x), show(x));
          return switch (row) {
            0 => fade(color, 0),
            1 => color,
            _ => end(color),
          };
        },
      );
    }

    // The unlit side of the mountain, down to the bottom.
    final shade = edge(
      _crest.sublist(_dusk),
      foot: (_) => 1.02,
      show: (_) => 1,
      end: (_) => _night,
    );

    // The rim of the lit side, which fades out over the body and at both ends.
    final rim = edge(
      _crest.sublist(0, _turn + 1),
      foot: (x) => crest(x) + hair(x) + 0.031,
      show: (x) => smooth((x - 0.012) / 0.045) * smooth((0.4634 - x) / 0.03),
      end: (color) => fade(color, 0),
    );

    // The lit slope. Its columns run down to the left, so its creases do too,
    // and stand steeper under a high summit.
    final rake = 1.05 - 5 * math.max(summit, 0);
    final body = surface(
      cols: _reach.length,
      rows: _depths.length + 1,
      us: [
        for (final (x, _) in _reach)
          (x - _reach.first.$1) / (_reach.last.$1 - _reach.first.$1),
      ],
      round: false,
      at: (row, u) {
        final x = lerpD(_reach.first.$1, _reach.last.$1, u);
        final reach = _along(_reach, x);
        Offset point(double share) {
          final depth =
              0.005 * smooth((x - 0.08) / 0.1) + share * reach * spill;
          final slant = rake * (1 - smooth((x - 0.37) / 0.13));
          return Offset(x - slant * depth, crest(x) + depth);
        }

        if (row < _depths.length) return point(_depths[row]);
        final last = point(1);
        return Offset(last.dx, math.max(1.02, last.dy + 0.02));
      },
      color: (row, col, _) {
        if (row == _depths.length) return _night;
        final color = _solid(_body[row * _reach.length + col]);
        // The top of the slope melts into the glow at the left end and into
        // the shade at the right end.
        final clear = col < 2 || col > _reach.length - 3;
        return row == 0 && clear ? fade(color, 0) : color;
      },
    );

    // Three birds, a few pixels wide: the x, the y and the depth of the left
    // tip, the middle and the right tip of each.
    const flock = [
      (0.8783, 0.4920, 0.0010),
      (0.8808, 0.4926, 0.0024),
      (0.8834, 0.4940, 0.0012),
      (0.8816, 0.4898, 0.0010),
      (0.8846, 0.4906, 0.0030),
      (0.8874, 0.4910, 0.0024),
      (0.8868, 0.4886, 0.0014),
      (0.8890, 0.4882, 0.0028),
      (0.8914, 0.4886, 0.0020),
    ];
    final birds = grid(
      flock.length,
      2,
      straight: true,
      at: (c, r) => (flock[c].$1, flock[c].$2 + r * flock[c].$3),
      color: (c, _) => C(c % 3 == 1 ? 0xfffbeee2 : 0x99fbeee2),
    );

    return [sky, ash, ridge, shade, body, rim, birds];
  },
  knobs: const [
    Knob('Beam', 1, min: 0.6, max: 1.6),
    Knob('Summit', 0, min: -0.04, max: 0.12),
    Knob('Spill', 1, min: 0.45, max: 1.7),
  ],
);

/// The grain every mesh of the example is drawn with.
const alpenglowGrain = OMeshGrain(
  amount: 0.02,
  scatter: 0,
  shadows: 0.5,
  midtones: 1,
  highlights: 0.7,
);
