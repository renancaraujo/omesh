import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const summitGrain = OMeshGrain(
  amount: 0.026,
  scatter: 0.8,
  shadows: 0.5,
  highlights: 0.6,
);

final GalleryEntry summitEntry = stillLayers(
  'Summit',
  'A sky of slanted rows, one color each, under a dark blue peak with fine '
      'strands of light down its flank and a small crisp cap.',
  (k) => [
    _sky(k[0]),
    _peak(),
    _flankLight(k[2]),
    _strands(k[2]),
    _shoulder(k[2]),
    _cap(k[1]),
  ],
  knobs: const [
    Knob('Afterglow', 1, min: 0.6, max: 1.5),
    Knob('Snow', 1, min: 0.4, max: 2),
    Knob('Flank light', 1, min: 0.35, max: 2.5),
  ],
);

/// A smooth curve through [keys], given as (position, value) in order.
double _through(List<(double, double)> keys, double t) {
  if (t <= keys.first.$1) return keys.first.$2;
  if (t >= keys.last.$1) return keys.last.$2;
  var i = 0;
  while (t > keys[i + 1].$1) {
    i++;
  }
  double slope(int j) {
    final a = keys[math.max(j - 1, 0)];
    final b = keys[math.min(j + 1, keys.length - 1)];
    return (b.$2 - a.$2) / (b.$1 - a.$1);
  }

  final (x0, y0) = keys[i];
  final (x1, y1) = keys[i + 1];
  final h = x1 - x0;
  final s = (t - x0) / h;
  final m = 1 - s;
  return y0 * (1 + 2 * s) * m * m +
      slope(i) * h * s * m * m +
      y1 * s * s * (3 - 2 * s) -
      slope(i + 1) * h * s * s * m;
}

// The sky ---------------------------------------------------------------

/// How much higher a row is at the right edge than at the left.
const _tilt = 0.0715;

/// Where the last light of the sky ends, at the left edge.
const _horizon = 0.535;

const _night = C(0xff000700);

/// The sky from the top down: heights at the left edge, and their colors.
const _light = <(double, C)>[
  (0.00, C(0xff457bc4)),
  (0.04, C(0xff5089c9)),
  (0.08, C(0xff6995ce)),
  (0.12, C(0xff8c9dd0)),
  (0.20, C(0xffd4b6d7)),
  (0.24, C(0xffecbfd7)),
  (0.28, C(0xfff7c6cf)),
  (0.31, C(0xfffbc5cb)),
  (0.335, C(0xfffbc1c1)),
  (0.36, C(0xfffbb5ab)),
  (0.385, C(0xfffb9b7a)),
  (0.41, C(0xfffc7c48)),
  (0.435, C(0xfffc552c)),
  (0.4485, C(0xfff83e2b)),
  (0.4615, C(0xffe22829)),
  (0.4815, C(0xffa21324)),
  (0.4965, C(0xff680d1a)),
  (0.5115, C(0xff350e0d)),
  (0.525, C(0xff180f0a)),
  (0.55, C(0xff050d05)),
  (0.65, _night),
];

/// Two columns, one color a row, over the dark of the night. [glow]
/// stretches the light up from the horizon; the first row is a deeper blue
/// that fills what is left above it.
OMeshRect _sky(double glow) {
  double height(double y) =>
      y < _horizon ? _horizon - (_horizon - y) * glow : y;
  return grid(
    2,
    _light.length + 1,
    straight: true,
    smoothColors: false,
    bg: _night,
    at: (c, r) {
      if (r == 0) return (c.toDouble(), math.min(0, height(0)) - 0.1);
      final y = _light[r - 1].$1;
      return (c.toDouble(), height(y) - _tilt * c);
    },
    color: (_, r) => r == 0 ? const C(0xff2f62b4) : _light[r - 1].$2,
  );
}

// The peak --------------------------------------------------------------

