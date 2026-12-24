import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

/// The grain every mesh of the example is drawn with.
const brushstrokeGrain = OMeshGrain(
  amount: 0.03,
  scatter: 0.6,
  midtones: 1,
  highlights: 0.15,
);

/// The size the points below are measured in.
const _w = 816.0;
const _h = 1456.0;

const _paper = C(0xfffcfaf8);

/// The cut where the stroke is narrowest.
const _knot = 7;

/// A cut across the stroke: a curve from [a] to [b] pulled toward [c], where
/// the strands of [_keys] cross it, and the color of each of [_rows] there.
class _Cut {
  const _Cut(this.a, this.c, this.b, this.strands, this.colors);

  final Offset a;
  final Offset c;
  final Offset b;
  final List<double> strands;
  final List<int> colors;

  Offset point(double t) =>
      a * ((1 - t) * (1 - t)) + c * (2 * t * (1 - t)) + b * (t * t);
}

/// The strands each cut gives a place to. A strand is a number from 0, on the
/// upper left, to 1, on the lower right.
const List<double> _keys = [
  0, 0.11, 0.185, 0.23, 0.32, 0.4, 0.54, 0.625, 0.74, 0.86, 0.93, 0.965, 1, //
];

/// The strands the body has rows on.
const List<double> _rows = [
  0, 0.11, 0.185, 0.23, 0.32, 0.4, 0.54, 0.625, 0.68, 0.74, 0.8, 0.86, //
  0.885, 0.93, 0.965, 1, //
];

