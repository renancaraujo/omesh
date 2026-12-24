import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const moonriseGrain = OMeshGrain(
  amount: 0.012,
  scatter: 0.4,
  shadows: 0.5,
  midtones: 0.8,
  highlights: 0.3,
);

/// The top edge of the dune, across the picture.
const _ridge = [
  Offset(-0.05, 0.782),
  Offset(0.04, 0.77),
  Offset(0.12, 0.7515),
  Offset(0.2, 0.7235),
  Offset(0.3, 0.683),
  Offset(0.34, 0.666),
  Offset(0.38, 0.6505),
  Offset(0.42, 0.6305),
  Offset(0.45, 0.6125),
  Offset(0.48, 0.596),
  Offset(0.5, 0.5865),
  Offset(0.53, 0.571),
  Offset(0.56, 0.5636),
  Offset(0.59, 0.5625),
  Offset(0.62, 0.5675),
  Offset(0.65, 0.5757),
  Offset(0.71, 0.596),
  Offset(0.8, 0.63),
  Offset(0.92, 0.6695),
  Offset(1.05, 0.703),
];

/// The top edge of the far slope, from the left to where it meets the
/// dune.
const _ledge = [
  Offset(-0.05, 0.42),
  Offset(0.2, 0.432),
  Offset(0.32, 0.447),
  Offset(0.36, 0.4625),
  Offset(0.4, 0.4825),
  Offset(0.44, 0.5085),
  Offset(0.48, 0.531),
  Offset(0.53, 0.562),
];

/// The bottom edge of the visible sky: the far slope, then the dune.
final List<Offset> _floor = [
  ..._ledge,
  for (final p in _ridge)
    if (p.dx > _ledge.last.dx) p,
];

/// The bright line low on the dune.
const _shore = [
  Offset(-0.05, 0.963),
  Offset(0, 0.9575),
  Offset(0.06, 0.9495),
  Offset(0.1, 0.939),
  Offset(0.15, 0.926),
  Offset(0.2, 0.9075),
  Offset(0.3, 0.872),
  Offset(0.36, 0.8525),
  Offset(0.42, 0.831),
  Offset(0.5, 0.8165),
  Offset(0.6, 0.797),
  Offset(0.75, 0.775),
  Offset(1.05, 0.755),
];

/// Half the width of the blur along the top edge of the dune.
const _penumbra = [
  Offset(-0.05, 0.03),
  Offset(0.2, 0.025),
  Offset(0.3, 0.013),
  Offset(0.36, 0.006),
  Offset(0.42, 0.0035),
  Offset(0.48, 0.003),
  Offset(0.56, 0.003),
  Offset(0.65, 0.0026),
  Offset(0.72, 0.003),
  Offset(0.8, 0.0044),
  Offset(0.92, 0.0095),
  Offset(1.05, 0.019),
];

/// How far the warm rim reaches down the dune.
const _band = [
  Offset(-0.05, 0.014),
  Offset(0.12, 0.014),
  Offset(0.2, 0.016),
  Offset(0.3, 0.034),
  Offset(0.36, 0.031),
  Offset(0.42, 0.025),
  Offset(0.46, 0.018),
  Offset(0.5, 0.013),
  Offset(0.56, 0.007),
  Offset(0.8, 0.008),
  Offset(1.05, 0.016),
];

