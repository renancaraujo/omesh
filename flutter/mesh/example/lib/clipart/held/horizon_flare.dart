import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 4 / 5;

// The source: a point on the horizon, a little left of centre.
const _cx = 0.46;
const _cy = 0.6;

// A ray of light leaving the source. [deg] is its heading, from the horizon
// on the right (0) over the top to the horizon on the left (180); [sigma] is
// its softness in degrees; [reach] is how far out it keeps its light.
typedef _Ray = ({double deg, double gain, double sigma, double reach});

const _rays = <_Ray>[
  // The cool side leans right.
  (deg: 3, gain: 0.65, sigma: 2.5, reach: 0.5),
  (deg: 12, gain: 0.48, sigma: 6, reach: 0.6),
  (deg: 12, gain: 0.25, sigma: 1.2, reach: 0.14),
  (deg: 27, gain: 0.42, sigma: 10, reach: 0.55),
  (deg: 50, gain: 0.25, sigma: 15, reach: 0.7),
  // The warm side leans left.
  (deg: 176, gain: 0.65, sigma: 2.5, reach: 0.55),
  (deg: 164, gain: 0.5, sigma: 7, reach: 0.5),
  (deg: 146, gain: 0.32, sigma: 12, reach: 0.55),
  // A faint, very broad one between the two sides. It leans with the warm
  // side, which keeps it in the gap whichever way the fan opens.
  (deg: 100, gain: 0.16, sigma: 28, reach: 0.6),
];

// The fan opens wider on the side it leans to and flattens on the other.
List<_Ray> _leaned(double lean) {
  final cool = lerpD(0.7, 1.3, lean);
  final warm = lerpD(1.3, 0.7, lean);
  return [
    for (final ray in _rays)
      if (ray.deg < 90)
        (
          deg: ray.deg * cool,
          gain: ray.gain,
          sigma: ray.sigma * cool,
          reach: ray.reach,
        )
      else
        (
          deg: 180 - (180 - ray.deg) * warm,
          gain: ray.gain,
          sigma: ray.sigma * warm,
          reach: ray.reach,
        ),
  ];
}

double _u(double deg) => (deg / 180).clamp(0.0, 1.0);

// Columns sit where the light peaks or dips: on each ray and halfway to the
// next, plus one close to either end of the half ring to hold the light that
// skims the line. A patch blends with a smoothstep, flat at both columns, so
// a column halfway down a slope would leave a step there; between a peak and
// a dip the smoothstep is the slope. Fillers break up wide gaps so the sky
// there follows the light instead of one long blend.
List<double> _columns(List<_Ray> rays) {
  final centres = {for (final ray in rays) _u(ray.deg)}.toList()..sort();
  // The two ends and the ray centres first, so nothing added later can push
  // one out.
  final us = <double>{0, 1, ...centres}.toList();
  void add(double u) {
    if (us.every((kept) => (kept - u).abs() > 0.003)) us.add(u);
  }

  [0.012, 0.988].forEach(add);
  for (var i = 0; i < centres.length - 1; i++) {
    add((centres[i] + centres[i + 1]) / 2);
  }
  final kept = [...us]..sort();
  for (var i = 0; i < kept.length - 1; i++) {
    final gap = kept[i + 1] - kept[i];
    final n = (gap / 0.085).ceil();
    for (var j = 1; j < n; j++) {
      us.add(kept[i] + gap * j / n);
    }
  }
  assert(rays.every((ray) => us.contains(_u(ray.deg))), 'a ray lost');
  return us..sort();
}

// The reflection is blurred, so it gets by with fewer columns.
const _waterUs = [
  0.0,
  0.012,
  0.035,
  0.07,
  0.13,
  0.22,
  0.36,
  0.55,
  0.72,
  0.84,
  0.92,
  0.965,
  0.988,
  1.0,
];

// Rings around the source, closer together where the light changes fastest.
const _skyRadii = [
  0.0,
  0.012,
  0.035,
  0.07,
  0.12,
  0.19,
  0.28,
  0.4,
  0.56,
  0.8,
  2.4,
];
const _waterRadii = [0.0, 0.015, 0.045, 0.1, 0.19, 0.32, 0.5, 1.2];

const _sky = C(0xff02030b);
const List<Color> _cool = [
  _sky,
  C(0xff07154a),
  C(0xff1636a8),
  C(0xff3a78f0),
  C(0xffa8caff),
  white,
];
const List<Color> _warm = [
  _sky,
  C(0xff1a0c44),
  C(0xff5c2496),
  C(0xffc84a9c),
  C(0xffff8f8a),
  C(0xffffc690),
  C(0xfffff0e0),
];

