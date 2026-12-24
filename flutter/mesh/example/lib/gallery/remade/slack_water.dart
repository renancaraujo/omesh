import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

/// The grain every mesh of the example is drawn with.
const slackWaterGrain = OMeshGrain(
  amount: 0.022,
  scatter: 1.5,
  shadows: 0.8,
  midtones: 0.95,
  highlights: 0.3,
);

/// Two lines and how far a row runs from the first to the second.
typedef _Row = (List<double>, List<double>, double);

/// How far the sheets run past the top and the bottom of the picture.
const _margin = 0.02;

// Where the columns of the water and the sky stand.
const _waterXs = [
  -0.01, 0.09, 0.17, 0.25, 0.33, 0.41, 0.49, 0.57, 0.64, 0.72, 0.81, 0.9, //
  1.01, //
];
const _skyXs = [
  -0.01, 0.09, 0.25, 0.33, 0.49, 0.57, 0.64, 0.81, 0.9, 1.01, //
];

// The lines the rows follow: heights at eleven even steps across the picture.
const _top = [
  -0.02, -0.02, -0.02, -0.02, -0.02, -0.02, -0.02, -0.02, -0.02, -0.02, //
  -0.02, //
];
const _dusk = [
  0.225, 0.21, 0.2, 0.19, 0.18, 0.17, 0.155, 0.145, 0.135, 0.13, 0.125, //
];
const _ember = [
  0.42, 0.444, 0.468, 0.478, 0.485, 0.484, 0.474, 0.447, 0.415, 0.389, //
  0.358, //
];
const _shore = [
  0.444, 0.468, 0.497, 0.522, 0.532, 0.522, 0.503, 0.48, 0.458, 0.436, 0.42, //
];
const _gleam = [
  0.45, 0.475, 0.503, 0.53, 0.544, 0.541, 0.527, 0.514, 0.502, 0.492, 0.484, //
];
const _trough = [
  0.462, 0.487, 0.514, 0.543, 0.556, 0.561, 0.555, 0.545, 0.538, 0.532, //
  0.53, //
];
const _thread = [
  0.476, 0.499, 0.526, 0.56, 0.583, 0.583, 0.57, 0.568, 0.566, 0.564, 0.564, //
];
const _hollow = [
  0.505, 0.527, 0.553, 0.583, 0.595, 0.59, 0.59, 0.589, 0.588, 0.588, 0.588, //
];
const _strand = [
  0.555, 0.572, 0.588, 0.603, 0.612, 0.601, 0.603, 0.604, 0.604, 0.608, //
  0.61, //
];
const _seam = [
  0.61, 0.612, 0.618, 0.628, 0.632, 0.626, 0.618, 0.618, 0.628, 0.643, //
  0.654, //
];
const _swoosh = [
  0.66, 0.662, 0.662, 0.66, 0.655, 0.648, 0.634, 0.636, 0.65, 0.666, 0.678, //
];
const _plum = [
  0.715, 0.71, 0.704, 0.698, 0.691, 0.678, 0.662, 0.663, 0.676, 0.69, 0.702, //
];
const _bottom = [
  1.02, 1.02, 1.02, 1.02, 1.02, 1.02, 1.02, 1.02, 1.02, 1.02, 1.02, //
];

// The rows of the sky, top to bottom: two lines and how far from the first to
// the second the row runs.
const List<_Row> _skyRows = [
  (_top, _dusk, 0.0),
  (_dusk, _ember, 0.0),
  (_dusk, _ember, 0.22),
  (_dusk, _ember, 0.4),
  (_dusk, _ember, 0.57),
  (_dusk, _ember, 0.72),
  (_dusk, _ember, 0.84),
  (_dusk, _ember, 0.93),
  (_dusk, _ember, 1.0),
  (_ember, _shore, 0.32),
  (_ember, _shore, 0.68),
  (_ember, _shore, 1.0),
];

