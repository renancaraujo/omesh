import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';

const double _aspect = 9 / 16;

// How bright light is, from none to blown out, as a colour: navy through
// blue to a white that has lost its colour.
const _tones = [
  C(0xff020716),
  C(0xff031c48),
  C(0xff023e92),
  C(0xff0064c4),
  C(0xff0882de),
  C(0xff3ca0eb),
  C(0xff82c6f7),
  C(0xffc4e6fd),
  C(0xfff0faff),
];

// Light past three quarters of the way to white rolls off into it instead
// of clipping, so the blown-out core has no edge.
Color _tone(double v) {
  final t = v / 1.2;
  return ramp(
    _tones,
    t < 0.75 ? t : 0.75 + 0.25 * (1 - math.exp((0.75 - t) / 0.25)),
  );
}

// Where the rings sit inside and outside the rim, from it inwards and from
// it outwards. They bunch at the rim, where the light changes fastest.
const _inside = [0.012, 0.035, 0.075, 0.13, 0.21, 0.32, 0.47];
const _outside = [0.008, 0.02, 0.04, 0.07, 0.12, 0.2, 0.32, 0.5, 0.8];

// The spokes, around the visible part of the sphere.
const _columns = 30;

// Half the width of the rim where it is sharp.
const _hair = 0.0015;

// How far up the rim, from the light, it takes to melt away, in radians.
const _span = 0.45;

final GalleryEntry rimSphereEntry = still(
  'Crescent',
  'Rings around a centre off the left edge, coloured from one field of '
      'light. Two sit a hair apart along the lit rim and drift apart above '
      'the light, so it cuts sharp below the light and melts into the haze '
      'above it.',
  (k) {
    const radius = 0.87;
    final from = -0.5 + 0.5 * k[0];
    final mist = k[1];

    // Angles grow downwards. A bump around [at] that falls off over [below]
    // further down the rim and over [above] further up.
    double around(double a, double at, double below, double above) =>
        bell(a - at, a > at ? below : above);

    // How far the rim has melted: none from the light down, all of it by
    // the top of the sphere.
    double melt(double a) => smooth((from + 0.05 - a) / _span);

    // How far the light of the rim is smeared, inwards and outwards: not at
    // all below the light, opening up as the rim melts, and more and more
    // inwards, so the light backs away from the rim instead of spilling out
    // past the circle. The two rim rings sit there, and the patch between
    // them draws the smear.
    double inner(double a) {
      final m = melt(a);
      return _hair + 0.14 * m * (0.5 + 0.3 * m);
    }

    double outer(double a) {
      final m = melt(a);
      return _hair + 0.14 * m * (0.5 - 0.3 * m);
    }

    // The haze outside the sphere, at distance [x] beyond the rim: the same
    // falloff all the way round, so its edge follows the rim. It thins out
    // below the light and is gone along the lower rim.
    double haze(double x, double a) {
      final up = smooth((from + 0.4 - a) / 0.9);
      final soft = math.sqrt(x * x + 0.0064) - 0.08;
      return 0.32 * up * math.exp(-soft / 0.3) * (0.5 + mist);
    }

    // The light inside the sphere, at depth [x] (negative) below the rim.
    double inside(double x, double a) {
      final b = inner(a) - _hair;
      // Depth below where the light inside the rim starts.
      final r = math.min(x + b, 0);
      // The body is an even blue, a little brighter towards the top.
      final body = 0.25 + 0.16 * mist - 0.1 * smooth((a + 0.9) / 2);

      // The bloom: a broad swell inside the rim that falls off slowly into
      // the body. Where the rim blurs its crest moves inwards with it.
      // Deeper in, the light has spread along the rim as well, and drifted
      // up towards where it comes from.
      final fall = (0.08 + 0.2 * bell(a - from, 0.6)) * (0.6 + 0.8 * mist);
      final depth = -r;
      final spread = 0.5 * depth;
      // A rounded crest: a sharp one inside the body would draw a line.
      final round = 0.6 * b;
      final d = depth * depth / math.sqrt(depth * depth + round * round + 1e-9);
      final bloom = 0.7 *
          around(a, from - spread, 0.42 + spread, 0.34 + spread) *
          math.exp(-d / fall - d * d / 0.16);

      // Right at the rim, a blown-out core where the light is behind it and
      // a thin bright lining along the rest. Blurring spreads each over a
      // wider band, and dims it to match.
      final core = 0.35 *
          around(a, from + 0.03, 0.22, 0.3) *
          0.08 /
          (0.08 + b) *
          math.exp(r / (0.08 + b));
      final line = 0.22 *
          (1 - 0.5 * smooth((a - 0.4) / 0.8)) *
          0.012 /
          (0.012 + b) *
          math.exp(r / (0.012 + b));
      return body + bloom + core + line;
    }

    // How bright the scene is at signed distance [x] from the rim (negative
    // inside) at angle [a]. Where the rim has melted, some of the light just
    // inside it spills out over a short way: further the softer the rim.
    double light(double x, double a) {
      if (x < 0) return inside(x, a);
      final out = outer(a);
      final crest = inside(-inner(a), a);
      final spill = 0.25 * melt(a) * math.max(crest - haze(out, a), 0);
      return haze(x, a) + spill * math.exp((out - x) / (0.01 + out));
    }

    // Every ring, from the centre out, as its signed distance from the rim.
    final rings = <double Function(double a)>[
      (_) => -radius,
      for (final d in _inside.reversed) (a) => -inner(a) - d,
      (a) => -inner(a),
      outer,
      for (final d in _outside) (a) => outer(a) + d,
    ];

    // The spokes bunch up where the light is, which changes fastest along
    // the rim, and spread out where nothing happens.
    const start = -1.5;
    const sweep = 2.95;
    final busy = (from - 0.2 - start) / sweep;
    double spoke(double t) =>
        t - 0.6 * (math.sin(tau * (t - busy)) + math.sin(tau * busy)) / tau;

    // Squashing by the aspect keeps the rim a true circle on screen; linear
    // blends keep the long falloffs from stepping into rings.
    return polar(
      segments: _columns,
      rings: rings.length,
      start: start,
      sweep: sweep,
      us: [for (var i = 0; i <= _columns; i++) spoke(i / _columns)],
      squash: _aspect,
      bg: _tones.first,
      smoothColors: false,
      center: (_) => const Offset(-0.25, 0.56),
      radius: (ring, a) => radius + rings[ring](a),
      color: (ring, _, a) => _tone(light(rings[ring](a), a)),
    );
  },
  knobs: const [Knob('Light from', 0.5), Knob('Haze', 0.5, max: 0.67)],
  aspect: _aspect,
);