final GalleryEntry horizonFlareEntry = stillLayers(
  'Sunbreak',
  'A half polar mesh around one point on a hard horizon, with a column on '
      'each ray and one halfway to the next. A flatter half below, dimming '
      'with depth, is the reflection; five level rows draw the hairline.',
  (k) {
    final rise = 0.45 + k[0] * 0.6;
    final rays = _leaned(k[1]);
    final mirror = k[2];

    // Near the source the rays widen until they melt into one blaze.
    double light(double u, double r, double blur) {
      final melt = 1 + 1.2 * math.exp(-r / 0.05);
      var sum = 0.0;
      for (final ray in rays) {
        final sigma = ray.sigma / 180 * melt + blur;
        sum +=
            ray.gain * bell(u - _u(ray.deg), sigma) * math.exp(-r / ray.reach);
      }
      return sum;
    }

    // Light that hugs the line on both sides of the source.
    double skin(double u, double r) =>
        (bell(u, 0.012) + bell(u - 1, 0.012)) * 0.45 * math.exp(-r / 0.25);

    // The glows are measured by height above the line (h) and distance along
    // it (x) rather than by distance from the source, so they hug the line
    // and never ball up round the core: a low mound at the source, a band of
    // light along the horizon, and a faint haze over everything.
    double glow(double x, double h, double r) {
      final mound = 0.3 * math.exp(-h / 0.035 - x.abs() / 0.14);
      final band = (0.22 * math.exp(-h / 0.1) + 0.12 * math.exp(-h / 0.45)) *
          bell(x, 0.6);
      final haze = 0.1 * math.exp(-r / 0.45);
      return mound + band + haze;
    }

    // The overexposed source: a hot point inside a blaze stretched along the
    // line, five times wider than tall.
    double core(double x, double h, double r) {
      final blaze = math.sqrt(math.pow(x / 0.07, 2) + math.pow(h / 0.014, 2));
      return 0.8 * math.exp(-r / 0.015) + 1.1 * math.exp(-blaze);
    }

    // Warm on the left, cool on the right.
    Color shade(double u, double l) =>
        mix(ramp(_cool, l), ramp(_warm, l), smooth((u - 0.38) / 0.4));

    OMeshRect half({
      required List<double> us,
      required List<double> radii,
      required double sweep,
      required double lift,
      required double dim,
      required double blur,
      double depth = double.infinity,
      Color? bg,
    }) =>
        polar(
          // [us] sets the columns; segments only counts them.
          segments: us.length - 1,
          rings: radii.length,
          us: us,
          sweep: sweep,
          squash: _aspect * lift,
          bg: bg,
          center: (_) => const Offset(_cx, _cy),
          radius: (ring, _) => radii[ring],
          color: (ring, col, _) {
            if (ring == radii.length - 1) return _sky;
            final r = radii[ring];
            final u = us[col];
            final x = r * math.cos(math.pi * u);
            final h = r * math.sin(math.pi * u) * lift;
            final l = light(u, r, blur) + skin(u, r) + glow(x, h, r);
            // Further from the line, less of the light comes back.
            return shade(u, l * dim * math.exp(-h / depth) + core(x, h, r));
          },
        );

    final sky = half(
      us: _columns(rays),
      radii: _skyRadii,
      sweep: -math.pi,
      lift: rise,
      dim: 1,
      blur: 0,
      bg: _sky,
    );
    final water = half(
      us: _waterUs,
      radii: _waterRadii,
      sweep: math.pi,
      lift: rise * (0.35 + 0.55 * mirror),
      dim: 0.45 + 0.35 * mirror,
      blur: 0.045,
      depth: 0.12 + 0.23 * mirror,
    );

    // The horizon: a hairline that burns brightest at the source and fades
    // towards both edges, over a soft smear of the same light.
    Color line(double x) {
      final d = x - _cx;
      final tint = d < 0
          ? mix(white, const C(0xffffb48a), smooth((-d - 0.08) / 0.25))
          : mix(white, const C(0xffb8d4ff), smooth((d - 0.12) / 0.3));
      return fade(tint, 0.22 + 0.78 * bell(d, 0.24));
    }

    Color smear(double x) => fade(line(x), 0.3 * bell(x - _cx, 0.15));
    Color clear(double x) => fade(line(x), 0);

    const xs = [
      -0.05,
      0.08,
      0.2,
      0.3,
      0.37,
      0.42,
      0.46,
      0.5,
      0.56,
      0.64,
      0.75,
      0.9,
      1.05,
    ];
    // Transparent layers blend in linear space: in lab, a colour fading to
    // nothing dips through grey on the way.
    final horizon = bands(
      [
        Edge((_) => _cy - 0.015, clear),
        Edge((_) => _cy - 0.0018, smear),
        Edge((_) => _cy, line),
        Edge((_) => _cy + 0.0015, smear),
        Edge((_) => _cy + 0.008, clear),
      ],
      xs: xs,
      space: OMeshColorSpace.linear,
    );

    // The blaze spills over the line as a streak, far wider than tall.
    const bloomR = [0.0, 0.02, 0.06, 0.14, 0.3];
    const bloomA = [0.9, 0.55, 0.2, 0.06, 0.0];
    final bloom = polar(
      segments: 8,
      rings: bloomR.length,
      squash: _aspect * 0.18,
      space: OMeshColorSpace.linear,
      center: (_) => const Offset(_cx, _cy),
      radius: (ring, _) => bloomR[ring],
      color: (ring, _, __) => fade(
        mix(white, const C(0xffcfe0ff), ring / 4),
        bloomA[ring],
      ),
    );

    return [sky, water, horizon, bloom];
  },
  knobs: const [
    Knob('Spread', 0.5),
    Knob('Lean', 0.7),
    Knob('Reflection', 0.6),
  ],
  aspect: _aspect,
);