// The color of each row of the sky at each of its columns. The last row is
// the shoreline.
const _skyColors = [
  [
    0x000000, 0x000000, 0x000000, 0x000000, 0x010202, 0x010203, 0x010304, //
    0x010406, 0x020508, 0x020609, //
  ],
  [
    0x030915, 0x020a15, 0x030d1a, 0x020e1d, 0x030e20, 0x030e20, 0x030e20, //
    0x030f23, 0x031128, 0x031129, //
  ],
  [
    0x04112a, 0x04142f, 0x071a40, 0x051a44, 0x0a2154, 0x0a2154, 0x091f4e, //
    0x081e4f, 0x071d4e, 0x091d4c, //
  ],
  [
    0x071942, 0x091f51, 0x112f72, 0x12357d, 0x174292, 0x184495, 0x174290, //
    0x143681, 0x13337f, 0x102d70, //
  ],
  [
    0x0d2762, 0x103178, 0x214ca8, 0x2c59b8, 0x396fcf, 0x3a71d0, 0x396ece, //
    0x2c59b8, 0x2750ab, 0x1e4497, //
  ],
  [
    0x10347e, 0x1d449e, 0x4274d5, 0x5188e2, 0x6ca9ed, 0x70aeef, 0x69a8ec, //
    0x487dd9, 0x3967bf, 0x2c52a4, //
  ],
  [
    0x194099, 0x2c5bbd, 0x6293e5, 0x80a8ec, 0xafc3ec, 0xb5c9ec, 0xa8c4ed, //
    0x668dd2, 0x4768ae, 0x335494, //
  ],
  [
    0x1f4baa, 0x3969cc, 0x859ce1, 0xa6addd, 0xddc0c5, 0xe5c4c1, 0xd8c1c5, //
    0x767aa2, 0x4c597f, 0x344b7a, //
  ],
  [
    0x2150b0, 0x4171d1, 0x9493d1, 0xb39bc2, 0xe59987, 0xf0906c, 0xe18066, //
    0x6a5461, 0x444358, 0x314060, //
  ],
  [
    0x214fb0, 0x406fcf, 0x8889cd, 0x9c89bb, 0xc57777, 0xc66b5f, 0xb26255, //
    0x4c3c4a, 0x2b2c43, 0x252c42, //
  ],
  [
    0x1b49a7, 0x3766c7, 0x6c86d8, 0x6c7fce, 0x795988, 0x7d4f6a, 0x66445b, //
    0x202541, 0x151e33, 0x121a2d, //
  ],
  [
    0x143f96, 0x2455b4, 0x3e6cc8, 0x4772cf, 0x4c549d, 0x4e4471, 0x3d3861, //
    0x101d39, 0x0a1728, 0x071321, //
  ],
];

// The rows of the water, top to bottom: two lines and how far from the first to
// the second the row runs.
const List<_Row> _waterRows = [
  (_shore, _gleam, -0.35),
  (_gleam, _trough, 0.0),
  (_trough, _thread, 0.0),
  (_thread, _hollow, 0.0),
  (_hollow, _strand, 0.0),
  (_strand, _seam, 0.0),
  (_seam, _swoosh, 0.0),
  (_swoosh, _plum, 0.0),
  (_plum, _bottom, 0.0),
  (_plum, _bottom, 0.075),
  (_plum, _bottom, 0.19),
  (_plum, _bottom, 0.34),
  (_plum, _bottom, 0.6),
  (_bottom, _bottom, 0.0),
];

