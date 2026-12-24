import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 992 / 1200;

/// The edge of the planet is a curve that starts at this height on the left
/// and falls by [_curvature] times the square of x.
const double _limbTop = 0.4515;
const double _curvature = 0.3115;

/// Where the light crosses the edge of the planet when no pointer is over the
/// picture. A pointer at this point gives the same picture.
const _crossing = Offset(0.615, 0.57);

/// How low the mesh reaches. Points this low do not move up or down.
const double _floor = 1.1;

/// One column of the light: a line that crosses the edge of the planet.
///
/// It comes from [top], bends at [crest] and at [rim], and leaves toward
/// [end]. At the crossing the crest and the rim are the two sides of the
/// light; everywhere else they are one point.
class _Ray {
  _Ray(this.top, this.crest, this.rim, this.end, this.stops);

  final Offset top;
  final Offset crest;
  final Offset rim;
  final Offset end;

  /// How far along the ray each row sits, and its color. Distances are in
  /// picture heights from the crest: negative toward [top], positive toward
  /// [end].
  final List<(double, C)> stops;

  /// The distance from the crest to the rim.
  late final double gap = _length(rim - crest);

  /// One picture height along each leg of the ray.
  late final Offset up = _unit(crest, top);
  late final Offset across = gap == 0 ? Offset.zero : _unit(crest, rim);
  late final Offset down = _unit(rim, end);

  /// How much each side of the edge is the lit one, from 0 to 1.
  late final double above = 1 - smooth((crest.dx - 0.45) / 0.4);
  late final double below = smooth((crest.dx - 0.6) / 0.2);

  /// How much of the crossing the ray is, from 0 to 1.
  late final double middle = bell(crest.dx - _crossing.dx, 0.115);

  /// How much of the light below the crossing the ray is, from 0 to 1.
  late final double belly = bell(crest.dx - 0.845, 0.06);

  /// Where each row crosses the ray, with the light shaped by [glow].
  List<Offset> place(_Glow glow) {
    final waist = (glow.waist - 1) * middle;

    Offset row(int i) {
      final d = stops[i].$1;
      if (d <= 0) return crest + up * _spread(-d, glow, above, waist);
      if (d <= gap) return crest + across * d;
      final past = d - gap;
      var far = _spread(past, glow, below, waist) * (1 + glow.swell * belly);
      // Light that grows does so less and less far from the edge.
      if (far > past) far = past + (far - past) / (1 + past / 0.3);
      // The last row never comes closer, so the light fills the lower corner.
      final last = i == stops.length - 1;
      return rim + down * (last ? math.max(far, past) : far);
    }

    return [for (var i = 0; i < stops.length; i++) row(i)];
  }

  /// The distance [d] from the edge of the planet, stretched by the [waist]
  /// near the crossing, then by the reach of the light on its lit side and by
  /// the thickness of the air on its dark side. [lit] is 1 on the lit side.
  /// The waist and the air stretch what is near the edge and push what is far
  /// from it by a fixed step.
  static double _spread(double d, _Glow glow, double lit, double waist) {
    final w = d + waist * d / (1 + d / 0.08);
    final dark = w + (glow.air - 1) * w / (1 + w / 0.06);
    return lerpD(dark, w * glow.reach, lit);
  }
}

/// How the light is shaped; 1 is the default of each but [swell].
class _Glow {
  const _Glow({
    required this.reach,
    required this.waist,
    required this.air,
    required this.swell,
  });

  /// How far the light reaches from the edge of the planet.
  final double reach;

  /// How wide the light is where it crosses the edge.
  final double waist;

  /// How thick the blue on the dark side of the edge is.
  final double air;

  /// How much deeper the light hangs in the middle of its lower half; 0 is
  /// the default.
  final double swell;
}

double _length(Offset o) => Offset(o.dx * _aspect, o.dy).distance;

Offset _unit(Offset from, Offset to) => (to - from) / _length(to - from);