/// The colors of the sky, a list for each row, top to bottom: the frame edge,
/// the dark sky, five rows of growing light, the brightest line, and the row
/// that lies under the dune.
const _skyColors = [
  [
    C(0xff020202),
    C(0xff040404),
    C(0xff050505),
    C(0xff050505),
    C(0xff060606),
    C(0xff060606),
    C(0xff060606),
    C(0xff070707),
    C(0xff070707),
    C(0xff070707),
    C(0xff070707),
    C(0xff070707),
    C(0xff080808),
  ],
  [
    C(0xff040404),
    C(0xff050706),
    C(0xff060706),
    C(0xff070707),
    C(0xff08080a),
    C(0xff09090b),
    C(0xff0a0b0d),
    C(0xff0b0b0e),
    C(0xff0b0b0e),
    C(0xff0b0b0e),
    C(0xff0b0c0f),
    C(0xff0b0c0f),
    C(0xff0b0b0e),
  ],
  [
    C(0xff050606),
    C(0xff060706),
    C(0xff070707),
    C(0xff0a0b0f),
    C(0xff0e0f15),
    C(0xff11131d),
    C(0xff121521),
    C(0xff141623),
    C(0xff131520),
    C(0xff14151f),
    C(0xff161824),
    C(0xff191c2b),
    C(0xff1d2034),
  ],
  [
    C(0xff060606),
    C(0xff080807),
    C(0xff0a0b0e),
    C(0xff11131c),
    C(0xff191a2b),
    C(0xff1f213a),
    C(0xff242645),
    C(0xff20233c),
    C(0xff20223a),
    C(0xff242542),
    C(0xff2c3157),
    C(0xff354073),
    C(0xff4a5396),
  ],
  [
    C(0xff060606),
    C(0xff080807),
    C(0xff0d0e13),
    C(0xff1a1b2c),
    C(0xff282b51),
    C(0xff374179),
    C(0xff3f4987),
    C(0xff333a67),
    C(0xff313862),
    C(0xff384071),
    C(0xff5a64b0),
    C(0xff7c8ce4),
    C(0xff95a7fc),
  ],
  [
    C(0xff060606),
    C(0xff080807),
    C(0xff11111b),
    C(0xff23284a),
    C(0xff49539e),
    C(0xff7585de),
    C(0xff8995e9),
    C(0xff5e69b8),
    C(0xff525da4),
    C(0xff6670bd),
    C(0xffa2abf9),
    C(0xffc3cbfe),
    C(0xffdce1fe),
  ],
  [
    C(0xff050706),
    C(0xff080809),
    C(0xff141622),
    C(0xff343e7b),
    C(0xff8396f2),
    C(0xffcacffd),
    C(0xffdbddfb),
    C(0xffa8aef2),
    C(0xff8690dc),
    C(0xffb0aeec),
    C(0xffd7d7fd),
    C(0xffeaebfe),
    C(0xffebedfe),
  ],
  [
    C(0xff060606),
    C(0xff09090b),
    C(0xff191a2d),
    C(0xff4a57a6),
    C(0xffbfbffb),
    C(0xffe9eafe),
    C(0xffefedfe),
    C(0xffc8c3f0),
    C(0xff9c9dd8),
    C(0xffccbff4),
    C(0xffdbd8fe),
    C(0xffbfc9fd),
    C(0xff93a3f2),
  ],
  [
    C(0xff060606),
    C(0xff090a0c),
    C(0xff191a2d),
    C(0xff4b57a5),
    C(0xffbcbbf9),
    C(0xffe7e8fe),
    C(0xffd8d4f4),
    C(0xff9c94c0),
    C(0xff8c88b4),
    C(0xffb8a8de),
    C(0xff9092de),
    C(0xff7480d2),
    C(0xff6670c2),
  ],
];