/// The cuts across the stroke, from the right end to the left.
const _cuts = [
  _Cut(
    Offset(820, 74),
    Offset(820, 396),
    Offset(820, 718),
    [
      0, 0.135, 0.225, 0.279, 0.358, 0.421, 0.532, //
      0.603, 0.69, 0.772, 0.835, 0.92, 1.03, //
    ],
    [
      0xfcf8f5,
      0xfbf6f0,
      0xfcf3ed,
      0xfaf0e7,
      0xf9ede3,
      0xf7e7db,
      0xf1ceb7,
      0xedb99c,
      0xe5ab8a,
      0xc97a5a,
      0xc57555,
      0xe2ab8a,
      0xebc9af,
      0xf0e1d2,
      0xf9f0e7,
      0xfbf7f4,
    ],
  ),
  _Cut(
    Offset(690, 90),
    Offset(748, 350),
    Offset(752, 705),
    [
      0, 0.174, 0.293, 0.364, 0.444, 0.499, 0.591, //
      0.648, 0.728, 0.816, 0.87, 0.93, 1.03, //
    ],
    [
      0xfcf8f5,
      0xfbf6f0,
      0xfbf1ea,
      0xf9ebe1,
      0xf7e5d9,
      0xf3ddcd,
      0xedbb9e,
      0xe49371,
      0xcc7f5f,
      0x964831,
      0x873825,
      0xcd8c6b,
      0xe3b99a,
      0xf0dbc7,
      0xf9ede4,
      0xfbf6f2,
    ],
  ),
  _Cut(
    Offset(600, 130),
    Offset(659, 410),
    Offset(718, 690),
    [
      0.02, 0.192, 0.309, 0.379, 0.454, 0.504, 0.59, //
      0.64, 0.723, 0.815, 0.875, 0.93, 1.02, //
    ],
    [
      0xfcf8f5,
      0xfaf5f0,
      0xfaefe7,
      0xf8e5da,
      0xf5dbc8,
      0xebc4ab,
      0xe19775,
      0xc64c3a,
      0x85321f,
      0x40160c,
      0x33100a,
      0xb87053,
      0xd9a483,
      0xefd4c0,
      0xf9ebe2,
      0xf9f4f0,
    ],
  ),
  _Cut(
    Offset(432, 238),
    Offset(546, 461),
    Offset(660, 684),
    [
      0.026, 0.218, 0.349, 0.427, 0.503, 0.55, 0.631, //
      0.677, 0.752, 0.84, 0.893, 0.94, 1.02, //
    ],
    [
      0xfcf8f5,
      0xfaf4f1,
      0xfaeae1,
      0xf5d8c5,
      0xeec2aa,
      0xde9272,
      0x913628,
      0x5c0e0b,
      0x250d05,
      0x0d0b01,
      0x150a02,
      0x984b34,
      0xd59274,
      0xedcdb6,
      0xf8eadf,
      0xfcf4ef,
    ],
  ),
  _Cut(
    Offset(308, 352),
    Offset(526, 542),
    Offset(640, 693),
    [
      0, 0.19, 0.322, 0.4, 0.469, 0.508, 0.578, //
      0.624, 0.7, 0.782, 0.85, 0.92, 1.02, //
    ],
    [
      0xfef9f6,
      0xfaf4f0,
      0xfaeadf,
      0xf3cab2,
      0xe8a286,
      0xd2775b,
      0x6b1d19,
      0x340803,
      0x140800,
      0x010801,
      0x0f0a01,
      0x6f2c1e,
      0xc8795c,
      0xeeceb5,
      0xf8ebe2,
      0xfbf6f0,
    ],
  ),
  _Cut(
    Offset(215, 492),
    Offset(478, 626),
    Offset(613, 699.5),
    [
      0, 0.245, 0.343, 0.408, 0.46, 0.489, 0.545, //
      0.584, 0.658, 0.742, 0.82, 0.89, 1, //
    ],
    [
      0xfef9f6,
      0xfbf5f0,
      0xf9e2d2,
      0xeca783,
      0xce5842,
      0x982825,
      0x630f0f,
      0x2c0803,
      0x130800,
      0x030701,
      0x0c0a01,
      0x73291d,
      0xd28b6c,
      0xf2d9c4,
      0xf9ebe1,
      0xfcf3ed,
    ],
  ),
  _Cut(
    Offset(238, 774),
    Offset(412, 700),
    Offset(606, 704),
    [
      0, 0.225, 0.305, 0.37, 0.435, 0.47, 0.525, //
      0.559, 0.611, 0.67, 0.77, 0.86, 1, //
    ],
    [
      0xfbf7f4,
      0xfcf4ee,
      0xfbdfce,
      0xfcbb97,
      0xec6243,
      0xb2151c,
      0x530405,
      0x320400,
      0x5c0306,
      0x250502,
      0x340d07,
      0x993c2d,
      0xe4a182,
      0xf1d5c0,
      0xf8eae1,
      0xfcf5ef,
    ],
  ),
  _Cut(
    Offset(256, 818),
    Offset(394, 780.5),
    Offset(610, 722),
    [
      -0.03, 0.225, 0.335, 0.42, 0.485, 0.506, 0.541, //
      0.563, 0.578, 0.6, 0.735, 0.8, 0.94, //
    ],
    [
      0xfcf8f5,
      0xfcf5f0,
      0xfce2d5,
      0xfdb68f,
      0xf75c40,
      0xde1825,
      0xb60417,
      0xb40918,
      0xbf0d1c,
      0xc8141f,
      0xd02125,
      0xd32a2b,
      0xe87256,
      0xf3d2ba,
      0xf9e8db,
      0xfcf6f0,
    ],
  ),
  _Cut(
    Offset(272, 833),
    Offset(400, 849.5),
    Offset(610, 745),
    [
      -0.08, 0.21, 0.295, 0.355, 0.41, 0.445, 0.482, //
      0.507, 0.546, 0.6, 0.71, 0.775, 0.91, //
    ],
    [
      0xfcf8f5,
      0xfdf5f0,
      0xfde6da,
      0xfbc4a2,
      0xf9503a,
      0xf30923,
      0xec0822,
      0xef0a23,
      0xf10c26,
      0xef1428,
      0xe9282d,
      0xe83832,
      0xee7151,
      0xf5ceb4,
      0xf8e6da,
      0xfcf4f1,
    ],
  ),
  _Cut(
    Offset(232, 850),
    Offset(415, 887),
    Offset(502, 974),
    [
      0.09, 0.19, 0.258, 0.297, 0.338, 0.357, 0.392, //
      0.422, 0.458, 0.53, 0.65, 0.74, 0.92, //
    ],
    [
      0xfbf7f4,
      0xfdf2ec,
      0xfde3d6,
      0xfac2a5,
      0xfb543f,
      0xf81a28,
      0xf71529,
      0xf71627,
      0xf91f2c,
      0xf52d2b,
      0xf74c3a,
      0xf6704c,
      0xf9a17b,
      0xf9ceb5,
      0xfbe5d7,
      0xfcf5ee,
    ],
  ),
  _Cut(
    Offset(228, 867),
    Offset(308, 1002),
    Offset(388, 1137),
    [
      -0.02, 0.125, 0.2, 0.247, 0.28, 0.298, 0.322, //
      0.343, 0.385, 0.445, 0.6, 0.71, 0.92, //
    ],
    [
      0xfcf8f5,
      0xfcefe8,
      0xfcdccb,
      0xfcb18b,
      0xf86947,
      0xfa7952,
      0xfa9469,
      0xf98f64,
      0xfa936a,
      0xfb9d76,
      0xfbad87,
      0xfbb68f,
      0xfbc5a6,
      0xfbdbc7,
      0xfcebe1,
      0xfbf6f0,
    ],
  ),
  _Cut(
    Offset(130, 930),
    Offset(180, 1065),
    Offset(230, 1200),
    [
      -0.1, 0.08, 0.16, 0.205, 0.26, 0.297, 0.345, //
      0.415, 0.49, 0.57, 0.72, 0.87, 1.05, //
    ],
    [
      0xfdf5f1,
      0xfdebe4,
      0xfbdfcd,
      0xfddac5,
      0xfabfa0,
      0xfccbb2,
      0xfcd9c5,
      0xfbd5bf,
      0xfcd5be,
      0xfbd9c5,
      0xfbdbc7,
      0xfce1d2,
      0xfbe4d6,
      0xfceadf,
      0xfdf0e8,
      0xf9f4f0,
    ],
  ),
  _Cut(
    Offset(-24, 900),
    Offset(-24, 1125),
    Offset(-24, 1350),
    [
      0, 0.12, 0.19, 0.232, 0.284, 0.325, 0.395, //
      0.453, 0.52, 0.59, 0.74, 0.87, 1, //
    ],
    [
      0xfbf6f0,
      0xfaf1ea,
      0xfcebe1,
      0xfde1d4,
      0xfcdcc9,
      0xfbd8c6,
      0xfae4d8,
      0xfae7da,
      0xfbeadf,
      0xfcece4,
      0xfbeee6,
      0xfcefe7,
      0xfcefe7,
      0xfcf3ec,
      0xf9f4f0,
      0xfcf5f2,
    ],
  ),
];