/// The left flank: heights, and how far right the edge is there.
const _flankKeys = [
  (0.497, 0.383),
  (0.51, 0.3745),
  (0.54, 0.357),
  (0.58, 0.336),
  (0.62, 0.319),
  (0.66, 0.301),
  (0.70, 0.278),
  (0.75, 0.252),
  (0.80, 0.228),
  (0.85, 0.202),
  (0.90, 0.170),
  (0.93, 0.1485),
  (0.95, 0.138),
  (1.02, 0.103),
];

double _flank(double y) => _through(_flankKeys, y);

/// The skyline of the peak, from the left shoulder to the right edge.
const _ridgeKeys = [
  (0.383, 0.497),
  (0.41, 0.486),
  (0.433, 0.473),
  (0.45, 0.480),
  (0.59, 0.482),
  (0.61, 0.482),
  (0.66, 0.500),
  (0.72, 0.525),
  (0.80, 0.565),
  (0.90, 0.61),
  (1.02, 0.65),
];

double _ridge(double x) => _through(_ridgeKeys, x);

/// Where the columns of the peak start on the ridge and where they end.
const _tops = [0.383, 0.391, 0.405, 0.44, 0.51, 0.61, 0.70, 0.82, 1.02];
const _feet = [0.105, 0.143, 0.18, 0.24, 0.38, 0.55, 0.69, 0.84, 1.02];

/// How far down the peak its rows lie.
const _downs = [0.0, 0.06, 0.15, 0.27, 0.63, 0.815, 1.0];

/// The colors of the peak, one line of columns for each of its rows.
const _peakColors = [
  [
    0x040f1b, 0x040f1d, 0x05102c, 0x05102c, 0x020b13, //
    0x051224, 0x020c0f, 0x010a07, 0x01090d,
  ],
  [
    0x060e20, 0x030e18, 0x010c13, 0x010b0c, 0x020b14, //
    0x020c1a, 0x020a12, 0x010a0b, 0x020911,
  ],
  [
    0x050e21, 0x030c18, 0x020b0f, 0x020a0d, 0x020a18, //
    0x030c1e, 0x030b17, 0x020a10, 0x020916,
  ],
  [
    0x051026, 0x040e22, 0x030b18, 0x030a17, 0x050d1e, //
    0x050d1f, 0x040b1c, 0x030a16, 0x030a1a,
  ],
  [
    0x040d1f, 0x05133b, 0x041031, 0x050f2e, 0x041236, //
    0x041135, 0x05102c, 0x050e1f, 0x040e24,
  ],
  [
    0x040d20, 0x061136, 0x081542, 0x07163f, 0x09174a, //
    0x061440, 0x051437, 0x050f2d, 0x050f2b,
  ],
  [
    0x030c1e, 0x040d26, 0x0a184d, 0x0b194c, 0x0a1b5e, //
    0x0b1950, 0x06143c, 0x031033, 0x060f30,
  ],
];

/// A point of the peak: [column] along the ridge, [down] from the ridge to
/// the foot. Every column bends the way the flank does.
Offset _onPeak(int column, double down) {
  final top = _tops[column];
  final start = _ridge(top);
  final y = lerpD(start, 1.02, down);
  final bend = (_flank(y) - _flank(start)) / (_flank(1.02) - _flank(start));
  return Offset(lerpD(top, _feet[column], bend), y);
}

/// The dark body. Its first column and its first row are see-through: the
/// flank is crisp, and the ridge softens more and more to the right.
OMeshRect _peak() => surface(
      cols: _tops.length + 1,
      rows: _downs.length + 1,
      round: false,
      flow: true,
      smoothColors: false,
      at: (row, u) {
        final c = (u * _tops.length).round();
        final p = _onPeak(math.max(c - 1, 0), _downs[math.max(row - 1, 0)]);
        final far = smooth((p.dx - 0.6) / 0.3);
        return Offset(
          c == 0
              ? p.dx - 0.0035
              : c == 1
                  ? p.dx + 0.001
                  : p.dx,
          row == 0
              ? p.dy - lerpD(0.004, 0.12, far)
              : p.dy + lerpD(0.004, 0.02, far) * (1 - _downs[row - 1]),
        );
      },
      color: (row, col, _) {
        final color = C(
          0xff000000 | _peakColors[math.max(row - 1, 0)][math.max(col - 1, 0)],
        );
        return row == 0 || col == 0 ? fade(color, 0) : color;
      },
    );