/// The colors of the far slope, a list for each row, top to bottom: three
/// for its lit edge, one in the dark middle, three for the haze over the dune.
const _slopeColors = [
  [
    C(0xff060604),
    C(0xff070706),
    C(0xff0b0c10),
    C(0xff1d1e37),
    C(0xff4a57a6),
    C(0xffbcbbf9),
    C(0xffe8e8fe),
    C(0xffe6eafe),
    C(0xffeeecfd),
  ],
  [
    C(0xff060604),
    C(0xff070707),
    C(0xff0b0c10),
    C(0xff171a28),
    C(0xff32396d),
    C(0xff6f7dd5),
    C(0xffc2cbfe),
    C(0xffdbdffc),
    C(0xffe4e2fa),
  ],
  [
    C(0xff060604),
    C(0xff070707),
    C(0xff0c0d11),
    C(0xff141723),
    C(0xff2b3058),
    C(0xff5c66b5),
    C(0xffb2bdfc),
    C(0xffd9defc),
    C(0xffe6e4fa),
  ],
  [
    C(0xff111218),
    C(0xff0f1014),
    C(0xff0d0e12),
    C(0xff14141e),
    C(0xff222640),
    C(0xff47508e),
    C(0xff99a2ed),
    C(0xffd1d6fe),
    C(0xffe0def8),
  ],
  [
    C(0xff303150),
    C(0xff272840),
    C(0xff222336),
    C(0xff212336),
    C(0xff2c2e4a),
    C(0xff474e7f),
    C(0xff7f86cf),
    C(0xffcacbfa),
    C(0xffcfceec),
  ],
  [
    C(0xff3f4168),
    C(0xff393a5e),
    C(0xff3d406b),
    C(0xff3b3f69),
    C(0xff47497b),
    C(0xff46497a),
    C(0xff6367a7),
    C(0xffbdbaeb),
    C(0xffa7a7ca),
  ],
  [
    C(0xff6067a3),
    C(0xff545a8e),
    C(0xff5f5f93),
    C(0xff7072b4),
    C(0xff7c7cc0),
    C(0xff7876b8),
    C(0xff636394),
    C(0xffa6a1d0),
    C(0xffbfbedf),
  ],
];

/// The colors of the dune, a list for each row, top to bottom: the blurred
/// edge (two rows), the foot of the rim, three rows of the face, the shore
/// line, the shade under it, and three rows of ground.
const _duneColors = [
  [
    C(0xff3c3f6a),
    C(0xff383a60),
    C(0xff46466d),
    C(0xff636193),
    C(0xff6b679f),
    C(0xff524f78),
    C(0xff7c769d),
    C(0xff3a3450),
    C(0xffb06f80),
    C(0xff9478a8),
    C(0xff5c6ad8),
  ],
  [
    C(0xff7172af),
    C(0xff5f619c),
    C(0xff4f5081),
    C(0xff504e74),
    C(0xff565074),
    C(0xff5c567a),
    C(0xff1c1a23),
    C(0xff111116),
    C(0xff141217),
    C(0xff121218),
    C(0xff1c1c2a),
  ],
  [
    C(0xff8184c5),
    C(0xff7275b3),
    C(0xff5c5e95),
    C(0xff3c3b5a),
    C(0xff2f2b3f),
    C(0xff131318),
    C(0xff0f1014),
    C(0xff0d0e12),
    C(0xff0d0e11),
    C(0xff0e0e13),
    C(0xff14141b),
  ],
  [
    C(0xffb5b8fc),
    C(0xffbebbf8),
    C(0xffa6a2dd),
    C(0xff665e87),
    C(0xff3e3952),
    C(0xff1b1a26),
    C(0xff131319),
    C(0xff0c0d11),
    C(0xff0b0c10),
    C(0xff0e0f13),
    C(0xff17161b),
  ],
  [
    C(0xffd2d1fd),
    C(0xffd9d4fd),
    C(0xffd9ccf6),
    C(0xff9c8cb8),
    C(0xff5c567a),
    C(0xff272537),
    C(0xff1c1b28),
    C(0xff17171f),
    C(0xff131418),
    C(0xff121317),
    C(0xff16151a),
  ],
  [
    C(0xffd0d3fe),
    C(0xffe4dffd),
    C(0xffddd7fa),
    C(0xffb7b0da),
    C(0xff9790ba),
    C(0xff4b435a),
    C(0xff362f41),
    C(0xff22212c),
    C(0xff1a181d),
    C(0xff151418),
    C(0xff16151a),
  ],
  [
    C(0xffc9cdfd),
    C(0xffd4ccf8),
    C(0xffe7ddf8),
    C(0xffcfb7d9),
    C(0xffb49cb8),
    C(0xff564c64),
    C(0xff40384c),
    C(0xff2f252d),
    C(0xff1e1c21),
    C(0xff17151a),
    C(0xff15151a),
  ],
  [
    C(0xffbcc4fe),
    C(0xffbab9f7),
    C(0xffb0a0d6),
    C(0xff9882a4),
    C(0xff84708c),
    C(0xff4a4054),
    C(0xff373346),
    C(0xff30262e),
    C(0xff1d1a21),
    C(0xff16151a),
    C(0xff141519),
  ],
  [
    C(0xffb7c0fe),
    C(0xffa2aaf3),
    C(0xff8586c6),
    C(0xff565381),
    C(0xff46466c),
    C(0xff32334a),
    C(0xff292b3f),
    C(0xff20222f),
    C(0xff1b1b23),
    C(0xff15161a),
    C(0xff14151a),
  ],
  [
    C(0xffbbc5fe),
    C(0xffa5affc),
    C(0xff8891e5),
    C(0xff616ab5),
    C(0xff4f5998),
    C(0xff383f6d),
    C(0xff32375f),
    C(0xff2c2e4d),
    C(0xff262943),
    C(0xff1f2032),
    C(0xff1c1e2d),
  ],
  [
    C(0xffbbc5fe),
    C(0xffa8b4fe),
    C(0xff909ff0),
    C(0xff7a86dd),
    C(0xff6d79ca),
    C(0xff5860a6),
    C(0xff505998),
    C(0xff474f88),
    C(0xff404675),
    C(0xff3b3a5c),
    C(0xff363555),
  ],
];