/// The strands of the lobe, from the crease at the knot to its outer rim.
const List<double> _lobeRows = [0, 0.18, 0.34, 0.5, 0.64, 0.8, 1];

/// The color of each strand of the lobe, from the knot down.
const _lobeColors = [
  [0xbf101a, 0xd81123, 0xdc081e, 0xf20d26, 0xf20f26, 0xf91328],
  [0xbb101b, 0xd61121, 0xdc081e, 0xf10d26, 0xf20f27, 0xf91528],
  [0xbb131c, 0xd01d25, 0xcd1822, 0xeb2b2e, 0xf53733, 0xf94b39],
  [0xb6141c, 0xce302b, 0xde4336, 0xe85440, 0xf57653, 0xf97e57],
  [0xb6161d, 0xd4483a, 0xe87256, 0xee8462, 0xf59c77, 0xf8a17a],
  [0xb1161b, 0xd96248, 0xf3b99b, 0xf4c4a7, 0xf7c4a4, 0xf8bf9d],
  [0xac151a, 0xe78563, 0xf6d6c1, 0xf8e2d3, 0xf8decb, 0xf8d9c6],
];

/// The hairs of the red end.
const List<(double, double)> _tail = [
  (0.236, 0), (0.25, 0.8), (0.262, 0), (0.276, 0.45), (0.29, -0.3), //
  (0.318, 0.75), (0.332, 0), (0.345, 0.25), (0.357, -0.3), (0.38, 0.7), //
  (0.392, 0), (0.405, 0.35), (0.42, 0), (0.5, -0.15), (0.545, 0.75), //
  (0.56, 0), (0.6, -0.1), (0.63, 0.5), (0.645, 0), (0.7, 0.2), (0.72, 0), //
  (0.8, -0.1), (0.9, 0), (0.912, 0.18), (0.922, -0.2), (0.94, 0), //
];