/// One height of the light on the flank: how far in from the edge the light
/// has its crest and where it ends, then how strong it is on the edge and at
/// its peak on the crest.
typedef _Glow = ({
  double y,
  double crest,
  double end,
  double edge,
  double peak,
});

const _glows = <_Glow>[
  (y: 0.505, crest: 0.001, end: 0.003, edge: 0.0, peak: 0.0),
  (y: 0.54, crest: 0.002, end: 0.0065, edge: 0.05, peak: 0.19),
  (y: 0.60, crest: 0.004, end: 0.013, edge: 0.05, peak: 0.22),
  (y: 0.66, crest: 0.009, end: 0.026, edge: 0.02, peak: 0.13),
  (y: 0.74, crest: 0.015, end: 0.045, edge: 0.0, peak: 0.06),
  (y: 0.84, crest: 0.016, end: 0.055, edge: 0.01, peak: 0.05),
  (y: 0.93, crest: 0.035, end: 0.080, edge: 0.0, peak: 0.05),
  (y: 1.02, crest: 0.070, end: 0.130, edge: 0.0, peak: 0.07),
];

const _blue = C(0xff1a37a2);

/// The soft light under the strands: a narrow streak near the skyline that
/// widens and moves in from the edge on its way down.
OMeshRect _flankLight(double light) => surface(
      cols: 3,
      rows: _glows.length,
      round: false,
      flow: true,
      at: (row, u) {
        final glow = _glows[row];
        final inward = [-0.001, glow.crest, glow.end][(u * 2).round()];
        return Offset(_flank(glow.y) + inward, glow.y);
      },
      color: (row, col, _) => fade(
        _blue,
        [_glows[row].edge, _glows[row].peak, 0.0][col] * light,
      ),
    );

/// The line the brightest strands follow: along the edge near the skyline,
/// then in from it where the foot of the peak flares out.
const _crestKeys = [
  (0.51, 0.376),
  (0.60, 0.334),
  (0.70, 0.290),
  (0.80, 0.240),
  (0.90, 0.192),
  (1.03, 0.139),
];

/// How far right of the crest the strands reach: heights, and widths.
const _reachKeys = [(0.56, 0.10), (0.80, 0.17), (1.03, 0.25)];

/// One strand of light: its place across the flank (-1 on the edge, 0 on the
/// crest, 1 at the full reach), the height it starts at, how far the dark
/// after it lies on the way to the next strand, and how strong it is at four
/// heights on its way down.
typedef _Strand = ({
  double at,
  double from,
  double gap,
  List<double> light,
});

const _strandList = <_Strand>[
  (at: -0.95, from: 0.57, gap: 0.20, light: [0.02, 0.05, 0.16, 0.24]),
  (at: -0.45, from: 0.57, gap: 0.75, light: [0.05, 0.12, 0.05, 0.12]),
  (at: -0.10, from: 0.57, gap: 0.65, light: [0.12, 0.22, 0.28, 0.10]),
  (at: 0.00, from: 0.58, gap: 0.45, light: [0.14, 0.36, 0.36, 0.18]),
  (at: 0.045, from: 0.60, gap: 0.75, light: [0.16, 0.22, 0.12, 0.34]),
  (at: 0.070, from: 0.60, gap: 0.30, light: [0.12, 0.24, 0.20, 0.22]),
  (at: 0.115, from: 0.62, gap: 0.70, light: [0.12, 0.08, 0.24, 0.32]),
  (at: 0.137, from: 0.63, gap: 0.30, light: [0.08, 0.16, 0.07, 0.28]),
  (at: 0.185, from: 0.65, gap: 0.45, light: [0.08, 0.05, 0.13, 0.08]),
  (at: 0.250, from: 0.68, gap: 0.25, light: [0.05, 0.13, 0.22, 0.22]),
  (at: 0.33, from: 0.71, gap: 1.0, light: [0.02, 0.05, 0.08, 0.04]),
];