// The color of each row of the water at each of its columns. The first row lies
// under the sky, with colors that reach those of the last row of the sky where
// the two sheets meet.
const _waterColors = [
  [
    0x15419b, 0x2659ba, 0x3261bf, 0x3964c0, 0x375abf, 0x4250a7, 0x484489, //
    0x573f62, 0x473656, 0x2f2b48, 0x131e39, 0x0c1829, 0x081423, //
  ],
  [
    0x103887, 0x1e4ba3, 0x2e60bc, 0x4c83de, 0x85c1fe, 0x82c0fb, 0x5585da, //
    0x264fa0, 0x1b3b80, 0x112c5f, 0x071b39, 0x051524, 0x03101a, //
  ],
  [
    0x092d6a, 0x123b82, 0x1c4da0, 0x2a61b8, 0x4e94e8, 0x75bdf9, 0x5fa7f3, //
    0x3b7fdc, 0x2359ae, 0x123976, 0x0b2447, 0x081b31, 0x061827, //
  ],
  [
    0x09214d, 0x0b2f64, 0x14458e, 0x2057ab, 0x3e93e6, 0x71c6fc, 0x79c3fa, //
    0x51acf2, 0x3387dc, 0x1e5da9, 0x103b6e, 0x0b284a, 0x082139, //
  ],
  [
    0x04162b, 0x04172c, 0x071d3e, 0x103061, 0x2e64b7, 0x63b0f0, 0x7ac2f7, //
    0x67aff6, 0x4983e4, 0x2d63ba, 0x174381, 0x0f2f5d, 0x0c2849, //
  ],
  [
    0x020f15, 0x041626, 0x07234a, 0x133f84, 0x2f62b8, 0x649fe9, 0x93d2fa, //
    0x85b2f5, 0x6b8ae7, 0x3d65bf, 0x224990, 0x183a6f, 0x17325d, //
  ],
  [
    0x030b0e, 0x03111b, 0x061d36, 0x112f69, 0x2d53af, 0x6281da, 0xa0b6f5, //
    0xaab2f4, 0x9990e1, 0x5c6fc4, 0x395aa2, 0x334e8d, 0x354b82, //
  ],
  [
    0x030d16, 0x04101d, 0x091933, 0x162752, 0x31428a, 0x6872cf, 0x9faaf0, //
    0xbdcafb, 0xbeaae7, 0x9b85c1, 0x7669a7, 0x605d95, 0x585587, //
  ],
  [
    0x030d19, 0x071024, 0x0e1838, 0x1c265a, 0x343982, 0x5856a5, 0x937dc2, //
    0xca9dc8, 0xe19eb8, 0xd591a8, 0xae799b, 0x846a9b, 0x6e5e8e, //
  ],
  [
    0x050e1b, 0x071023, 0x0c1534, 0x161f49, 0x212e64, 0x394690, 0x5f65b8, //
    0x9888d2, 0xbc96cf, 0xc193c3, 0xa080b5, 0x7f72aa, 0x686399, //
  ],
  [
    0x040c17, 0x060f1b, 0x061123, 0x0b1731, 0x122044, 0x1b3169, 0x2c4993, //
    0x4764bd, 0x6475d1, 0x757fd8, 0x727dcf, 0x6a72be, 0x6167aa, //
  ],
  [
    0x020a0f, 0x030c13, 0x040e18, 0x04111e, 0x06152a, 0x0c1d3e, 0x13295a, //
    0x1e3e81, 0x244d9d, 0x325db5, 0x3c62bb, 0x4462b8, 0x4860ac, //
  ],
  [
    0x010a09, 0x000908, 0x010a0a, 0x010b0c, 0x010d10, 0x031119, 0x041523, //
    0x081d35, 0x0c244a, 0x112d5d, 0x153773, 0x1a4085, 0x1e428a, //
  ],
  [
    0x000201, 0x000302, 0x000201, 0x000302, 0x010505, 0x000504, 0x010908, //
    0x010a0b, 0x020d15, 0x03111e, 0x05152b, 0x081a3c, 0x0b2048, //
  ],
];

/// A smooth curve through [keys], spaced evenly from x 0 to 1; it goes on
/// straight past both ends.
double _spline(List<double> keys, double x) {
  final n = keys.length - 1;
  final t = x * n;
  if (t <= 0) return keys[0] + (keys[1] - keys[0]) * t;
  if (t >= n) return keys[n] + (keys[n] - keys[n - 1]) * (t - n);
  final i = t.floor();
  final f = t - i;
  final b = keys[i];
  final c = keys[i + 1];
  final a = i > 0 ? keys[i - 1] : b;
  final d = i < n - 1 ? keys[i + 2] : c;
  return b +
      0.5 * f * (c - a) +
      f * f * (a - 2.5 * b + 2 * c - 0.5 * d) +
      0.5 * f * f * f * (3 * b - a - 3 * c + d);
}

/// How much of the slide of the light and of the reflection each row takes.
const _lightSlide = [
  0.0, 0.15, 0.7, 1.0, 1.0, 0.7, 0.3, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, //
];
const _pinkSlide = [
  0.0, 0.0, 0.0, 0.0, 0.0, 0.3, 0.7, 1.0, 1.0, 0.95, 0.8, 0.6, 0.3, 0.0, //
];

/// How much of the shimmer of the light and of the reflection each row takes.
const _lightShimmer = [
  0.0, 0.25, 0.8, 1.0, 1.0, 0.7, 0.3, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, //
];
const _pinkShimmer = [
  0.0, 0.0, 0.0, 0.0, 0.0, 0.3, 0.7, 1.0, 1.0, 1.0, 0.8, 0.5, 0.0, 0.0, //
];