/// The hairs above the black end, with a lone one in the haze first.
const List<_Hair> _upper = [
  (0.312, 0, 0), (0.319, 0, 0.5), (0.326, 0, -0.25), (0.343, 0, 0), //
  (0.357, 0.2, 0.3), (0.363, -0.15, -0.2), //
  (0.388, 0.05, 0.25), (0.397, -0.1, -0.2), (0.413, 0.15, 0.1), //
  (0.427, -0.3, -0.1), (0.436, 0.2, 0.2), (0.443, 0, -0.25), //
  (0.461, 0, 0.3), (0.468, 0, -0.15), (0.484, 0, -0.2), //
  (0.493, 0.1, 0.4), (0.5, 0, -0.35), (0.519, 0, 0.1), //
  (0.531, 0.1, 0.35), (0.543, -0.25, -0.35), (0.557, 0.05, 0.3), //
  (0.563, 0.35, 0), (0.57, -0.4, 0), (0.582, -0.1, -0.5), //
  (0.589, 0, 0.25), (0.598, -0.3, -0.1), (0.605, 1, 1), //
  (0.611, 0, 0), //
];

/// The red line in the black end and the hairs around it.
const List<_Hair> _lower = [
  (0.608, -0.3, 0), (0.617, 0.35, 0), (_redLine, 1, 1), //
  (0.637, -0.45, -0.2), (0.653, -0.1, -0.35), (0.663, 0, 0.25), //
  (0.672, 0.4, 0.4), (0.679, 0, -0.3), (0.689, -0.25, 0), //
  (0.7, -0.15, 0), (0.7085, -0.45, -0.3), (0.7145, 0.6, 0), //
  (0.7205, 0.1, 0.4), (0.729, -0.15, -0.35), (0.744, 0.15, 0.3), //
  (0.756, 0.75, 0.55), (0.763, -0.1, -0.3), (0.774, -0.2, -0.15), //
  (0.7805, 0.3, 0), (0.79, -0.4, 0), (0.7965, 0, 0.45), //
  (0.8055, 0.55, 0.45), (0.817, 0, -0.15), (0.8235, -0.35, 0), //
  (0.8315, 0.12, 0.5), (0.841, -0.15, 0), (0.852, 0.2, 0.25), //
  (0.871, -0.05, -0.35), (0.888, 0, 0), //
];

/// The strand of the red line in the black end.
const _redLine = 0.625;

/// The hairs drawn in inks of their own, with the color and the opacity
/// of the ink at each column.
final Map<double, List<Color>> _inks = {
  0.605: const [C(0x66e58a68), C(0x50c4321e), C(0x00500006)],
  _redLine: const [C(0x59e58560), C(0xc8c81a18), C(0x00780a0a)],
};

/// The point at [u] along [strand], from the right end of the stroke to the
/// left one. The strands draw together around the densest one when [open] is
/// below 1 and part when it is above, more so the farther they are from the
/// knot, and less along the lower edge of the black end.
Offset _at(double strand, double u, double open) => _curve(
      [
        for (final (i, cut) in _cuts.indexed)
          () {
            final dark = i < _knot;
            final t = _along(_keys, cut.strands, strand);
            final away = t - _along(_keys, cut.strands, dark ? 0.72 : 0.4);
            final give = (open - 1) * smooth(((i - _knot).abs() - 1) / 3);
            return cut.point(t + away * give * (dark && away > 0 ? 0.35 : 1));
          }(),
      ],
      u,
    );

/// The color of the body on [strand] at [u].
Color _colorAt(double strand, double u) {
  final x = u * (_cuts.length - 1);
  final i = math.min(x.floor(), _cuts.length - 2);
  var r = 0;
  while (r < _rows.length - 2 && strand > _rows[r + 1]) {
    r++;
  }
  final t = (strand - _rows[r]) / (_rows[r + 1] - _rows[r]);
  Color on(_Cut cut) => mix(
        C(0xff000000 | cut.colors[r]),
        C(0xff000000 | cut.colors[r + 1]),
        t,
      );
  return mix(on(_cuts[i]), on(_cuts[i + 1]), x - i);
}

/// The value at [x] on the line through the points of [xs] and [ys].
double _along(List<double> xs, List<double> ys, double x) {
  var i = 0;
  while (i < xs.length - 2 && x > xs[i + 1]) {
    i++;
  }
  return lerpD(ys[i], ys[i + 1], (x - xs[i]) / (xs[i + 1] - xs[i]));
}