/// The columns of the strands along the shoulder of the dune.
const _shoulder = [
  0.08, 0.3, 0.36, 0.4, 0.435, 0.465, 0.49, 0.52, //
];

/// The heights of the strands, top to bottom: a pale line, a dark hairline, a
/// mauve band, a copper fibre and the end of its feather.
const _strands = [
  [
    Offset(0.08, 0.7855),
    Offset(0.3, 0.684),
    Offset(0.36, 0.6573),
    Offset(0.4, 0.6386),
    Offset(0.435, 0.6188),
    Offset(0.465, 0.597),
    Offset(0.49, 0.578),
    Offset(0.52, 0.56),
  ],
  [
    Offset(0.08, 0.7895),
    Offset(0.3, 0.688),
    Offset(0.36, 0.6605),
    Offset(0.4, 0.6442),
    Offset(0.435, 0.6231),
    Offset(0.465, 0.6026),
    Offset(0.49, 0.583),
    Offset(0.52, 0.563),
  ],
  [
    Offset(0.08, 0.7945),
    Offset(0.3, 0.6945),
    Offset(0.36, 0.6665),
    Offset(0.4, 0.6505),
    Offset(0.435, 0.626),
    Offset(0.465, 0.6068),
    Offset(0.49, 0.5885),
    Offset(0.52, 0.571),
  ],
  [
    Offset(0.08, 0.799),
    Offset(0.3, 0.702),
    Offset(0.36, 0.674),
    Offset(0.4, 0.6565),
    Offset(0.435, 0.6325),
    Offset(0.465, 0.6125),
    Offset(0.49, 0.5945),
    Offset(0.52, 0.575),
  ],
  [
    Offset(0.08, 0.806),
    Offset(0.3, 0.72),
    Offset(0.36, 0.69),
    Offset(0.4, 0.668),
    Offset(0.435, 0.645),
    Offset(0.465, 0.623),
    Offset(0.49, 0.602),
    Offset(0.52, 0.581),
  ],
];

