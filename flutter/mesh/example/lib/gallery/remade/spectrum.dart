import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

/// The size of the picture that every length in this file is measured in.
const _size = Size(816, 1456);

const spectrumGrain = OMeshGrain(
  amount: 0.028,
  scatter: 1,
  shadows: 0.35,
  highlights: 1,
);

/// A straight cut across the band. It goes through [ridge], where the band
/// is brightest, towards [blue] on one side and [red] on the other.
class _Cut {
  const _Cut(this.ridge, this.blue, this.red);

  final Offset ridge;
  final Offset blue;
  final Offset red;

  /// The point [reach] away from the ridge, on the blue side when positive.
  Offset at(double reach) {
    final way = (reach > 0 ? blue : red) - ridge;
    return ridge + way * (reach.abs() / way.distance);
  }
}

/// The cuts, from the left edge of the picture to the right one.
const _cuts = [
  _Cut(Offset(-3, 1088), Offset(-3, 560), Offset(-3, 1480)),
  _Cut(Offset(95, 1164), Offset(85, 640), Offset(85, 1480)),
  _Cut(Offset(190, 1181), Offset(172, 745), Offset(205, 1480)),
  _Cut(Offset(285, 1149), Offset(230, 805), Offset(350, 1450)),
  _Cut(Offset(370, 1045), Offset(277, 810), Offset(545, 1235)),
  _Cut(Offset(450, 845), Offset(300, 725), Offset(665, 945)),
  _Cut(Offset(545, 614), Offset(368, 460), Offset(665, 774)),
  _Cut(Offset(670, 466), Offset(570, 225), Offset(760, 780)),
  _Cut(Offset(819, 416), Offset(819, 150), Offset(819, 860)),
];

/// How far each cut is from the tone of the dip, at 0, to that of the climb,
/// at 1.
const _climb = [0.0, 0.0, 0.35, 0.7, 1.0, 1.0, 1.0, 0.0, 0.0];

/// How far each cut then goes towards the tone of the shoulder, where the
/// climb bends over.
const _shoulder = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.7, 1.0, 0.2];

/// One line of a single color along the band: its tone in the dip, on the
/// climb and at the shoulder, and how far from the ridge it crosses each cut.
class _Line {
  const _Line(this.dip, this.climb, this.shoulder, this.reach);

  final Color dip;
  final Color climb;
  final Color shoulder;
  final List<double> reach;

  /// The color at a cut: the dip mixed towards the climb by [_climb], then
  /// towards the shoulder by [_shoulder].
  Color tone(int cut) => mix(
        mix(dip, climb, _climb[cut]),
        shoulder,
        _shoulder[cut],
      );
}

/// The lines, from the dark on the blue side to the dark on the red side.
const _lines = [
  _Line(
    black,
    black,
    black,
    [388, 395, 348, 294, 204, 150, 150, 188, 226],
  ),
  _Line(
    C(0xff0e0112),
    C(0xff0f0111),
    C(0xff0f0111),
    [325, 318, 274, 223, 165, 106, 104, 138, 170],
  ),
  _Line(
    C(0xff16042d),
    C(0xff17052a),
    C(0xff17052c),
    [265, 265, 220, 178, 135, 88, 90, 117, 152],
  ),
  _Line(
    C(0xff1a1458),
    C(0xff191454),
    C(0xff191656),
    [212, 204, 162, 134, 105, 67, 70, 92, 116],
  ),
  _Line(
    C(0xff2a2ba4),
    C(0xff2831a6),
    C(0xff2831a6),
    [157, 146, 114, 97, 77, 49, 54, 68, 88],
  ),
  _Line(
    C(0xff4a3dcb),
    C(0xff4046cc),
    C(0xff4549d8),
    [128, 118, 89, 77, 63, 40, 43, 56, 72],
  ),
  _Line(
    C(0xff724adb),
    C(0xff6b5cea),
    C(0xff6b5cee),
    [102, 95, 71, 62, 51, 33, 35, 46, 60],
  ),
  _Line(
    C(0xffae68e0),
    C(0xffa27ef0),
    C(0xffa480f7),
    [76, 70, 52, 48, 39, 24, 26, 35, 44],
  ),
  _Line(
    C(0xffd588d7),
    C(0xffc9a0ec),
    C(0xffc8a6f8),
    [55, 51, 36, 33, 26, 16, 19, 26, 29],
  ),
  _Line(
    C(0xffd8bfd1),
    C(0xffd6bcda),
    C(0xffd7cafc),
    [32, 27, 19, 20, 16, 8, 11, 17, 15],
  ),
  _Line(
    C(0xffdad3b9),
    C(0xffd7ccb6),
    C(0xffd9e6ee),
    [14, 9, 3, 6, 5, 2, 3, 6, 6],
  ),
  _Line(
    C(0xffdbd886),
    C(0xffd5cb8a),
    C(0xffd5e491),
    [-1, -4, -9, -4, 0, -2, -6, -9, -9],
  ),
  _Line(
    C(0xffdacd4b),
    C(0xffd3c450),
    C(0xffd7cc4e),
    [-23, -21, -21, -13, -8, -9, -12, -16, -22],
  ),
  _Line(
    C(0xffd69f2a),
    C(0xffcb972f),
    C(0xffd0982f),
    [-46, -41, -36, -26, -17, -17, -21, -26, -36],
  ),
  _Line(
    C(0xffd25720),
    C(0xffc7571e),
    C(0xffcb5720),
    [-70, -59, -51, -38, -27, -24, -29, -36, -51],
  ),
  _Line(
    C(0xffca0c20),
    C(0xffba0c1c),
    C(0xffc50b1f),
    [-96, -79, -67, -54, -39, -35, -41, -50, -67],
  ),
  _Line(
    C(0xffb30120),
    C(0xffab011d),
    C(0xffb10120),
    [-116, -94, -77, -62, -46, -38, -47, -61, -88],
  ),
  _Line(
    C(0xff5e000d),
    C(0xff5f000f),
    C(0xff5f000d),
    [-170, -131, -108, -91, -72, -65, -78, -102, -134],
  ),
  _Line(
    C(0xff330008),
    C(0xff340007),
    C(0xff330006),
    [-198, -150, -125, -110, -92, -82, -103, -132, -172],
  ),
  _Line(
    C(0xff140102),
    C(0xff140102),
    C(0xff140102),
    [-242, -186, -159, -150, -126, -119, -151, -187, -240],
  ),
  _Line(
    black,
    black,
    black,
    [-326, -252, -226, -218, -188, -184, -234, -305, -385],
  ),
];

