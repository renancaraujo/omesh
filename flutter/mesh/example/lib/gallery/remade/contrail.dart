import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const contrailGrain = OMeshGrain(
  amount: 0.058,
  scatter: 0.7,
  shadows: 0.15,
  midtones: 0.5,
  highlights: 0,
);

final GalleryEntry contrailEntry = stillLayers(
  'Contrail',
  'A wave whose rows are its streaks, over a sky that runs from black to the '
      'light at the crest, with a thin see-through beam on top.',
  (k) => [_sky(k[0]), _ground(), _wave(k[1]), _trail(k[2])],
  knobs: const [
    Knob('Nightfall', 0.5),
    Knob('Streaks', 0.5),
    Knob('Trail', 0.5),
  ],
  aspect: _w / _h,
);

/// The size of the picture, in the units every position here is written in.
const _w = 1232.0;
const _h = 928.0;

Offset _unit(Offset p) => Offset(p.dx / _w, p.dy / _h);

/// The point at [t] on the cubic curve through the control points [p].
Offset _bezier(List<Offset> p, double t) {
  final s = 1 - t;
  return p[0] * (s * s * s) +
      p[1] * (3 * s * s * t) +
      p[2] * (3 * s * t * t) +
      p[3] * (t * t * t);
}

/// A smooth curve through [ys], which stand at [xs].
double _through(List<double> xs, List<double> ys, double x) {
  var i = 0;
  while (i < xs.length - 2 && x > xs[i + 1]) {
    i++;
  }
  double slope(int j) {
    final a = j == 0 ? 0 : j - 1;
    final b = j == xs.length - 1 ? j : j + 1;
    return (ys[b] - ys[a]) / (xs[b] - xs[a]);
  }

  final d = xs[i + 1] - xs[i];
  final t = (x - xs[i]) / d;
  final s = 1 - t;
  return ys[i] * s * s * (1 + 2 * t) +
      slope(i) * d * t * s * s +
      ys[i + 1] * t * t * (3 - 2 * t) -
      slope(i + 1) * d * t * t * s;
}

/// The opaque colors written in [row] as hex numbers with spaces between them.
List<Color> _colors(String row) => [
      for (final hex in row.split(' '))
        Color(0xff000000 | int.parse(hex, radix: 16)),
    ];

// ---------------------------------------------------------------- the sky

const _skyX = <double>[
  -15, 60, 150, 270, 410, 560, 690, 775, 840, 920, 1030, 1140, 1245, //
];

/// Where the black ends, at each of [_skyX].
const _arc = <double>[
  32, 38, 44, 58, 84, 113, 146, 170, 188, 216, 266, 320, 378, //
];

/// Where the sky ends, a little below the crest and the back of the wave.
const _horizon = <double>[
  462, 470, 481, 494, 500, 498, 494, 502, 552, 602, 659, 705, 734, //
];

/// How far down from the arc to the horizon each row runs.
const _skyRows = [0.0, 0.15, 0.24, 0.36, 0.5, 0.62, 0.72, 0.81, 0.9, 1.0];