/// Fine strands of light that run nearly along the flank, one column each,
/// with a darker column in every gap. A gap that lies close to a strand makes
/// that side of it crisp and lets the other side fade.
OMeshRect _strands(double light) {
  final last = 2 * _strandList.length;

  // The place, the start and the light of a column. The first and the last
  // are clear.
  (double, double, List<double>?) column(int col) {
    if (col == 0) return (-1.02, _strandList.first.from, null);
    final strand = _strandList[(col - 1) ~/ 2];
    if (col.isOdd) return (strand.at, strand.from, strand.light);
    if (col == last) return (0.44, strand.from, null);
    final next = _strandList[col ~/ 2];
    return (
      lerpD(strand.at, next.at, strand.gap),
      lerpD(strand.from, next.from, strand.gap),
      [
        for (var i = 0; i < 4; i++)
          0.35 * math.min(strand.light[i], next.light[i]),
      ],
    );
  }

  return surface(
    cols: last + 1,
    rows: 5,
    round: false,
    flow: true,
    smoothColors: false,
    at: (row, u) {
      final (at, from, _) = column((u * last).round());
      final y = lerpD(from, 1.03, row / 4);
      final crest = _through(_crestKeys, y);
      return Offset(
        at < 0
            ? lerpD(crest, _flank(y), -at)
            : crest + at * _through(_reachKeys, y),
        y,
      );
    },
    color: (row, col, _) {
      final strengths = column(col).$3;
      if (row == 0 || strengths == null) return fade(_blue, 0);
      return fade(_blue, strengths[row - 1] * light);
    },
  );
}

/// One column of the shoulder: the skyline, the fold where the slope turns
/// down and the arc its light ends in, then how strong the light is at each.
typedef _Slope = ({
  double x,
  double ridge,
  double fold,
  double arc,
  double onRidge,
  double onFold,
  double onArc,
});

const _slopes = <_Slope>[
  (
    x: 0.383, ridge: 0.497, fold: 0.502, arc: 0.520, //
    onRidge: 0.3, onFold: 0.05, onArc: 0,
  ),
  (
    x: 0.395, ridge: 0.492, fold: 0.503, arc: 0.538, //
    onRidge: 1, onFold: 0.12, onArc: 0,
  ),
  (
    x: 0.413, ridge: 0.485, fold: 0.501, arc: 0.525, //
    onRidge: 1, onFold: 0.14, onArc: 0.13,
  ),
  (
    x: 0.435, ridge: 0.473, fold: 0.498, arc: 0.511, //
    onRidge: 0.8, onFold: 0.18, onArc: 0.32,
  ),
  (
    x: 0.474, ridge: 0.4845, fold: 0.492, arc: 0.4955, //
    onRidge: 0, onFold: 0, onArc: 0,
  ),
];

/// The slope left of the cap: lit under the skyline, then a dimmer stretch
/// that ends in a faint arc. It stops brightening when [light] reaches 1.6.
OMeshRect _shoulder(double light) => grid(
      _slopes.length,
      5,
      straight: true,
      smoothColors: false,
      at: (c, r) {
        final slope = _slopes[c];
        final y = switch (r) {
          0 => slope.ridge - 0.002,
          1 => slope.ridge + 0.003,
          2 => slope.fold,
          3 => lerpD(slope.fold, slope.arc, 0.88),
          _ => slope.arc,
        };
        return (slope.x, y);
      },
      color: (c, r) {
        final slope = _slopes[c];
        final strength = switch (r) {
          1 => slope.onRidge,
          2 => slope.onFold,
          3 => slope.onArc,
          _ => 0.0,
        };
        return fade(
          const C(0xff0c1548),
          0.8 * strength * math.min(light, 1.6),
        );
      },
    );

