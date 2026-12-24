import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 992 / 1200;

/// How fast the edge of the planet falls away: it drops by this much times
/// the square of x.
const double _curvature = 0.3115;

/// The shortest and the longest reach of the light; 1 is the default.
const double _shortest = 0.92;
const double _longest = 1.3;

/// One column of the light: a line that crosses the edge of the planet.
///
/// It comes from [top], bends at [crest] and at [rim], and leaves toward
/// [end]. At the crossing the crest and the rim are the two sides of the
/// light; everywhere else they are one point.
class _Ray {
  const _Ray(this.top, this.crest, this.rim, this.end, this.stops);

  final Offset top;
  final Offset crest;
  final Offset rim;
  final Offset end;

  /// How far along the ray each row sits, and its color. Distances are in
  /// picture heights from the crest: negative toward [top], positive toward
  /// [end].
  final List<(double, C)> stops;

  /// The point [d] picture heights along the ray from the crest.
  Offset at(double d) {
    if (d <= 0) return crest + _unit(crest, top) * -d;
    final gap = _length(rim - crest);
    if (d <= gap) return crest + _unit(crest, rim) * d;
    return rim + _unit(rim, end) * (d - gap);
  }

  /// Where row [row] crosses the ray when the light reaches [reach] times as
  /// far.
  ///
  /// Above the crest the reach acts in full on the left and fades out through
  /// the crossing, by x 0.85. Below the rim it fades in through the crossing,
  /// from x 0.6 to 0.8. Between the crest and the rim nothing moves.
  Offset row(int row, double reach) {
    final d = stops[row].$1;
    if (d <= 0) {
      final above = 1 - smooth((crest.dx - 0.45) / 0.4);
      return at(d * (1 + (reach - 1) * above));
    }
    final gap = _length(rim - crest);
    if (d <= gap) return at(d);
    final below = smooth((crest.dx - 0.6) / 0.2);
    return at(gap + (d - gap) * (1 + (reach - 1) * below));
  }
}

double _length(Offset o) => Offset(o.dx * _aspect, o.dy).distance;

Offset _unit(Offset from, Offset to) => (to - from) / _length(to - from);