/// How far along the band each cut is, from 0 to 1, measured on the ridge.
final List<double> _along = () {
  final lengths = [0.0];
  for (var i = 1; i < _cuts.length; i++) {
    lengths.add(
      lengths.last + (_cuts[i].ridge - _cuts[i - 1].ridge).distance,
    );
  }
  return [for (final l in lengths) l / lengths.last];
}();

/// A curve through one point on each cut, with no jump in how it bends.
class _Curve {
  _Curve(this.points) {
    final last = points.length - 1;
    double step(int i) => _along[i + 1] - _along[i];
    Offset slope(int i) => (points[i + 1] - points[i]) / step(i);

    // Each pass brings the bend on the two sides of every point closer to
    // each other. The first and the last stretch are parabolas.
    for (var pass = 0; pass < 12; pass++) {
      for (var i = 1; i < last; i++) {
        final a = step(i - 1);
        final b = step(i);
        _slopes[i] = ((slope(i - 1) * b + slope(i) * a) * 3 -
                _slopes[i - 1] * b -
                _slopes[i + 1] * a) /
            (2 * (a + b));
      }
      _slopes[0] = slope(0) * 2 - _slopes[1];
      _slopes[last] = slope(last - 1) * 2 - _slopes[last - 1];
    }
  }

  final List<Offset> points;
  late final List<Offset> _slopes = List.filled(points.length, Offset.zero);

  /// Where the curve is at [u]; it is on `points[i]` at `_along[i]`.
  Offset at(double u) {
    var i = 0;
    while (i < points.length - 2 && u > _along[i + 1]) {
      i++;
    }
    final h = _along[i + 1] - _along[i];
    final f = (u - _along[i]) / h;
    final p = points[i];
    final q = points[i + 1];
    final m = _slopes[i] * h;
    final n = _slopes[i + 1] * h;
    return p +
        m * f +
        ((q - p) * 3 - m * 2 - n) * (f * f) +
        ((p - q) * 2 + m + n) * (f * f * f);
  }
}

final GalleryEntry spectrumEntry = still(
  'Spectrum',
  'One mesh on black, bent into an S, whose rows are lines of a single color, '
      'close together on the climb and further apart in the dip and at the '
      'crest.',
  (k) {
    final bend = k[0];
    final width = k[1];
    final glow = k[2];

    // The core of the band scales with its width; past it the dark tails
    // stretch with the glow.
    double reach(double r) {
      const core = 60.0;
      final a = r.abs();
      return r.sign *
          (math.min(a, core) * width + math.max(a - core, 0) * width * glow);
    }

    // The bend moves each cut up or down with its ridge, by how far the ridge
    // is from the height the wave turns around.
    Offset place(_Cut cut, double r) {
      const middle = 800;
      final p = cut.at(reach(r));
      final lift = (cut.ridge.dy - middle) * (bend - 1);
      return Offset(p.dx / _size.width, (p.dy + lift) / _size.height);
    }

    final rows = [
      for (final line in _lines)
        _Curve([
          for (final (i, cut) in _cuts.indexed) place(cut, line.reach[i]),
        ]),
    ];
    return surface(
      cols: _cuts.length,
      rows: _lines.length,
      bg: black,
      smoothColors: false,
      space: OMeshColorSpace.linear,
      us: _along,
      at: (row, u) => rows[row].at(u),
      color: (row, col, _) => _lines[row].tone(col),
    );
  },
  knobs: const [
    Knob('Bend', 1, min: 0.7, max: 1.2),
    Knob('Width', 1, min: 0.5, max: 1.25),
    Knob('Glow', 1, min: 0.5, max: 1.2),
  ],
  aspect: 816 / 1456,
);