// The cap ---------------------------------------------------------------

/// Columns of the cap: x, the upper edge, the lower edge, and the colors
/// just under the one, in between, and just over the other.
const _capColumns = <(double, double, double, C, C, C)>[
  (0.4330, 0.4709, 0.4709, C(0xff3a55b8), C(0xff2c48a8), C(0xff1a2c80)),
  (0.446, 0.4738, 0.4810, C(0xff4872d8), C(0xff3468d4), C(0xff1a44b0)),
  (0.460, 0.4758, 0.4910, C(0xff4276d8), C(0xff3572de), C(0xff1f50c0)),
  (0.473, 0.4765, 0.4952, C(0xff4175d6), C(0xff3876da), C(0xff2a62d0)),
  (0.490, 0.4768, 0.4925, C(0xff4a74d2), C(0xff3979d9), C(0xff3f7ad8)),
  (0.512, 0.4733, 0.4982, C(0xff3464d2), C(0xff3273d8), C(0xff5682de)),
  (0.530, 0.4718, 0.4988, C(0xff3464d2), C(0xff3f78dc), C(0xff6e94ea)),
  (0.550, 0.4762, 0.5008, C(0xff5480de), C(0xff5a88e2), C(0xff5a88e4)),
  (0.567, 0.4785, 0.5050, C(0xff648fe4), C(0xff5a88e2), C(0xff2e6ad8)),
  (0.583, 0.4784, 0.4950, C(0xff608ee2), C(0xff4478da), C(0xff2050bc)),
  (0.6, 0.4794, 0.4794, C(0xff4a68a8), C(0xff304c90), C(0xff1c3478)),
];

final List<(double, double)> _capTop = [
  for (final c in _capColumns) (c.$1, c.$2),
];
final List<(double, double)> _capFoot = [
  for (final c in _capColumns) (c.$1, c.$3),
];

/// Where the snow comes down as it grows past its usual size, and how far:
/// uneven, and furthest right of the middle.
const _runs = [
  (0.433, 0.0),
  (0.452, 0.012),
  (0.470, 0.019),
  (0.492, 0.016),
  (0.520, 0.021),
  (0.545, 0.022),
  (0.566, 0.020),
  (0.583, 0.017),
  (0.6, 0.0),
];

/// The cap: a crisp upper edge that ends in a point on either side, and a
/// lower one that sinks into deep blue. [snow] is how far down it comes;
/// past its usual size it runs down the slope with a softer end.
OMeshRect _cap(double snow) {
  final from = _capColumns.first.$1;
  final to = _capColumns.last.$1;
  final grown = math.max<double>(snow - 1, 0);
  return surface(
    cols: _capColumns.length,
    rows: 6,
    us: [for (final c in _capColumns) (c.$1 - from) / (to - from)],
    smoothColors: false,
    at: (row, u) {
      final x = lerpD(from, to, u);
      final top = _through(_capTop, x);
      final foot = _through(_capFoot, x);
      final low =
          lerpD(top, foot, math.min(snow, 1)) + grown * _through(_runs, x);
      // The rims thin out toward the two tips.
      final slim = lerpD(0.25, 1, smooth(math.min(u, 1 - u) / 0.08));
      final sink = slim * (1 + 1.5 * grown);
      final inner = math.max(top, low - 0.002 * sink);
      return Offset(
        x,
        switch (row) {
          0 => top - 0.0018 * slim,
          1 => top,
          2 => lerpD(top, inner, 0.5),
          3 => inner,
          4 => low + 0.0008 * sink,
          _ => low + 0.005 * sink,
        },
      );
    },
    color: (row, col, _) {
      final (_, _, _, upper, middle, lower) = _capColumns[col];
      return switch (row) {
        0 => fade(upper, 0),
        1 => upper,
        2 => middle,
        3 => lower,
        4 => fade(const C(0xff0f3796), 0.85),
        _ => fade(const C(0xff0a1f66), 0),
      };
    },
  );
}