const _rays = [
  _Ray(
    Offset(-0.004, 0.1),
    Offset(-0.004, 0.4515),
    Offset(-0.004, 0.4515),
    Offset(-0.004, 0.64),
    [
      (-0.31, black),
      (-0.25, C(0xff060523)),
      (-0.21, C(0xff0c104e)),
      (-0.178, C(0xff161b88)),
      (-0.15, C(0xff242bc8)),
      (-0.122, C(0xff3343ea)),
      (-0.095, C(0xff3e56f9)),
      (-0.065, C(0xff4363fd)),
      (-0.035, C(0xff3c60fa)),
      (-0.0215, C(0xff3d63f8)),
      (-0.008, C(0xff4466f3)),
      (0.0005, C(0xff3d4cdd)),
      (0.0045, C(0xff283dc6)),
      (0.009, C(0xff2032b4)),
      (0.017, C(0xff152193)),
      (0.033, C(0xff0e1160)),
      (0.06, C(0xff050526)),
      (0.09, C(0xff01010f)),
      (0.12, black),
    ],
  ),
  _Ray(
    Offset(0.09, 0.1),
    Offset(0.09, 0.4541),
    Offset(0.09, 0.4541),
    Offset(0.089, 0.64),
    [
      (-0.32, black),
      (-0.257, C(0xff050520)),
      (-0.216, C(0xff0c114b)),
      (-0.182, C(0xff1c1e90)),
      (-0.155, C(0xff2d2fd2)),
      (-0.127, C(0xff3f51f5)),
      (-0.1, C(0xff5879ff)),
      (-0.075, C(0xff7596ff)),
      (-0.045, C(0xff7592ff)),
      (-0.022, C(0xff7292ff)),
      (-0.005, C(0xff8a9afc)),
      (-0.0003, C(0xff8e8cf4)),
      (0.004, C(0xff5760e0)),
      (0.0083, C(0xff3843d0)),
      (0.0162, C(0xff1f2ca1)),
      (0.0325, C(0xff0e125f)),
      (0.06, C(0xff060524)),
      (0.092, C(0xff02010e)),
      (0.123, black),
    ],
  ),
  _Ray(
    Offset(0.1417, 0.1),
    Offset(0.14, 0.4576),
    Offset(0.14, 0.4576),
    Offset(0.1362, 0.6372),
    [
      (-0.3233, black),
      (-0.2614, C(0xff05051f)),
      (-0.2216, C(0xff0b1148)),
      (-0.1881, C(0xff1a1d8f)),
      (-0.16, C(0xff2f2ed6)),
      (-0.132, C(0xff4055f9)),
      (-0.1061, C(0xff5982fe)),
      (-0.0811, C(0xff8ea3ff)),
      (-0.0478, C(0xffa0aaff)),
      (-0.0225, C(0xff98a6ff)),
      (-0.0055, C(0xffb6b5ff)),
      (-0.0007, C(0xffb7a4f5)),
      (0.0036, C(0xff7a74e7)),
      (0.008, C(0xff3d4ad7)),
      (0.0159, C(0xff252fa7)),
      (0.0322, C(0xff0e145e)),
      (0.06, C(0xff060625)),
      (0.0931, C(0xff02020d)),
      (0.1286, black),
    ],
  ),
  _Ray(
    Offset(0.2055, 0.1),
    Offset(0.2, 0.464),
    Offset(0.2, 0.464),
    Offset(0.1887, 0.6325),
    [
      (-0.3275, black),
      (-0.2665, C(0xff050521)),
      (-0.2277, C(0xff0b1047)),
      (-0.1947, C(0xff1a1b8d)),
      (-0.1657, C(0xff312dd7)),
      (-0.1377, C(0xff3e59fb)),
      (-0.1125, C(0xff588bff)),
      (-0.0873, C(0xffa7b5ff)),
      (-0.0507, C(0xffc0c4fe)),
      (-0.0225, C(0xffc6c6fe)),
      (-0.0055, C(0xffe2d1fe)),
      (-0.001, C(0xffdfb6f3)),
      (0.0032, C(0xff927eea)),
      (0.0077, C(0xff454dd5)),
      (0.0157, C(0xff2a30a8)),
      (0.032, C(0xff0f145b)),
      (0.06, C(0xff050623)),
      (0.0943, C(0xff02020d)),
      (0.1345, black),
    ],
  ),
  _Ray(
    Offset(0.2955, 0.1),
    Offset(0.28, 0.4759),
    Offset(0.28, 0.4759),
    Offset(0.2473, 0.6225),
    [
      (-0.3335, black),
      (-0.2725, C(0xff050520)),
      (-0.2343, C(0xff0b0f48)),
      (-0.2013, C(0xff1a1c90)),
      (-0.1723, C(0xff3030dd)),
      (-0.1443, C(0xff395dfe)),
      (-0.1185, C(0xff5298fe)),
      (-0.0927, C(0xffa7c4fe)),
      (-0.0533, C(0xffd1d7ff)),
      (-0.0225, C(0xffe2ddfe)),
      (-0.0055, C(0xfff9e3fe)),
      (-0.0011, C(0xffefc0ea)),
      (0.0028, C(0xffa77de9)),
      (0.0075, C(0xff4d50d6)),
      (0.0155, C(0xff2b2ea4)),
      (0.032, C(0xff101254)),
      (0.06, C(0xff05041f)),
      (0.0957, C(0xff03030d)),
      (0.1405, black),
    ],
  ),
  _Ray(
    Offset(0.4208, 0.1123),
    Offset(0.38, 0.4965),
    Offset(0.38, 0.4965),
    Offset(0.2835, 0.6311),
    [
      (-0.3455, black),
      (-0.2765, C(0xff060525)),
      (-0.2391, C(0xff0b114f)),
      (-0.2042, C(0xff1f1ea2)),
      (-0.174, C(0xff3239ea)),
      (-0.146, C(0xff3870ff)),
      (-0.1188, C(0xff5aadfd)),
      (-0.0928, C(0xffa3ccff)),
      (-0.0534, C(0xffcbdffe)),
      (-0.0225, C(0xffe6eafe)),
      (-0.0055, C(0xfffeeffc)),
      (-0.0012, C(0xfff1b3e0)),
      (0.0027, C(0xffaa77db)),
      (0.0078, C(0xff544dce)),
      (0.016, C(0xff302da0)),
      (0.0323, C(0xff111454)),
      (0.06, C(0xff050522)),
      (0.1003, C(0xff04040f)),
      (0.1562, black),
    ],
  ),
  _Ray(
    Offset(0.5582, 0.1307),
    Offset(0.47, 0.522),
    Offset(0.47, 0.522),
    Offset(0.2874, 0.6726),
    [
      (-0.362, black),
      (-0.2805, C(0xff070728)),
      (-0.2378, C(0xff0f145f)),
      (-0.1996, C(0xff2727b9)),
      (-0.1683, C(0xff3341ef)),
      (-0.1396, C(0xff3c76ff)),
      (-0.1112, C(0xff5cadfe)),
      (-0.0852, C(0xff9dcbfe)),
      (-0.0498, C(0xffc9e4fc)),
      (-0.0225, C(0xffe9f0ff)),
      (-0.0062, C(0xffffecf7)),
      (-0.0007, C(0xfff9a5c9)),
      (0.0035, C(0xffad73d2)),
      (0.0092, C(0xff5f4ec2)),
      (0.0183, C(0xff322e9d)),
      (0.0373, C(0xff131557)),
      (0.0689, C(0xff050524)),
      (0.1187, C(0xff02020d)),
      (0.1918, black),
    ],
  ),
  _Ray(
    Offset(0.668, 0.1468),
    Offset(0.53, 0.5433),
    Offset(0.53, 0.5433),
    Offset(0.2729, 0.7246),
    [
      (-0.377, black),
      (-0.2843, C(0xff08092c)),
      (-0.233, C(0xff121768)),
      (-0.1916, C(0xff2325b1)),
      (-0.1597, C(0xff353ce4)),
      (-0.1299, C(0xff4162fb)),
      (-0.101, C(0xff5196fe)),
      (-0.075, C(0xff9dc4fe)),
      (-0.045, C(0xffcde6ff)),
      (-0.0225, C(0xffecf3ff)),
      (-0.0062, C(0xffffe0ee)),
      (0, C(0xfff9a0c6)),
      (0.0048, C(0xffb275cf)),
      (0.0111, C(0xff6451c3)),
      (0.0214, C(0xff332f9f)),
      (0.0446, C(0xff121456)),
      (0.0823, C(0xff060625)),
      (0.1423, C(0xff03040e)),
      (0.232, black),
    ],
  ),
  _Ray(
    Offset(0.755, 0.185),
    Offset(0.572, 0.5375),
    Offset(0.565, 0.5575),
    Offset(0.24, 0.785),
    [
      (-0.375, black),
      (-0.2625, C(0xff090a31)),
      (-0.1985, C(0xff13196e)),
      (-0.1465, C(0xff2d28b8)),
      (-0.113, C(0xff393edc)),
      (-0.0865, C(0xff4061f5)),
      (-0.065, C(0xff5386ff)),
      (-0.0462, C(0xff8db6fd)),
      (-0.0235, C(0xffcbe1ff)),
      (-0.003, C(0xfff5f6ff)),
      (0.0118, C(0xfffeedf9)),
      (0.0215, C(0xfffb9dc1)),
      (0.0265, C(0xffbc77cf)),
      (0.032, C(0xff775bcc)),
      (0.0422, C(0xff3b37b0)),
      (0.068, C(0xff151965)),
      (0.109, C(0xff09092b)),
      (0.177, C(0xff020412)),
      (0.33, black),
    ],
  ),
  _Ray(
    Offset(0.82, 0.23),
    Offset(0.597, 0.5275),
    Offset(0.58, 0.567),
    Offset(0.21, 0.83),
    [
      (-0.37, black),
      (-0.24, C(0xff0b0c3c)),
      (-0.165, C(0xff131969)),
      (-0.103, C(0xff2e2bb6)),
      (-0.068, C(0xff3548dc)),
      (-0.045, C(0xff4a6efa)),
      (-0.031, C(0xff5e91ff)),
      (-0.0195, C(0xff97b8fe)),
      (-0.004, C(0xffccddfc)),
      (0.0145, C(0xfff6faff)),
      (0.0318, C(0xffffe7f3)),
      (0.041, C(0xfff69ac7)),
      (0.048, C(0xffa36ed3)),
      (0.056, C(0xff574ec8)),
      (0.0625, C(0xff3d3bb7)),
      (0.09, C(0xff161b6a)),
      (0.133, C(0xff08092e)),
      (0.207, C(0xff010312)),
      (0.41, black),
    ],
  ),
  _Ray(
    Offset(0.838, 0.29),
    Offset(0.638, 0.5425),
    Offset(0.612, 0.594),
    Offset(0.205, 0.875),
    [
      (-0.395, black),
      (-0.2575, C(0xff090a32)),
      (-0.165, C(0xff0d124d)),
      (-0.0965, C(0xff1a1c7b)),
      (-0.058, C(0xff282fac)),
      (-0.027, C(0xff4858ec)),
      (-0.0145, C(0xff5f7cff)),
      (-0.0065, C(0xff7b9dfc)),
      (0.0025, C(0xffbccafe)),
      (0.014, C(0xfff2f6ff)),
      (0.031, C(0xfffcecfc)),
      (0.0465, C(0xfff3a6db)),
      (0.0565, C(0xffa47ae3)),
      (0.068, C(0xff5350d7)),
      (0.085, C(0xff3032af)),
      (0.1125, C(0xff171d6e)),
      (0.1715, C(0xff090931)),
      (0.2785, C(0xff050619)),
      (0.547, black),
    ],
  ),
  _Ray(
    Offset(0.85, 0.36),
    Offset(0.68, 0.5785),
    Offset(0.645, 0.62),
    Offset(0.2, 0.92),
    [
      (-0.42, black),
      (-0.275, C(0xff0b0b39)),
      (-0.165, C(0xff080933)),
      (-0.09, C(0xff0d0f44)),
      (-0.048, C(0xff1b1e76)),
      (-0.023, C(0xff383dc5)),
      (-0.0105, C(0xff5c6efd)),
      (-0.0045, C(0xff7b9bff)),
      (0.0006, C(0xffb1c9fb)),
      (0.005, C(0xffdee6fd)),
      (0.0135, C(0xfff2effe)),
      (0.043, C(0xffddb0f0)),
      (0.057, C(0xff8d85f3)),
      (0.073, C(0xff5159e7)),
      (0.094, C(0xff353dbf)),
      (0.135, C(0xff171e73)),
      (0.21, C(0xff0b0f3c)),
      (0.35, C(0xff04051d)),
      (0.62, black),
    ],
  ),
  _Ray(
    Offset(0.9042, 0.36),
    Offset(0.73, 0.6094),
    Offset(0.73, 0.6094),
    Offset(0.2167, 1.0533),
    [
      (-0.4325, black),
      (-0.3, C(0xff0b0b3c)),
      (-0.1817, C(0xff04031b)),
      (-0.0775, C(0xff06061e)),
      (-0.0388, C(0xff10124a)),
      (-0.0201, C(0xff282ca1)),
      (-0.0097, C(0xff475ef2)),
      (-0.0046, C(0xff6393fd)),
      (-0.0012, C(0xff82b5fb)),
      (0.0012, C(0xffcde5fc)),
      (0.0064, C(0xffe6e8ff)),
      (0.0422, C(0xffe5daff)),
      (0.0645, C(0xffb6b0ff)),
      (0.0855, C(0xff6e82ff)),
      (0.1182, C(0xff4055e3)),
      (0.17, C(0xff2134b1)),
      (0.2558, C(0xff141a74)),
      (0.3917, C(0xff0a0b3b)),
      (0.7033, C(0xff020208)),
    ],
  ),
  _Ray(
    Offset(0.9516, 0.36),
    Offset(0.785, 0.6389),
    Offset(0.785, 0.6389),
    Offset(0.3381, 1.0913),
    [
      (-0.4463, black),
      (-0.3191, C(0xff0b0d3d)),
      (-0.1685, C(0xff02010d)),
      (-0.0712, C(0xff030212)),
      (-0.037, C(0xff0e0d38)),
      (-0.0195, C(0xff222993)),
      (-0.0095, C(0xff3e58e3)),
      (-0.0048, C(0xff5f89fe)),
      (-0.0017, C(0xff7eaaf7)),
      (0.0008, C(0xffd2e7fd)),
      (0.0061, C(0xffe0e5ff)),
      (0.0465, C(0xffd8d9ff)),
      (0.0739, C(0xffbacdfe)),
      (0.1004, C(0xff76a5fc)),
      (0.1382, C(0xff4479ff)),
      (0.1956, C(0xff314af2)),
      (0.2762, C(0xff2c24b7)),
      (0.3747, C(0xff10146a)),
      (0.6437, C(0xff04051e)),
    ],
  ),
  _Ray(
    Offset(1, 0.36),
    Offset(0.85, 0.6756),
    Offset(0.85, 0.6756),
    Offset(0.565, 1.1),
    [
      (-0.4675, black),
      (-0.345, C(0xff0a0f44)),
      (-0.1779, C(0xff000002)),
      (-0.0597, C(0xff060416)),
      (-0.037, C(0xff0e0f39)),
      (-0.0195, C(0xff222a92)),
      (-0.0102, C(0xff3a52d9)),
      (-0.0052, C(0xff5980fa)),
      (-0.0016, C(0xff749efc)),
      (0.0009, C(0xffb5d4fe)),
      (0.006, C(0xffd6e1ff)),
      (0.043, C(0xffc4befe)),
      (0.07, C(0xffaab1fe)),
      (0.0975, C(0xff679eff)),
      (0.135, C(0xff3d85ff)),
      (0.195, C(0xff3a4fff)),
      (0.2675, C(0xff362de1)),
      (0.34, C(0xff21219c)),
      (0.55, C(0xff101769)),
    ],
  ),
  _Ray(
    Offset(1.0399, 0.36),
    Offset(0.917, 0.7195),
    Offset(0.917, 0.7195),
    Offset(0.8252, 1.1),
    [
      (-0.5028, black),
      (-0.3799, C(0xff0a1045)),
      (-0.2234, C(0xff010001)),
      (-0.067, C(0xff030312)),
      (-0.0376, C(0xff0b0d37)),
      (-0.0195, C(0xff2631a2)),
      (-0.0102, C(0xff3c55d9)),
      (-0.0048, C(0xff5479f7)),
      (-0.0012, C(0xff6793fb)),
      (0.0014, C(0xff86b3ff)),
      (0.007, C(0xff9ebdff)),
      (0.0326, C(0xff89a4ff)),
      (0.0554, C(0xff5887fe)),
      (0.0793, C(0xff3e69f9)),
      (0.1115, C(0xff3650ee)),
      (0.1629, C(0xff3135d2)),
      (0.2215, C(0xff2e24b2)),
      (0.288, C(0xff201f91)),
      (0.4345, C(0xff211f96)),
    ],
  ),
  _Ray(
    Offset(1.085, 0.36),
    Offset(1.004, 0.786),
    Offset(1.004, 0.786),
    Offset(1.004, 1.1),
    [
      (-0.565, black),
      (-0.44, C(0xff0a1044)),
      (-0.2794, C(0xff010104)),
      (-0.0769, C(0xff080824)),
      (-0.045, C(0xff080a2c)),
      (-0.025, C(0xff1e2a92)),
      (-0.012, C(0xff324fde)),
      (-0.004, C(0xff3c6bf6)),
      (0.002, C(0xff437ffe)),
      (0.005, C(0xff407cff)),
      (0.008, C(0xff3a7aff)),
      (0.022, C(0xff3475fd)),
      (0.036, C(0xff3069fe)),
      (0.052, C(0xff2e5bf1)),
      (0.075, C(0xff2c42d3)),
      (0.105, C(0xff282baa)),
      (0.15, C(0xff241e89)),
      (0.2, C(0xff1b1872)),
      (0.345, C(0xff1b1872)),
    ],
  ),
];