List<List<C>> _opaque(List<List<int>> rows) => [
      for (final row in rows) [for (final c in row) C(0xff000000 | c)],
    ];

final List<List<C>> _skyPaint = _opaque(_skyColors);
final List<List<C>> _waterPaint = _opaque(_waterColors);

List<double> _along(List<double> xs) => [
      for (final x in xs) (x - xs.first) / (xs.last - xs.first),
    ];

final List<double> _skyUs = _along(_skyXs);
final List<double> _waterUs = _along(_waterXs);

/// 0 at the moment the picture is composed for, moving between -1 and 1 and
/// back once every [period] seconds.
///
/// [lead] is the angle the swing has reached at that moment. Swings with
/// different leads turn around at different times.
double _swing(double t, double period, [double lead = 0]) {
  final start = math.sin(lead);
  return (math.sin(tau * (t - 3) / period + lead) - start) / (1 + start.abs());
}

/// A long wave across the picture, as heights at seven even steps.
///
/// Two halves of the wave, a quarter turn apart, come and go by [a] and [b],
/// so its crests wander along the picture.
List<double> _wave(double a, double b, double turns, double phase, double by) =>
    [
      for (var i = 0; i < 7; i++)
        by *
            (a * math.cos(tau * turns * i / 6 + phase) +
                b * math.sin(tau * turns * i / 6 + phase)),
    ];

/// A long wave that rolls along the picture once every [period] seconds, as
/// heights at seven even steps, measured from the shape it has at the moment
/// the picture is composed for.
List<double> _roll(
  double t,
  double period,
  double turns,
  double phase,
  double by,
) {
  final angle = tau * (t - 3) / period;
  return [
    for (var i = 0; i < 7; i++)
      by *
          (math.sin(tau * turns * i / 6 + phase + angle) -
              math.sin(tau * turns * i / 6 + phase)),
  ];
}

/// A slide along the picture, at seven even steps, that is 0 at its sides.
/// [a] slides all of it; [b] slides its left half further than its right.
List<double> _slide(double a, double b, double by) => [
      for (var i = 0; i < 7; i++)
        by * math.sin(math.pi * i / 6) * (a + b * (1 - i / 9)),
    ];

/// What moves a column of the picture up and down at one moment: the height
/// of the resting shoreline there, the lift of the shoreline, the lift of the
/// reflection and the sag.
typedef _Heave = (double, double, double, double);

/// The state of the water at one moment.
class _Water {
  _Water(double t, double pace, this.sag, this.reach)
      : shore = _roll(t, 27, 0.45, -0.17, 0.019 * pace),
        lift = _roll(t, 19, 0.7, 2.6, 0.0155 * pace),
        lightX = _slide(_swing(t, 29), _swing(t, 17, -1.5), 0.06 * pace),
        pinkX = _slide(_swing(t, 37), _swing(t, 23, 1.4), -0.062 * pace),
        lightGlow = _wave(
          _swing(t, 13),
          _swing(t, 21, -1.4),
          1.1,
          0.4,
          0.07,
        ),
        pinkGlow = _roll(t, 13, 1, 1.9, 0.075);

  /// How far the shoreline and the reflection are lifted along the picture.
  final List<double> shore;
  final List<double> lift;

  /// How far the light and the reflection have slid along the picture.
  final List<double> lightX;
  final List<double> pinkX;

  /// How much brighter the light and the reflection are along the picture,
  /// as a fraction of their color.
  final List<double> lightGlow;
  final List<double> pinkGlow;

  /// How much deeper the shoreline sags than at rest.
  final double sag;

  /// How far the picture spreads away from the shoreline.
  final double reach;

  _Heave heave(double x) => (
        _spline(_shore, x),
        _spline(shore, x),
        _spline(lift, x),
        sag == 0 ? 0 : sag * (bell(x - 0.47, 0.25) - 0.5),
      );