final _rays = [
  _Ray(
    const Offset(-0.004, 0.1),
    const Offset(-0.004, 0.4515),
    const Offset(-0.004, 0.4515),
    const Offset(-0.004, 0.64),
    const [
      (-0.317, black),
      (-0.215, C(0xff0b0f46)),
      (-0.17, C(0xff1a1f9b)),
      (-0.13, C(0xff303ce5)),
      (-0.095, C(0xff3d58fa)),
      (-0.065, C(0xff4664fd)),
      (-0.035, C(0xff4063fb)),
      (-0.006, C(0xff4a64f0)),
      (0.0005, C(0xff4250dd)),
      (0.005, C(0xff2b3cc4)),
      (0.014, C(0xff19259e)),
      (0.032, C(0xff0e1262)),
      (0.057, C(0xff06052b)),
      (0.115, black),
    ],
  ),
  _Ray(
    const Offset(0.135, 0.1),
    const Offset(0.1, 0.4546),
    const Offset(0.1, 0.4546),
    const Offset(0.098, 0.638),
    const [
      (-0.32, black),
      (-0.215, C(0xff0c124e)),
      (-0.175, C(0xff2424ae)),
      (-0.14, C(0xff3845ec)),
      (-0.112, C(0xff506ffe)),
      (-0.079, C(0xff879dfe)),
      (-0.044, C(0xff8fa1fe)),
      (-0.006, C(0xff9ba6fe)),
      (-0.0003, C(0xff9892f3)),
      (0.0045, C(0xff5a62e1)),
      (0.013, C(0xff2736b5)),
      (0.031, C(0xff101566)),
      (0.057, C(0xff070727)),
      (0.12, black),
    ],
  ),
  _Ray(
    const Offset(0.28, 0.1),
    const Offset(0.22, 0.4666),
    const Offset(0.22, 0.4666),
    const Offset(0.202, 0.63),
    const [
      (-0.322, black),
      (-0.222, C(0xff0d1257)),
      (-0.18, C(0xff2826be)),
      (-0.146, C(0xff394df7)),
      (-0.12, C(0xff5083fe)),
      (-0.096, C(0xff8fb0fe)),
      (-0.069, C(0xffbbc4fe)),
      (-0.0068, C(0xffe5d5fd)),
      (-0.0012, C(0xffe8bcf0)),
      (0.0055, C(0xff6660df)),
      (0.013, C(0xff3238b6)),
      (0.031, C(0xff11155c)),
      (0.058, C(0xff070724)),
      (0.13, black),
    ],
  ),
  _Ray(
    const Offset(0.5582, 0.1307),
    const Offset(0.47, 0.522),
    const Offset(0.47, 0.522),
    const Offset(0.2874, 0.6726),
    const [
      (-0.347, black),
      (-0.246, C(0xff0c1251)),
      (-0.2, C(0xff2626bc)),
      (-0.163, C(0xff364cf5)),
      (-0.128, C(0xff428fff)),
      (-0.1, C(0xff7cbbfe)),
      (-0.062, C(0xffbbdcfe)),
      (-0.0078, C(0xfffdeefa)),
      (-0.0004, C(0xfff8a1c6)),
      (0.0055, C(0xff9069cf)),
      (0.0135, C(0xff403baf)),
      (0.032, C(0xff191b67)),
      (0.072, C(0xff050724)),
      (0.22, black),
    ],
  ),
  _Ray(
    const Offset(0.755, 0.185),
    const Offset(0.572, 0.5375),
    const Offset(0.565, 0.5575),
    const Offset(0.24, 0.785),
    const [
      (-0.367, black),
      (-0.24, C(0xff0e124a)),
      (-0.165, C(0xff212198)),
      (-0.113, C(0xff383edc)),
      (-0.08, C(0xff446bf8)),
      (-0.056, C(0xff679efe)),
      (-0.03, C(0xffbcd4fe)),
      (0.0072, C(0xfff9f0fc)),
      (0.0202, C(0xfffba4c8)),
      (0.0288, C(0xffa56ece)),
      (0.042, C(0xff3e39b0)),
      (0.065, C(0xff181a6a)),
      (0.112, C(0xff070727)),
      (0.36, black),
    ],
  ),
  _Ray(
    const Offset(0.838, 0.29),
    const Offset(0.638, 0.5425),
    const Offset(0.612, 0.594),
    const Offset(0.205, 0.875),
    const [
      (-0.387, black),
      (-0.25, C(0xff0a0a3c)),
      (-0.13, C(0xff121660)),
      (-0.056, C(0xff2832b1)),
      (-0.027, C(0xff4758ec)),
      (-0.0115, C(0xff6686fd)),
      (0.002, C(0xffb8c9fe)),
      (0.0232, C(0xfffbf5fd)),
      (0.041, C(0xfff4bee8)),
      (0.055, C(0xffb281e2)),
      (0.072, C(0xff4847cc)),
      (0.11, C(0xff1b1f73)),
      (0.18, C(0xff090a2f)),
      (0.56, black),
    ],
  ),
  _Ray(
    const Offset(0.85, 0.36),
    const Offset(0.68, 0.5785),
    const Offset(0.645, 0.623),
    const Offset(0.2, 0.92),
    const [
      (-0.412, black),
      (-0.27, C(0xff0b0b3a)),
      (-0.13, C(0xff090b39)),
      (-0.052, C(0xff191d6e)),
      (-0.02, C(0xff4047d6)),
      (-0.0075, C(0xff6b85fd)),
      (0.0005, C(0xffb4cbfc)),
      (0.0105, C(0xfff0effd)),
      (0.031, C(0xffefd3f6)),
      (0.055, C(0xff9e8ef3)),
      (0.075, C(0xff525ae5)),
      (0.118, C(0xff212994)),
      (0.2, C(0xff0c1143)),
      (0.64, black),
    ],
  ),
  _Ray(
    const Offset(0.9042, 0.36),
    const Offset(0.73, 0.6095),
    const Offset(0.73, 0.6095),
    const Offset(0.2167, 1.0533),
    const [
      (-0.422, black),
      (-0.3, C(0xff0b0c3c)),
      (-0.18, C(0xff04051b)),
      (-0.05, C(0xff0d0d38)),
      (-0.02, C(0xff2a30a6)),
      (-0.0065, C(0xff5a82fc)),
      (-0.001, C(0xff96c1fc)),
      (0.003, C(0xffdde9fc)),
      (0.035, C(0xffe5deff)),
      (0.062, C(0xffb7b3fe)),
      (0.095, C(0xff5e73f9)),
      (0.15, C(0xff2a3fc3)),
      (0.265, C(0xff14196b)),
      (0.65, black),
    ],
  ),
  _Ray(
    const Offset(0.9516, 0.36),
    const Offset(0.785, 0.638),
    const Offset(0.785, 0.638),
    const Offset(0.3381, 1.0913),
    const [
      (-0.442, black),
      (-0.32, C(0xff0c0e3e)),
      (-0.1685, C(0xff03020e)),
      (-0.05, C(0xff080825)),
      (-0.019, C(0xff242b94)),
      (-0.006, C(0xff547af8)),
      (0, C(0xffa1c5fa)),
      (0.003, C(0xffd5e4fd)),
      (0.045, C(0xffdbdaff)),
      (0.073, C(0xffbdccfe)),
      (0.112, C(0xff5894ff)),
      (0.17, C(0xff395dfa)),
      (0.285, C(0xff2622a6)),
      (0.55, C(0xff080530)),
    ],
  ),
  _Ray(
    const Offset(1, 0.36),
    const Offset(0.85, 0.6757),
    const Offset(0.85, 0.6757),
    const Offset(0.565, 1.1),
    const [
      (-0.472, black),
      (-0.345, C(0xff0a0f44)),
      (-0.178, C(0xff000003)),
      (-0.05, C(0xff080824)),
      (-0.0195, C(0xff242d92)),
      (-0.006, C(0xff5276f2)),
      (0, C(0xff9cbffc)),
      (0.005, C(0xffd4e0ff)),
      (0.04, C(0xffc6bfff)),
      (0.066, C(0xffafb5ff)),
      (0.105, C(0xff5295ff)),
      (0.17, C(0xff3a64ff)),
      (0.27, C(0xff332fda)),
      (0.43, C(0xff161a80)),
    ],
  ),
  _Ray(
    const Offset(1.0399, 0.36),
    const Offset(0.917, 0.7175),
    const Offset(0.917, 0.7175),
    const Offset(0.8252, 1.1),
    const [
      (-0.522, black),
      (-0.38, C(0xff090e3a)),
      (-0.19, C(0xff000002)),
      (-0.054, C(0xff070822)),
      (-0.0195, C(0xff232c93)),
      (-0.0075, C(0xff405adf)),
      (0.0015, C(0xff73a0fc)),
      (0.009, C(0xffa3beff)),
      (0.03, C(0xff91a9ff)),
      (0.05, C(0xff6691fe)),
      (0.075, C(0xff4574fa)),
      (0.14, C(0xff3243e0)),
      (0.215, C(0xff2f29b4)),
      (0.36, C(0xff1c1c8c)),
    ],
  ),
  _Ray(
    const Offset(1.085, 0.36),
    const Offset(1.004, 0.7828),
    const Offset(1.004, 0.7828),
    const Offset(1.004, 1.1),
    const [
      (-0.562, black),
      (-0.44, C(0xff0a1044)),
      (-0.2, C(0xff000001)),
      (-0.07, C(0xff080826)),
      (-0.0225, C(0xff293cbb)),
      (-0.012, C(0xff375ce9)),
      (-0.003, C(0xff3e75fb)),
      (0.005, C(0xff3d7cff)),
      (0.02, C(0xff3875fe)),
      (0.036, C(0xff3268fc)),
      (0.062, C(0xff2d52ea)),
      (0.1, C(0xff2935bb)),
      (0.15, C(0xff252190)),
      (0.345, C(0xff17135f)),
    ],
  ),
];