/// Where the columns sit along the rows, by the x of their crest.
final List<double> _us = [
  for (final r in _rays)
    (r.crest.dx - _rays.first.crest.dx) /
        (_rays.last.crest.dx - _rays.first.crest.dx),
];

/// A smooth curve through [points], which sit at [_us].
Offset _through(List<Offset> points, double u) {
  Offset slope(int i) {
    if (i == 0) return (points[1] - points[0]) / (_us[1] - _us[0]);
    if (i == points.length - 1) {
      return (points[i] - points[i - 1]) / (_us[i] - _us[i - 1]);
    }
    final a = _us[i] - _us[i - 1];
    final b = _us[i + 1] - _us[i];
    final before = (points[i] - points[i - 1]) / a;
    final after = (points[i + 1] - points[i]) / b;
    return (before * b + after * a) / (a + b);
  }

  var i = 0;
  while (i < points.length - 2 && u > _us[i + 1]) {
    i++;
  }
  final h = _us[i + 1] - _us[i];
  final t = (u - _us[i]) / h;
  final s = 1 - t;
  return points[i] * (s * s * (1 + 2 * t)) +
      slope(i) * (h * t * s * s) +
      points[i + 1] * (t * t * (3 - 2 * t)) -
      slope(i + 1) * (h * t * t * s);
}