  /// Moves the point at ([x], [y]) up or down by the [heave] of its column.
  ///
  /// The swell is strongest along the shoreline and at the reflection. The sag
  /// pushes the middle of the picture down and its sides up. [reach] then
  /// pushes everything away from the shoreline when positive and pulls it
  /// in when negative. The top and the bottom edge, which lie [_margin] outside
  /// the picture, stay.
  Offset move(double x, double y, _Heave heave) {
    const level = 0.53;
    final (rest, shore, lift, sag) = heave;
    final up = y +
        shore * bell(y - rest, 0.09) +
        lift * bell(y - 0.67, 0.08) +
        (sag == 0 ? 0 : sag * bell(y - 0.5, 0.15));
    final half = up < level ? level + _margin : 1 + _margin - level;
    final d = ((up - level) / half).clamp(-1.0, 1.0);
    return Offset(x, up + reach * d * (1 - d.abs()) * half);
  }
}

double _rowY(_Row row, double x) {
  final (a, b, t) = row;
  final y = _spline(a, x);
  return t == 0 ? y : lerpD(y, _spline(b, x), t);
}

/// The resting height of every row of the sky at each point along it that the
/// mesh asks for.
final Map<double, List<double>> _skyHeights = {};

/// The sky, down to the shoreline.
OMeshRect _sky(_Water water) {
  final from = _skyXs.first;
  final span = _skyXs.last - from;
  final heaves = <double, _Heave>{};
  return surface(
    cols: _skyXs.length,
    rows: _skyRows.length,
    us: _skyUs,
    smoothColors: false,
    at: (row, u) {
      final x = from + span * u;
      final heights = _skyHeights[u] ??= [
        for (final row in _skyRows) _rowY(row, x),
      ];
      return water.move(x, heights[row], heaves[u] ??= water.heave(x));
    },
    color: (row, col, _) => _skyPaint[row][col],
  );
}

/// The water, from just above the shoreline down. Its colors slide along the
/// rows and shimmer.
OMeshRect _sea(_Water water) {
  final from = _waterXs.first;
  final span = _waterXs.last - from;
  final slides = <double, (double, double)>{};
  final heaves = <double, _Heave>{};
  final glows = [
    for (final u in _waterUs)
      (_spline(water.lightGlow, u), _spline(water.pinkGlow, u)),
  ];
  return surface(
    cols: _waterXs.length,
    rows: _waterRows.length,
    us: _waterUs,
    smoothColors: false,
    at: (row, u) {
      final home = from + span * u;
      final (light, pink) = slides[u] ??=
          (_spline(water.lightX, home), _spline(water.pinkX, home));
      final x = home + _lightSlide[row] * light + _pinkSlide[row] * pink;
      // The first and the last row do not slide and share their columns.
      final heave = x == home ? heaves[u] ??= water.heave(x) : water.heave(x);
      return water.move(x, _rowY(_waterRows[row], x), heave);
    },
    color: (row, col, _) {
      final (light, pink) = glows[col];
      final glow = _lightShimmer[row] * light + _pinkShimmer[row] * pink;
      final c = _waterPaint[row][col];
      if (glow == 0) return c;
      return C.from(
        alpha: 1,
        red: math.min(c.r * (1 + glow), 1),
        green: math.min(c.g * (1 + glow), 1),
        blue: math.min(c.b * (1 + glow * 0.5), 1),
      );
    },
  );
}

// Three fine lines of light: heights at nine even steps along them.
const _crest = [0.459, 0.478, 0.5, 0.522, 0.538, 0.556, 0.567, 0.568, 0.566];
const _middle = [0.48, 0.501, 0.521, 0.548, 0.571, 0.585, 0.585, 0.578, 0.572];
const _low = [0.562, 0.575, 0.587, 0.597, 0.606, 0.608, 0.603, 0.599, 0.6];
// How strong each line is at those steps.
const _crestLit = [0.0, 0.06, 0.18, 0.32, 0.36, 0.2, 0.22, 0.08, 0.0];
const _middleLit = [0.0, 0.04, 0.05, 0.12, 0.18, 0.26, 0.12, 0.05, 0.0];
const _lowLit = [0.0, 0.06, 0.11, 0.14, 0.06, 0.2, 0.38, 0.14, 0.0];
// How dark the gaps between them are.
const _gap = [0.0, 0.08, 0.14, 0.17, 0.12, 0.04, 0.05, 0.04, 0.0];
const _deep = C(0xff1c4fa0);
final List<C> _light = [
  for (var i = 0; i < 9; i++)
    mix(const C(0xff2f74d8), const C(0xffb0ecff), i / 8 * 1.7 - 0.15),
];