/// A smooth curve through [p], evenly spaced as [u] goes from 0 to 1. It keeps
/// its bend at both ends.
Offset _curve(List<Offset> p, double u) {
  final n = p.length - 1;
  final x = u * n;
  final i = x.floor().clamp(0, n - 1);
  final f = x - i;
  Offset k(int j) => j < 0
      ? (p[0] - p[1]) * 3 + p[2]
      : j > n
          ? (p[n] - p[n - 1]) * 3 + p[n - 2]
          : p[j];
  final a = k(i - 1);
  final b = k(i);
  final c = k(i + 1);
  final d = k(i + 2);
  return b +
      (c - a) * (0.5 * f) +
      (a - b * 2.5 + c * 2 - d * 0.5) * (f * f) +
      (b * 3 - a - c * 3 + d) * (0.5 * f * f * f);
}

Offset _place(Offset p) => Offset(p.dx / _w, p.dy / _h);

/// The body of the stroke. Its two outer strands are see-through.
OMeshRect _body(double open) {
  return surface(
    cols: _cuts.length,
    rows: _rows.length,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (row, u) => _place(_at(_rows[row], u, open)),
    color: (row, col, _) => fade(
      C(0xff000000 | _cuts[col].colors[row]),
      row == 0 || row == _rows.length - 1 ? 0 : 1,
    ),
  );
}

/// The color of the ink of [under] laid on thicker, when [more], or thinner.
/// Red changes less than green and blue in thick ink, which turns it redder,
/// and more than they do in thin ink. Thick ink keeps a trace of red.
Color _tone(Color under, {required bool more}) {
  double channel(double c, double paper, double thicker, double thinner) {
    final left = math.max(c / paper, more ? 0.02 : 0.3);
    return (c * math.pow(left, more ? thicker : thinner)).clamp(0.0, 1.0);
  }

  return Color.from(
    alpha: 1,
    red: math.max(
      more ? 0.28 : 0,
      channel(under.r, _paper.r, 0.32, -0.42),
    ),
    green: channel(under.g, _paper.g, 1, -0.3),
    blue: channel(under.b, _paper.b, 1.15, -0.12),
  );
}

/// A strand and how much a hair shows there at its first column and at the
/// later ones: darker than the body under it above 0, paler below 0, and
/// see-through at 0. A hair keeps the side of the stronger of the two and is
/// see-through where the other one is of the opposite sign.
typedef _Hair = (double, double, double);

/// Thin rows over the body, one for each of [hairs], with their columns at
/// the cuts [at].
///
/// [along] gives the opacity at each column and [strength] scales it. Hairs
/// above the red line lean away from it by [lean] of their distance at the
/// first column and less toward the last.
OMeshRect _hairs(
  double open,
  List<_Hair> hairs, {
  required List<double> at,
  required List<double> along,
  required double strength,
  double lean = 0,
}) {
  final first = at.first / (_cuts.length - 1);
  final last = at.last / (_cuts.length - 1);
  double strandAt(double strand, double v) =>
      strand - math.max(0, _redLine - strand) * lean * (1 - v);
  return surface(
    cols: at.length,
    rows: hairs.length,
    us: [for (final cut in at) (cut - at.first) / (at.last - at.first)],
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (row, v) => _place(
      _at(strandAt(hairs[row].$1, v), lerpD(first, last, v), open),
    ),
    color: (row, col, v) {
      final (strand, start, rest) = hairs[row];
      final dark = start + rest >= 0;
      final weight = (col == 0 ? start : rest) * (dark ? 1 : -1);
      final under = _colorAt(strandAt(strand, v), lerpD(first, last, v));
      final ink = _inks[strand]?[col];
      if (ink != null) {
        return ink.withValues(alpha: math.min(1, ink.a * strength));
      }
      return fade(
        _tone(under, more: dark),
        along[col] * math.max(0, weight) * strength,
      );
    },
  );
}

/// The round head of the red end, right of the knot. Its strands leave the
/// crease, curl over the shoulder and run down along the body, and it is
/// see-through all the way around.
OMeshRect _lobe(double open) {
  const crease = [
    Offset(440, 768),
    Offset(433, 781),
    Offset(426, 795),
    Offset(413, 820),
    Offset(390, 850),
    Offset(350, 886),
  ];
  const rim = [
    Offset(447, 757),
    Offset(474, 746),
    Offset(503, 766),
    Offset(507, 812),
    Offset(478, 876),
    Offset(412, 950),
  ];
  return surface(
    cols: crease.length,
    rows: _lobeRows.length,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (row, u) {
      final wide = 1 + (open - 1) * 0.25 * smooth(u);
      return _place(
        Offset.lerp(_curve(crease, u), _curve(rim, u), _lobeRows[row] * wide)!,
      );
    },
    color: (row, col, _) => fade(
      C(0xff000000 | _lobeColors[row][col]),
      row % (_lobeRows.length - 1) == 0 || col % (crease.length - 1) == 0
          ? 0
          : 1,
    ),
  );
}