/// The colors along each of [_skyRows], left to right.
final List<List<Color>> _skyColors = [
  _colors(
    '000004 000004 000004 000004 000004 000004 000004 '
    '000004 000004 000004 000004 000004 010108',
  ),
  _colors(
    '040723 050d2f 041036 041135 051139 040b2a 04061f '
    '050823 050621 050a28 050f33 050e30 05123c',
  ),
  _colors(
    '051e56 05205e 08256c 082872 062469 041d56 071c54 '
    '061848 051d55 062264 082973 082465 07256a',
  ),
  _colors(
    '103492 113999 1540a8 1542aa 133da2 0e3797 0b3087 '
    '0b2f84 103999 143fa2 143c9d 113796 1740a6',
  ),
  _colors(
    '1e4ab3 2252c0 265dd0 265cd0 2457cc 2150c2 1d4bb8 '
    '1b49b8 204fc0 1f4ebf 1f4dbc 2356c5 2a63d4',
  ),
  _colors(
    '4e5ab8 4766cc 4f76de 4a75df 3a6ad9 2c62d4 265ccf '
    '275bcf 2e60d4 3262d1 4069d1 517ee2 638fea',
  ),
  _colors(
    'ae709f 987fc1 8789d4 7c8adc 687edc 4770db 376ade '
    '3a68da 426cd7 5d77d6 798de0 95aaed 9ab4f2',
  ),
  _colors(
    'e6ac95 d4a7b4 c5adcf b5a9db 9a97da 7281d7 5276dc '
    '4970da 5070d7 8f91d7 aab4eb bbc6f2 c4ccf0',
  ),
  _colors(
    'fabf7e f6c38e efcab5 e9d0d8 ccbcde 9f93d3 777fd5 '
    '6675cf 8e89d2 b2ace2 cecbeb dac6e2 d4a0c4',
  ),
  _colors(
    'ff8f64 ff9462 ffa25e ffb67c ffcfb8 d8b6c1 9d84bd '
    '7a74c4 a690d2 c4bee6 f2cfe0 eab2c8 d08ab0',
  ),
];

/// Black above the arc, then blue down to the light at the horizon. [night]
/// lowers the arc.
OMeshRect _sky(double night) => surface(
      cols: _skyX.length,
      rows: _skyRows.length,
      us: [
        for (final x in _skyX) (x - _skyX.first) / (_skyX.last - _skyX.first),
      ],
      bg: black,
      smoothColors: false,
      at: (row, u) {
        final x = lerpD(_skyX.first, _skyX.last, u);
        final top = _through(_skyX, _arc, x) + 160 * (night - 0.5);
        final bottom = _through(_skyX, _horizon, x);
        return _unit(Offset(x, lerpD(top, bottom, _skyRows[row])));
      },
      color: (row, col, _) => _skyColors[row][col],
    );

/// One patch of navy below the wave.
OMeshRect _ground() => grid(
      2,
      2,
      straight: true,
      at: (c, r) => (
        c == 0 ? -0.01 : 1.01,
        r == 1 ? 1.01 : (c == 0 ? 0.7 : 0.9),
      ),
      color: (c, r) => c == 0 ? const C(0xff00001e) : const C(0xff010428),
    );

// --------------------------------------------------------------- the wave

/// The right side of the wave, from its tip down to the right edge.
const _back = [
  Offset(845, 477),
  Offset(735, 498),
  Offset(1000, 655),
  Offset(1245, 716),
];

/// Where the columns cross [_back], as a fraction of its curve.
const _backAt = [
  0.0, 0.1, 0.2, 0.29, 0.38, 0.47, 0.56, 0.66, 0.76, 0.87, 1.0, //
];

/// One streak: it starts at ([x], [y]) and ends on the right edge at [endY],
/// with a slope at either end. Its warm light runs out at [dusk] and its blue
/// light starts at [dawn], both measured across the picture.
class _Streak {
  const _Streak(
    this.x,
    this.y,
    this.slope,
    this.endY,
    this.endSlope,
    this.dusk,
    this.dawn,
  );

  final double x;
  final double y;
  final double slope;
  final double endY;
  final double endSlope;
  final double dusk;
  final double dawn;

  List<Offset> get curve {
    final third = (_right - x) / 3;
    return [
      Offset(x, y),
      Offset(x + third, y + third * slope),
      Offset(_right - third, endY - third * endSlope),
      Offset(_right, endY),
    ];
  }
}

const _left = -12.0;
const _right = 1245.0;