/// The colors of the first four strands.
const _strandColors = [
  [
    C(0x0066608e),
    C(0x7a6c6896),
    C(0x99706ea6),
    C(0xb3807ab2),
    C(0x996a689c),
    C(0x00585e9c),
    C(0x00a09cd8),
    C(0x00d0d0f8),
  ],
  [
    C(0x0066608e),
    C(0x4d6a6694),
    C(0xa6544a70),
    C(0xbf4c4264),
    C(0xd94a4670),
    C(0xd9464470),
    C(0x669490c4),
    C(0x00c8c4f0),
  ],
  [
    C(0x00625c8a),
    C(0x1f5c587c),
    C(0x80585072),
    C(0xbf564c6a),
    C(0xd9625468),
    C(0xf26c5e80),
    C(0xe68e7ea6),
    C(0x00b0a8dc),
  ],
  [
    C(0x004c4460),
    C(0x004a4260),
    C(0x664c4562),
    C(0x994c4156),
    C(0xe664505f),
    C(0xe65a4657),
    C(0xd9685a72),
    C(0x006a6088),
  ],
];

/// What the copper turns to at its strongest.
const _ember = C(0xffd9806c);

/// The height of a smooth curve through [points] at [x].
double _along(List<Offset> points, double x) {
  final last = points.length - 1;
  double slope(int i) {
    final d = points[i < last ? i + 1 : i] - points[i > 0 ? i - 1 : i];
    return d.dy / d.dx;
  }

  var i = 0;
  while (i < last - 1 && x > points[i + 1].dx) {
    i++;
  }
  final a = points[i];
  final b = points[i + 1];
  final h = b.dx - a.dx;
  final t = (x - a.dx) / h;
  final t2 = t * t;
  final t3 = t2 * t;
  return (2 * t3 - 3 * t2 + 1) * a.dy +
      (t3 - 2 * t2 + t) * h * slope(i) +
      (3 * t2 - 2 * t3) * b.dy +
      (t3 - t2) * h * slope(i + 1);
}

/// Rows that run across the picture at the heights [y] gives, with columns
/// at [xs].
OMeshRect _sheet(
  List<double> xs,
  int rows,
  double Function(int row, double x) y,
  Color Function(int row, int col) color,
) {
  final from = xs.first;
  final span = xs.last - from;
  return surface(
    cols: xs.length,
    rows: rows,
    us: [for (final x in xs) (x - from) / span],
    at: (row, u) => Offset(from + span * u, y(row, from + span * u)),
    color: (row, col, _) => color(row, col),
  );
}