/// Hairs that leave the knot on its left side and fan out from straight up to
/// down toward the red end, from the knot outward. Every second row is
/// see-through, and so are the outer ends.
OMeshRect _curls(double hairs) {
  const paths = [
    [Offset(411, 727), Offset(403, 700), Offset(405, 650)],
    [Offset(409, 731), Offset(396, 703), Offset(396, 648)],
    [Offset(408, 734), Offset(393, 711), Offset(388, 662)],
    [Offset(408, 739), Offset(389, 721), Offset(377, 672)],
    [Offset(408, 742), Offset(387, 726), Offset(373, 676)],
    [Offset(408, 743), Offset(382, 727), Offset(364, 676)],
    [Offset(409, 745), Offset(377, 731), Offset(355, 682)],
    [Offset(413, 746), Offset(391, 746), Offset(356, 722)],
    [Offset(414, 747), Offset(392, 750), Offset(357, 734)],
    [Offset(416, 749), Offset(397, 762), Offset(366, 768)],
    [Offset(417, 753), Offset(404, 773), Offset(380, 797)],
  ];
  return surface(
    cols: 3,
    rows: paths.length,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (row, u) => _place(_curve(paths[row], u)),
    color: (row, col, _) => fade(
      const [C(0xffa81018), C(0xffcc3018), C(0xffe06030)][col],
      row.isOdd ? const [0.2, 0.16, 0.0][col] * hairs : 0,
    ),
  );
}

/// The blade over the knot: a red glint that thins to a faint dark hairline.
OMeshRect _blade() {
  const spine = [
    Offset(467, 682),
    Offset(455.5, 707),
    Offset(445, 734),
    Offset(432, 771),
    Offset(405, 826),
  ];
  const widths = [1.0, 3.4, 3.8, 1.6, 1.0];
  const colors = [
    C(0x00800810),
    C(0xb0a81020),
    C(0xe8c01424),
    C(0x70600008),
    C(0x007a000c),
  ];
  return surface(
    cols: spine.length,
    rows: 3,
    space: OMeshColorSpace.linear,
    at: (row, u) {
      final x = u * (spine.length - 1);
      final i = x.floor().clamp(0, spine.length - 2);
      final width = lerpD(widths[i], widths[i + 1], x - i) * (row - 1);
      return _place(_curve(spine, u) + Offset(width, width * 0.4));
    },
    color: (row, col, _) => fade(colors[col], row == 1 ? 1 : 0),
  );
}

final GalleryEntry brushstrokeEntry = stillLayers(
  'Brushstroke',
  'One body of long rows pinched to a knot, a small mesh that curls into the '
      'round head of the red end, and thin rows laid over both as hairs, '
      'curls at the knot and a red glint.',
  (k) {
    final hairs = lerpD(0.5, 1.5, k[0]);
    final open = lerpD(0.65, 1.3, k[1]);
    return [
      grid(
        2,
        2,
        at: (c, r) => (c * 1.0, r * 1.0),
        color: (c, r) => const [
          [C(0xfffcfbf9), C(0xfffcf9f6)],
          [C(0xfffcf9f6), C(0xfffcfbf9)],
        ][r][c],
        straight: true,
      ),
      _body(open),
      _lobe(open),
      _hairs(
        open,
        [
          for (final (row, (strand, weight)) in _tail.indexed)
            (strand, 0, weight * (0.5 + 0.5 * hash(69, row))),
        ],
        at: const [8, 10, 12],
        along: const [0, 0.8, 0.95],
        strength: hairs,
      ),
      _hairs(
        open,
        _upper,
        at: const [0, 2.4, 6],
        along: const [0.8, 0.6, 0],
        strength: hairs,
        lean: 0.25,
      ),
      _hairs(
        open,
        _lower,
        at: const [0, 2.1, 4.6],
        along: const [0.62, 0.7, 0],
        strength: hairs,
      ),
      _curls(hairs),
      _blade(),
    ];
  },
  knobs: const [Knob('Hairs', 0.5), Knob('Spread', 0.5)],
  aspect: 816 / 1456,
);