/// The streaks, front to back: first those that start on the crest, from the
/// tip to the left edge, then those that start down the left edge.
const _streaks = [
  _Streak(768, 479.2, 0.9, 738, 0.265, 850, 905),
  _Streak(735, 481, 0.7, 743, 0.247, 812, 896),
  _Streak(695, 482.8, 0.5, 748, 0.23, 772, 888),
  _Streak(640, 485.6, 0.38, 753, 0.225, 745, 870),
  _Streak(580, 488.6, 0.27, 757, 0.235, 735, 850),
  _Streak(500, 490, 0.2, 761, 0.24, 715, 830),
  _Streak(410, 489.3, 0.17, 765, 0.25, 700, 805),
  _Streak(330, 486, 0.235, 770, 0.25, 665, 790),
  _Streak(210, 477, 0.2, 780, 0.15, 615, 760),
  _Streak(_left, 453.5, 0.14, 822, 0.29, 610, 740),
  _Streak(_left, 478, 0.17, 856, 0.37, 580, 690),
  _Streak(_left, 505, 0.18, 877, 0.38, 620, 730),
  _Streak(_left, 526, 0.185, 897, 0.36, 680, 800),
  _Streak(_left, 556, 0.15, 912, 0.37, 620, 850),
  _Streak(_left, 590, 0.1, 928, 0.38, 520, 880),
  _Streak(_left, 625, 0.08, 950, 0.38, 440, 900),
  _Streak(_left, 690, 0.06, 985, 0.36, 380, 930),
];

/// The columns of a streak: fractions of its warm part, then of its blue part.
const _warmAt = [0.0, 0.22, 0.44, 0.64, 0.82, 1.0];
const _blueAt = [0.0, 0.24, 0.42, 0.65, 1.0];

/// The row of the wave that starts where the crest meets the left edge.
final int _corner = 2 + _streaks.where((s) => s.x > _left).length;

/// The colors along the soft edge of the back, along the back itself and along
/// each of [_streaks].
final List<List<Color>> _waveColors = [
  _colors(
    '4a6ed5 3f66d0 4260bc 4a5498 2c3c80 2c50b0 '
    '3c66d0 a0a8ec dcc4e2 dab2cc d088b0',
  ),
  _colors(
    '3f68d0 2658c6 1c3f96 10205a 10215a 11307c '
    '2458c4 4c80e6 7c9ced 9390de a070b4',
  ),
  _colors(
    '4a50b0 06236e 021343 021036 02093a 020a3a '
    '051f56 2660d4 4a86ea 868fdf 806cc7',
  ),
  _colors(
    '8060a0 132975 011447 010931 00082d 00062b '
    '010e39 2054c8 3e7eea 7c8be2 766ccb',
  ),
  _colors(
    'a7709a 4c3a72 101a4e 020c37 01072f 000628 '
    '000931 1948b9 387be7 768ae3 7470cc',
  ),
  _colors(
    'e08c84 c8626a 86324e 321842 0b0a31 020529 '
    '00072c 0c379a 2f70e4 748de5 766fcb',
  ),
  _colors(
    'f09880 e8645c 8c2846 1e0b2c 050527 010324 '
    '00072f 042a7e 2866e2 6e8ae6 7372ce',
  ),
  _colors(
    'fda878 ff8e68 de4c52 761f40 0e0828 030222 '
    '00062b 042169 2868e0 7190e9 6d72d0',
  ),
  _colors(
    'fd9676 ff7264 de4a50 621a3a 0b0526 010221 '
    '010528 021d5f 2260d6 7492ea 6a77d4',
  ),
  _colors(
    'fd9a72 ff8c62 d0685a 523440 0b0d2e 020322 '
    '010528 042369 3070e4 7798ec 627bdc',
  ),
  _colors(
    'fd736b ff6c60 f85856 ac3248 2c102e 030222 '
    '010a34 1542ab 5f8de8 779bea 4576dd',
  ),
  _colors(
    'fc7464 fd6e6a ff5a5e e83a4c 4a1634 020424 '
    '000c36 1541a9 296bdc 3477e1 1954c5',
  ),
  _colors(
    'fd7168 fb756d e96f75 954b6e 251c42 000326 '
    '010a33 0c348e 1c56c8 1c55c7 0a328f',
  ),
  _colors(
    'fc7d68 fd7e6b de6964 68334d 140f31 010427 '
    '010c35 03256e 103b9d 0f399b 03246e',
  ),
  _colors(
    'ff9668 ff9c68 e07a5c 5e3644 1b1538 00072f '
    '000b36 021956 032269 032167 001951',
  ),
  _colors(
    'f75e57 d2484a 7e2d3d 381d34 161534 060f38 '
    '010b37 011548 00174d 00174e 001341',
  ),
  _colors(
    '88293a 72273a 3c162e 10092a 050327 010325 '
    '000b34 01103b 00113d 00103c 000e33',
  ),
  _colors(
    '220c28 180b25 140725 050423 010221 010120 '
    '010932 010a33 010a33 000b33 010f37',
  ),
  _colors(
    '00001e 00001e 00001e 01021f 00011e 00011e '
    '010427 020528 010527 000529 010f37',
  ),
];