final GalleryEntry moonriseEntry = stillLayers(
  'Moonrise',
  'Three stacked sheets, sky, far slope and dune, with four thin '
      'see-through streaks for the rim light and the copper lines.',
  (k) {
    // How far the crest, and the light that rests on it, moves up or down.
    double lift(double x) => k[0] < 0.5
        ? lerpD(0.048, 0, k[0] * 2) * bell(x - 0.55, x < 0.55 ? 0.2 : 0.24)
        : lerpD(0, -0.08, k[0] * 2 - 1) *
            bell(x - 0.55, x < 0.55 ? 0.14 : 0.24);
    // How far the light reaches up into the sky. The hollow right of the crest
    // fills up as the light grows or the crest sinks.
    double reach(int row, double x) {
      final hollow = bell(x - 0.66, 0.09) * (row < 4 ? 0.3 : 1);
      final sunk = 1 + 0.35 * hollow * math.max(0, 1 - k[0] * 2);
      return sunk *
          (k[1] < 0.5
              ? lerpD(0.6, 1, k[1] * 2)
              : lerpD(
                  1,
                  1.08 + 0.24 * smooth((x - 0.4) / 0.45) + 0.4 * hollow,
                  k[1] * 2 - 1,
                ));
    }

    // Below the middle the copper fades out; above it, it turns to embers, the
    // bright parts more than the dark ones.
    Color copper(Color c) => k[2] < 0.5
        ? fade(c, k[2] * 2)
        : mix(
            c,
            _ember.withValues(alpha: c.a),
            0.55 * (k[2] * 2 - 1) * smooth(c.r * 1.6),
          );

    double ridge(double x) => _along(_ridge, x) + lift(x);
    double shore(double x) => _along(_shore, x);
    double penumbra(double x) => _along(_penumbra, x);

    // The rows crowd towards the bottom edge, where the light is brightest;
    // the last one lies under the dune.
    final sky = _sheet(
      const [
        -0.02, 0.27, 0.345, 0.39, 0.43, 0.48, 0.53, 0.575, 0.62, 0.71, 0.81,
        0.91, 1.02, //
      ],
      9,
      (row, x) {
        final floor = _along(_floor, x) + lift(x);
        final soft = penumbra(x);
        final peak = floor - math.max(0.0055, soft * 1.7);
        return switch (row) {
          0 => -0.02,
          1 => lerpD(0.355, 0.205, x),
          8 => ridge(x) + soft,
          _ => lerpD(
              peak - (peak - 0.32) * reach(row, x),
              peak,
              const [0.25, 0.45, 0.62, 0.77, 0.9, 1.0][row - 2],
            ),
        };
      },
      (row, col) => _skyColors[row][col],
    );

    // See-through at its top row, so its edge cuts a crisp line into the
    // light, and at its right end, where it narrows into the crest.
    final slope = _sheet(
      const [-0.02, 0.16, 0.3, 0.35, 0.39, 0.43, 0.47, 0.505, 0.54],
      7,
      (row, x) {
        final top = _along(_ledge, x) + lift(x);
        final deep = ridge(x) - top;
        final double q = math.min(1, deep / 0.13);
        return top +
            switch (row) {
              0 => -0.005,
              1 => 0.005 * q,
              2 => 0.022 * q,
              3 => (deep - 0.023 * q) * 0.62,
              4 => deep - 0.045 * q,
              5 => deep - 0.02 * q,
              _ => deep + penumbra(x),
            };
      },
      (row, col) => fade(_slopeColors[row][col], row == 0 || col == 8 ? 0 : 1),
    );

    // The rows follow the top edge down to the foot of the rim, then ease into
    // the shore line and the bottom of the frame. The top row is see-through,
    // which blurs the edge by the penumbra.
    final dune = _sheet(
      const [
        -0.02, 0.12, 0.2, 0.3, 0.36, 0.46, 0.5, 0.56, 0.64, 0.8, 1.02, //
      ],
      11,
      (row, x) {
        final lit = ridge(x) + penumbra(x);
        final dark = lit + _along(_band, x);
        final low = shore(x);
        return switch (row) {
          0 => ridge(x) - penumbra(x),
          1 => lit,
          2 => dark,
          < 7 => lerpD(dark, low, const [0.42, 0.72, 0.88, 1.0][row - 3]),
          7 => low + 0.0065,
          8 => low + 0.026,
          9 => lerpD(low + 0.026, 1.02, 0.45),
          _ => 1.02,
        };
      },
      (row, col) => fade(_duneColors[row][col], row == 0 ? 0 : 1),
    );

    // Fine strands along the shoulder of the dune. They start as one faint
    // warm line far down the haze, and the copper feathers into the dune.
    final strands = _sheet(
      _shoulder,
      6,
      (row, x) =>
          (row == 0
              ? _along(_strands[0], x) - 0.0035
              : _along(_strands[row - 1], x)) +
          lift(x),
      (row, col) => fade(
        _strandColors[(row - 1).clamp(0, 3)][col],
        row == 0 || row == 5 ? 0 : 1,
      ),
    );

    // A hairline of copper that starts as a wide pink trace in the glow and
    // narrows to the right, sharp above and soft below.
    const hairPath = [
      Offset(0.05, 0.854), Offset(0.17, 0.827), Offset(0.24, 0.811), //
      Offset(0.31, 0.788), Offset(0.375, 0.7625), Offset(0.43, 0.7405), //
      Offset(0.48, 0.7215),
    ];
    final hairColors = [
      copper(const C(0x00d0bcec)),
      copper(const C(0x38c0a0d0)),
      copper(const C(0x4daa84ac)),
      copper(const C(0x73906c84)),
      copper(const C(0x73684a5c)),
      copper(const C(0x40483440)),
      copper(const C(0x003c2c38)),
    ];
    final hair = _sheet(
      [for (final p in hairPath) p.dx],
      4,
      (row, x) {
        final wide = lerpD(3.5, 1, smooth((x - 0.1) / 0.2));
        return _along(hairPath, x) +
            const [-0.0018, 0.0, 0.0028, 0.016][row] * wide;
      },
      (row, col) => fade(hairColors[col], const [0.0, 1.0, 0.35, 0.0][row]),
    );

    // A feathered veil of copper over a paler gap.
    const veilPath = [
      Offset(0.05, 0.896), Offset(0.3, 0.838), Offset(0.36, 0.8205), //
      Offset(0.43, 0.807), Offset(0.5, 0.7985), Offset(0.59, 0.787), //
      Offset(0.74, 0.772),
    ];
    const feather = [
      Offset(0.05, 0.05), Offset(0.3, 0.016), Offset(0.36, 0.011), //
      Offset(0.43, 0.01), Offset(0.5, 0.009), Offset(0.74, 0.014),
    ];
    const veilColors = [
      [
        C(0x00e0c8ec),
        C(0x4dc49ec4),
        C(0xa6a87c94),
        C(0xb37c5668),
        C(0x8c523540),
        C(0x4236272d),
        C(0x00241c20),
      ],
      [
        C(0x00e0c8ec),
        C(0x33b8a4d0),
        C(0x59a8a0d4),
        C(0x667a7498),
        C(0x8c4c3540),
        C(0x4734252b),
        C(0x00241c20),
      ],
    ];
    final veil = _sheet(
      [for (final p in veilPath) p.dx],
      4,
      (row, x) =>
          _along(veilPath, x) +
          switch (row) {
            0 => -_along(feather, x),
            1 => 0,
            2 => 0.0085,
            _ => 0.026,
          },
      (row, col) => fade(
        copper(veilColors[(row - 1).clamp(0, 1)][col]),
        row == 0 || row == 3 ? 0 : 1,
      ),
    );

    // The lowest streak: copper that runs on to the left as the bright shore
    // line.
    const lowerPath = [
      Offset(-0.02, 0.9385), Offset(0.1, 0.9248), Offset(0.2, 0.907), //
      Offset(0.3, 0.8725), Offset(0.365, 0.8515), Offset(0.421, 0.8315), //
      Offset(0.507, 0.8165), Offset(0.565, 0.808), Offset(0.7, 0.792),
    ];
    final lowerColors = [
      const C(0x66f0eeff),
      const C(0xb3f2eeff),
      const C(0xccf6ecff),
      copper(const C(0xd9e4c4dc)),
      copper(const C(0xe6cc98aa)),
      copper(const C(0xe6a06a76)),
      copper(const C(0xbf56363d)),
      copper(const C(0x6638282e)),
      copper(const C(0x00261e20)),
    ];
    final lower = _sheet(
      [for (final p in lowerPath) p.dx],
      3,
      (row, x) {
        final wide = smooth((x - 0.35) / 0.17);
        final far = 1 - smooth((x + 0.02) / 0.22);
        return _along(lowerPath, x) +
            switch (row) {
              0 => -(lerpD(0.005, 0.01, wide) + 0.01 * far),
              1 => 0,
              _ => lerpD(0.0028, 0.018, wide) + 0.01 * far,
            };
      },
      (row, col) => row == 1 ? lowerColors[col] : fade(lowerColors[col], 0),
    );
    return [sky, slope, dune, strands, hair, veil, lower];
  },
  knobs: const [
    Knob('Crest', 0.5),
    Knob('Moonlight', 0.5),
    Knob('Copper', 0.5),
  ],
  aspect: 1232 / 928,
);