/// The color of every vertex, row by row.
final List<Color> _colors = [
  for (var row = 0; row < _rays.first.stops.length; row++)
    for (final ray in _rays) ray.stops[row].$2,
];

/// The way a row runs through its point on ray [col], per unit of x.
Offset _slope(List<List<Offset>> rays, int col, int row) {
  Offset step(int c) =>
      (rays[c + 1][row] - rays[c][row]) /
      (_rays[c + 1].crest.dx - _rays[c].crest.dx);

  if (col == 0) return step(0);
  if (col == rays.length - 1) return step(col - 1);
  final x = _rays[col].crest.dx;
  final a = x - _rays[col - 1].crest.dx;
  final b = _rays[col + 1].crest.dx - x;
  return (step(col - 1) * b + step(col) * a) / (a + b);
}

/// Slides [p], a point of the ray that crosses the edge of the planet at
/// [crest], along that edge, by [shift] at the crossing.
///
/// A slide to the left takes the left side and the light below the crossing
/// with it, ray by ray, and stretches the end of the edge on the right; a
/// slide to the right takes the right side with it and stretches the left.
/// The edge itself keeps its curve.
Offset _slide(Offset p, double crest, double shift) {
  final double part;
  if (shift < 0) {
    final t = math.max<double>(0, (crest - 0.6) / 0.404);
    part = 1 - t * t * t * t;
  } else {
    part = smooth(p.dx / 0.6);
  }
  final x = p.dx + shift * part;
  final edge = _limbTop + _curvature * p.dx * p.dx;
  final drop = _curvature * (x * x - p.dx * p.dx);
  final low = ((p.dy - edge) / (_floor - edge)).clamp(0.0, 1.0);
  return Offset(x, p.dy + drop * (1 - low));
}