/// The wave. [reach] is how far the warm light runs along the streaks.
OMeshRect _wave(double reach) {
  final pull = 2 * reach - 1;

  // Each row is a cubic curve and the places on it where the columns cross.
  final curves = [
    _back,
    _back,
    for (final s in _streaks) s.curve,
  ];
  final stops = [
    _backAt,
    _backAt,
    for (final (i, s) in _streaks.indexed)
      () {
        // Toward the low end the streaks shorten by different amounts, which
        // leaves their ends staggered.
        final less = 0.12 + 0.2 * noise(i * 0.7, 3);
        final dusk = pull < 0
            ? lerpD(s.dusk, s.x, -less * pull)
            : lerpD(s.dusk, s.dawn, 0.6 * pull);
        return [
          for (final f in _warmAt) (dusk - s.x) * f / (_right - s.x),
          for (final f in _blueAt)
            (lerpD(s.dawn, _right, f) - s.x) / (_right - s.x),
        ];
      }(),
  ];

  // The point at [t] along a row. The first two rows part from the back to
  // give it a soft edge: wide under the tip, a hair along the curve, and wide
  // again from x = 965 on, where the back meets the light.
  Offset on(int row, double t) {
    final p = _bezier(curves[row], t);
    if (row > 1) return p;
    final run = _bezier(_back, t + 0.001) - _bezier(_back, t - 0.001);
    final out = Offset(run.dy, -run.dx) / run.distance;
    final light = 19 * smooth((p.dx - 965) / 200);
    final fringe = 1.5 * smooth(t / 0.45);
    if (row == 1) return p - out * (2 + fringe + light * 0.6);
    final tip = (1 - t / 0.3).clamp(0.0, 1.0);
    return p + out * (fringe - 1.2 + light * 0.55 + 14 * tip * tip);
  }

  Offset at(int row, int col) {
    // The first column is a see-through rim just above the crest.
    if (col == 0) return at(row, 1) + const Offset(0, -1.5);
    return on(row, stops[row][col - 1]);
  }

  // A third of the way from one column to a neighbor, along the row.
  Offset along(int row, int col, int next) {
    final p = at(row, col);
    if (col == 0 || next == 0) return p + (at(row, next) - p) / 3;
    const d = 0.0005;
    final t = stops[row][col - 1];
    final step = stops[row][next - 1] - t;
    return p + (on(row, t + d) - on(row, t - d)) / (2 * d) * step / 3;
  }

  // The slope of the crest where the streak of [row] starts.
  double tilt(int row) {
    double chord(int a, int b) {
      final d = at(a, 1) - at(b, 1);
      return d.dy / d.dx;
    }

    return row < _corner
        ? chord(row - 1, row + 1)
        : 2 * chord(row - 1, row) - chord(row - 2, row);
  }

  // A third of the way to the next row, along the crest where both rows start
  // on it.
  Offset across(int row, int col, int next) {
    final p = at(row, col);
    final third = (at(next, col) - p) / 3;
    final onCrest = row > 1 && row <= _corner && next <= _corner;
    if (col > 1 || !onCrest) return p + third;
    return p + Offset(third.dx, third.dx * tilt(row));
  }

  final width = _backAt.length + 1;
  final height = curves.length;
  return OMeshRect(
    width: width,
    height: height,
    smoothColors: false,
    vertices: [
      for (var r = 0; r < height; r++)
        for (var c = 0; c < width; c++)
          () {
            OVertex v(Offset p) => OVertex(p.dx / _w, p.dy / _h);
            final p = v(at(r, c));
            return BezierOVertex(
              p.x,
              p.y,
              north: r == 0 ? null : v(across(r, c, r - 1)),
              east: c == width - 1 ? null : v(along(r, c, c + 1)),
              south: r == height - 1 ? null : v(across(r, c, r + 1)),
              west: c == 0 ? null : v(along(r, c, c - 1)),
            );
          }(),
    ],
    colors: [
      for (var r = 0; r < height; r++)
        for (var c = 0; c < width; c++)
          fade(
            _waveColors[r][c == 0 ? 0 : c - 1],
            r == 0 || c == 0 || (r == 1 && c == 1) ? 0 : 1,
          ),
    ],
  );
}