/// Slides [p] along the edge of the planet, by [shift] at mid-width and not
/// at all at the sides. The edge itself keeps its curve.
Offset _slide(Offset p, double shift) {
  if (p.dx <= 0 || p.dx >= 1) return p;
  final wave = math.sin(math.pi * p.dx);
  final x = p.dx + shift * wave * wave;
  return Offset(x, p.dy + _curvature * (x * x - p.dx * p.dx));
}

/// The light, the edge of the planet, the dark on both sides of it and the
/// faint navy that runs from the light to the right edge. The black background
/// fills what the mesh leaves open.
OMeshRect _light(double shift, double reach) {
  final rows = [
    for (var row = 0; row < _rays.first.stops.length; row++)
      [for (final ray in _rays) ray.row(row, reach)],
  ];
  return surface(
    cols: _rays.length,
    rows: rows.length,
    us: _us,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    bg: black,
    at: (row, u) => _slide(_through(rows[row], u), shift),
    color: (row, col, _) => _rays[col].stops[row].$2,
  );
}

final GalleryEntry daybreakEntry = still(
  'Daybreak',
  "Rows of one mesh fan out above the planet's edge, squeeze through the "
      'crossing and fan out below it.',
  (k) => _light(lerpD(-0.1, 0.1, k[0]), lerpD(_shortest, _longest, k[1])),
  knobs: const [
    Knob('Crossing', 0.5),
    Knob('Glow', (1 - _shortest) / (_longest - _shortest)),
  ],
  aspect: _aspect,
);

/// The grain every mesh of the example is drawn with.
const daybreakGrain = OMeshGrain(
  amount: 0.012,
  scatter: 0,
  shadows: 0.5,
  midtones: 0.9,
  highlights: 0.3,
);