/// How far the light goes for a pointer [away] from the crossing: with the
/// pointer at first, then less and less, the sooner the smaller [ease].
double _follow(double away, double ease) => away / (1 + away.abs() / ease);

/// The light, the edge of the planet, the dark on both sides of it and the
/// faint navy that runs from the light to the right side. The black background
/// fills what the mesh leaves open.
///
/// Rows are smooth curves through the rays, columns are straight from row to
/// row.
OMeshRect _light(double shift, _Glow glow) {
  const d = 0.001;
  final width = _rays.length;
  final height = _rays.first.stops.length;
  final still = [for (final ray in _rays) ray.place(glow)];
  final moved = [
    for (var col = 0; col < width; col++)
      [for (final p in still[col]) _slide(p, _rays[col].crest.dx, shift)],
  ];

  OVertex vertex(int col, int row) {
    final p = moved[col][row];
    final x = _rays[col].crest.dx;
    final next = still[col][row] + _slope(still, col, row) * d;
    final along = (_slide(next, x + d, shift) - p) / d;

    OVertex aside(int c) {
      final h = c < 0 || c == width ? 0.0 : (_rays[c].crest.dx - x) / 3;
      return OVertex(p.dx + along.dx * h, p.dy + along.dy * h);
    }

    OVertex? toward(int r) {
      if (r < 0 || r == height) return null;
      final step = (moved[col][r] - p) / 3;
      return OVertex(p.dx + step.dx, p.dy + step.dy);
    }

    return BezierOVertex(
      p.dx,
      p.dy,
      north: toward(row - 1),
      east: aside(col + 1),
      south: toward(row + 1),
      west: aside(col - 1),
    );
  }

  return OMeshRect(
    width: width,
    height: height,
    backgroundColor: black,
    smoothColors: false,
    colorSpace: OMeshColorSpace.linear,
    vertices: [
      for (var row = 0; row < height; row++)
        for (var col = 0; col < width; col++) vertex(col, row),
    ],
    colors: _colors,
  );
}

final GalleryEntry sunupEntry = interactive(
  'Sunup',
  "One mesh squeezed through a crossing on the planet's edge; the pointer "
      'draws the crossing along the edge and opens or tightens the light.',
  (p, k) {
    final away = (p ?? _crossing) - _crossing;
    final shift = _follow(away.dx, 1.3);
    return _light(
      shift,
      _Glow(
        reach: math.exp(-0.75 * _follow(away.dy, 0.75)),
        waist: lerpD(1.32, 0.68, k[0]),
        air: lerpD(0.6, 1.4, k[1]),
        swell: math.max(0, -1.5 * shift),
      ),
    );
  },
  knobs: const [Knob('Pinch', 0.5), Knob('Air', 0.5)],
  duration: const Duration(milliseconds: 1000),
  curve: Curves.easeOutQuart,
  tessellation: 8,
  aspect: _aspect,
);

/// The grain every mesh of the example is drawn with.
const sunupGrain = OMeshGrain(
  amount: 0.012,
  scatter: 0,
  shadows: 0.5,
  midtones: 0.9,
  highlights: 0.3,
);