// -------------------------------------------------------------- the trail

/// The columns of the beam, from its faint end to the point of its head.
const _beamX = <double>[330, 530, 730, 845, 858, 867, 888];

/// Where the head starts.
const _beamHead = 845.0;

/// The colors and the strength of the core at each of [_beamX].
final List<Color> _beamCore =
    _colors('a0b0f6 8ca8f8 80a2fb bcd0ff c6dcff cdeaff a8ccff');
const _beamCoreAt = [0.0, 0.42, 0.75, 1.0, 1.0, 1.0, 0.7];

/// The colors and the strength of the halo around the core.
final List<Color> _beamHalo =
    _colors('8fa4f2 7c98ee 5f90fa 78a4ff 78a4fa 7aa6f0 7aa6f0');
const _beamHaloAt = [0.0, 0.2, 0.45, 0.72, 0.6, 0.7, 0.3];

/// How far the halo and its soft edge reach from the core.
const _beamInner = <double>[4, 4, 4, 3, 2, 1.3, 0.5];
const _beamOuter = <double>[12, 12, 11, 7, 4.5, 2.4, 0.9];

/// A beam with a bright core in a soft halo, which ends in a needle at the
/// right. [length] stretches the beam.
OMeshRect _trail(double length) {
  final from = _beamX.first;
  final to = _beamX.last;
  final head = to - _beamHead;
  return surface(
    cols: _beamX.length,
    rows: 5,
    us: [for (final x in _beamX) (x - from) / (to - from)],
    smoothColors: false,
    round: false,
    at: (row, u) {
      final x0 = lerpD(from, to, u);
      // The head keeps its size; the beam behind it stretches.
      final d0 = to - x0;
      final d = d0 < head ? d0 : head + (d0 - head) * lerpD(0.5, 1.5, length);
      final y = 407.8 + 0.027 * d + 0.00002 * d * d;
      final reach = switch (row) {
        0 => -_through(_beamX, _beamOuter, x0),
        1 => -_through(_beamX, _beamInner, x0),
        2 => 0.0,
        3 => _through(_beamX, _beamInner, x0),
        _ => _through(_beamX, _beamOuter, x0),
      };
      return _unit(Offset(to - d, y + reach));
    },
    color: (row, col, _) => switch (row) {
      2 => fade(_beamCore[col], _beamCoreAt[col]),
      1 || 3 => fade(_beamHalo[col], _beamHaloAt[col]),
      _ => const C(0x003f7cf6),
    },
  );
}