/// Three fine lines of light in the water that run down from the left, meet
/// the current and level out, with a darker gap between each two. They slide
/// along with the light around them, each a little ahead of it or behind, and
/// their light runs along them.
OMeshRect _threads(_Water water, double t, double glints) {
  const from = 0.04;
  const span = 0.6;
  // How far each line slides and stretches on its own.
  final slides = [
    0.013 * _swing(t, 23) + 0.012 * _swing(t, 13, -1.4),
    -0.013 * _swing(t, 19) + 0.012 * _swing(t, 31, -1.4),
    0.016 * _swing(t, 27, 1.4) - 0.011 * _swing(t, 17),
  ];
  final stretches = [
    0.03 * _swing(t, 29),
    0.03 * _swing(t, 21, -1.4),
    -0.035 * _swing(t, 25),
  ];
  // How much brighter each line is along itself.
  final lit = [
    _wave(_swing(t, 11), _swing(t, 17, -1), 0.9, 0.3, 0.3),
    _wave(_swing(t, 13, -1), _swing(t, 19), 1, 2.4, 0.3),
    _wave(_swing(t, 15), _swing(t, 23, -1), 0.9, 4.2, 0.3),
  ];
  double shine(int line, double u) => glints * (1 + _spline(lit[line], u));
  // A gap is deeper where the lines on both sides of it and the water under
  // it are brighter, and where the light has slid away from its place.
  final depths = [
    for (var col = 0; col < 9; col++)
      5 * _spline(water.lightGlow, from + span * col / 8) +
          1.8 * (1 - bell(_spline(water.lightX, from + span * col / 8), 0.014)),
  ];
  double depth(int gap, int col, double u) =>
      (shine(gap, u) + shine(gap + 1, u)) / 2 + glints * depths[col];
  return surface(
    cols: 9,
    rows: 7,
    smoothColors: false,
    at: (row, u) {
      final (i, j) = switch (row) {
        0 || 1 => (0, 0),
        2 => (0, 1),
        3 => (1, 1),
        4 => (1, 2),
        _ => (2, 2),
      };
      final slide = (slides[i] + slides[j]) / 2 +
          0.8 * _spline(water.lightX, from + span * u);
      final stretch = (stretches[i] + stretches[j]) / 2;
      final v = u + slide / span + stretch * (u - 0.5);
      final double y;
      switch (row) {
        case 0:
          y = _spline(_crest, v) - 0.006;
        case 1:
          y = _spline(_crest, v);
        case 2:
          y = (_spline(_crest, v) + _spline(_middle, v)) / 2;
        case 3:
          y = _spline(_middle, v);
        case 4:
          final low = _spline(_low, v);
          y = math.max((low + _spline(_middle, v)) / 2, low - 0.014);
        case 5:
          y = _spline(_low, v);
        default:
          y = _spline(_low, v) + 0.014;
      }
      final x = from + span * v;
      return water.move(x, y, water.heave(x));
    },
    color: (row, col, u) {
      return switch (row) {
        1 => fade(_light[col], _crestLit[col] * shine(0, u)),
        3 => fade(_light[col], _middleLit[col] * shine(1, u)),
        5 => fade(_light[col], _lowLit[col] * shine(2, u)),
        2 => fade(_deep, _gap[col] * 0.5 * depth(0, col, u)),
        4 => fade(_deep, _gap[col] * depth(1, col, u)),
        _ => fade(_light[col], 0),
      };
    },
  );
}

final GalleryEntry slackWaterEntry = animatedLayers(
  'Slack Water',
  'A sheet of sky and a sheet of water meet along a sagging shoreline that '
      'swells slowly, while the light, the pink reflection and three fine '
      'lines slide along the water.',
  (t, k) {
    final water = _Water(
      t,
      math.min(0.4 + 1.2 * k[0], 0.9 + 0.2 * k[0]),
      (k[0] - 0.5) * 0.12,
      (k[1] - 0.5) * 1.2,
    );
    return [
      _sea(water),
      _sky(water),
      _threads(water, t, k[2] * 2),
    ];
  },
  knobs: const [
    Knob('Swell', 0.5, min: 0.2),
    Knob('Reach', 0.5),
    Knob('Glints', 0.5),
  ],
  aspect: 1232 / 928,
);
