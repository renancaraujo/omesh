import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';

const double _aspect = 9 / 16;

/// Like [ramp], but bends through the stops instead of turning a corner at
/// each one, which would show as a faint line in a soft glow.
Color _glide(List<Color> stops, double t) {
  final n = stops.length - 1;
  final s = t.clamp(0.0, 1.0) * n;
  final i = math.min(s.floor(), n - 1);
  final f = s - i;
  Color at(int j) => stops[j.clamp(0, n)];
  double spline(double a, double b, double c, double d) => (0.5 *
          (2 * b +
              (c - a) * f +
              (2 * a - 5 * b + 4 * c - d) * f * f +
              (3 * b - a - 3 * c + d) * f * f * f))
      .clamp(0.0, 1.0);
  final (p, q, r, s2) = (at(i - 1), at(i), at(i + 1), at(i + 2));
  return Color.from(
    alpha: 1,
    red: spline(p.r, q.r, r.r, s2.r),
    green: spline(p.g, q.g, r.g, s2.g),
    blue: spline(p.b, q.b, r.b, s2.b),
  );
}

final GalleryEntry smolderEntry = still(
  'Smolder',
  'Every row bends with one wave, squeezed tighter as it nears it. The wave '
      'is three rows a hair apart, brightest in the middle; above it the smoke '
      'burns through orange and red to black, and a flare at its left end '
      'spills light above and below.',
  (k) {
    const top = -0.05;
    const bottom = 1.1;
    final depth = 0.08 + k[0] * 0.12;
    // Longer and straighter on the way down, steeper on the way back up.
    double wave(double x) {
      final length = lerpD(1.45, 1.05, smooth((x - 0.53) / 0.5 + 0.5));
      return 0.715 - depth + depth * math.cos(tau * (x - 0.53) / length);
    }

    double slope(double x) => (wave(x + 0.001) - wave(x - 0.001)) / 0.002;
    // How much taller than 1 a band must be to keep its thickness measured
    // square to the line.
    double tilt(double x) => math.sqrt(1 + math.pow(slope(x) / _aspect, 2));
    // Half the thickness of the line: wide at the flare, a hairline after.
    double half(double x) => lerpD(0.02, 0.0035, smooth(x / 0.55));
    double lineTop(double x) => wave(x) - half(x) * tilt(x);
    double lineBottom(double x) => wave(x) + half(x) * tilt(x);
    // The glow on either side of the line thins out as it climbs away.
    double glow(double x) => lerpD(0.04, 0.009, smooth((x - 0.05) / 0.75));
    double up(double x, double t) => lineTop(x) - t * glow(x) * tilt(x);
    double down(double x, double t) => lineBottom(x) + t * glow(x) * tilt(x);

    // The line is near white where it leaves the flare and deep red where
    // it climbs into the dark; its glow fades with the distance from it.
    Color core(double x) => _glide(
          const [
            C(0xffffd0a0),
            C(0xffff8a3a),
            C(0xfff2521e),
            C(0xffd8300e),
            C(0xffb41608),
          ],
          (x + 0.05) / 1.1,
        );
    double edgeGlow(double x) => lerpD(0.55, 0.32, smooth(x));
    Color lit(Color base, double x, double y) {
      final d = (y - wave(x)).abs() / tilt(x) - half(x);
      return mix(
        base,
        core(x),
        edgeGlow(x) * math.exp(-math.max(0, d) / glow(x)),
      );
    }

    // The flare: a bloom centred just off the left edge, so only its
    // overexposed rim shows, inside a wider halo with a long dim tail, and
    // a streak running down the line.
    final hot = 0.04 + k[1] * 0.03;
    final halo = 0.05 + k[1] * 0.09;
    final fx = -hot / _aspect;
    final fy = wave(0);
    final run = 0.12 + k[1] * 0.28;
    double heat(double x, double y) {
      final dx = (x - fx) * _aspect;
      final dy = y - fy;
      // Taller than wide, the core most of all.
      double near(double r, double tall) =>
          math.exp(-(dx * dx + dy * dy / (tall * tall)) / (2 * r * r));
      final bloom = 1.7 * near(hot, 1.6) +
          0.5 * near(0.75 * halo, 1.5) +
          0.12 * near(1.6 * halo, 1.3);
      final d = (y - wave(x)) / tilt(x);
      final streak = (0.5 + 0.4 * k[1]) *
          bell(x - fx, run) *
          bell(d, 0.012 + 0.04 * bell(x, run));
      return bloom + streak;
    }

    Color flare(Color base, double x, double y) {
      final g = heat(x, y);
      return mix(
        base,
        _glide(
          const [
            C(0xffc8401a),
            C(0xffee6a2a),
            C(0xffff9a4a),
            C(0xffffc078),
            C(0xffffe2b0),
          ],
          1 - math.exp(-0.9 * g),
        ),
        1 - math.exp(-1.8 * math.pow(g, 0.85)),
      );
    }

    // How far above the line the smoke burns: a thin trough on the left,
    // high up the right side.
    double reach(double x) => 0.17 + 0.23 * smooth((x - 0.35) / 0.7);

    // Above the line.
    Color field(double x, double y) {
      final u = ((x + 0.05) / 1.1).clamp(0.0, 1.0);
      final d = lineTop(x) - y;
      final f = ((y - top) / (lineTop(x) - top)).clamp(0.0, 1.0);
      // Smoke: grey at the top, warming to tan and salmon lower down.
      final high = mix(
        const C(0xff1c1c1c),
        const C(0xff6e5a4a),
        math.pow(u, 0.8).toDouble(),
      );
      final fall = 0.5 * (y - top) / 0.8 + 0.5 * f;
      var c = _glide(
        [
          high,
          const C(0xff716859),
          const C(0xff968064),
          const C(0xffb08462),
          const C(0xffbe7c5a),
          const C(0xffc46e4a),
          const C(0xffc25e3a),
        ],
        math.pow(fall.clamp(0.0, 1.0), 1.3).toDouble(),
      );
      // The left side is in shade, deepest at the top.
      final shade = (1 - smooth((x + 0.05) / 0.6)) * (0.95 - 0.5 * f);
      c = mix(c, mix(const C(0xff1e1e1e), const C(0xff463430), f), shade);
      // Towards the line the smoke burns through orange and red to black.
      final most = 0.72 + 0.28 * smooth((x - 0.1) / 0.75);
      final burn = (1 - d / reach(x)).clamp(0.0, 1.0);
      return _glide(
        [
          c,
          mix(c, const C(0xffc4502a), 0.5),
          const C(0xffc4502a),
          const C(0xff9a1e0c),
          const C(0xff3c0505),
          const C(0xff0a0203),
        ],
        math.pow(burn, 1.3) * most,
      );
    }

    // Below the line: red that falls off with the distance from it, far
    // under the flare, less under the trough, a hair on the right.
    Color under(double x, double y) {
      final d = math.max(0, y - wave(x));
      final reach = 0.025 + 0.27 * (1 - smooth(x + 0.1));
      return _glide(
        const [
          C(0xff050202),
          C(0xff2a0404),
          C(0xff5a0806),
          C(0xff961408),
          C(0xffc4240c),
          C(0xffdc3812),
        ],
        math.exp(-d / reach) * lerpD(1, 0.6, smooth(x / 0.8)),
      );
    }

    // Rows bunch where the colour turns fastest: evenly through the burn,
    // loosely in the smoke above it, and close under the line.
    double burnTop(double x) {
      final room = 0.8 * (up(x, 2.5) - top);
      return up(x, 2.5) -
          math.pow(math.pow(reach(x), -4) + math.pow(room, -4), -0.25);
    }

    double smoke(double f, double x) => lerpD(top, burnTop(x), f);
    double burning(double f, double x) => lerpD(burnTop(x), up(x, 2.5), f);
    double fading(double f, double x) => lerpD(down(x, 2.5), bottom, f);

    Edge above(double Function(double x) y) =>
        Edge(y, (x) => flare(lit(field(x, y(x)), x, y(x)), x, y(x)));
    Edge below(double Function(double x) y) =>
        Edge(y, (x) => flare(lit(under(x, y(x)), x, y(x)), x, y(x)));

    return bands(
      [
        for (final f in const [0.0, 0.3, 0.55, 0.75, 0.9])
          above((x) => smoke(f, x)),
        for (final f in const [0.0, 0.2, 0.38, 0.54, 0.68, 0.8, 0.9])
          above((x) => burning(f, x)),
        above((x) => up(x, 2.5)),
        above((x) => up(x, 1)),
        above(lineTop),
        Edge(wave, (x) => flare(core(x), x, wave(x))),
        below(lineBottom),
        below((x) => down(x, 1)),
        below((x) => down(x, 2.5)),
        for (final f in const [0.05, 0.12, 0.22, 0.36, 0.55, 0.77, 1.0])
          below((x) => fading(f, x)),
      ],
      // Columns closer together on the left, where the flare is.
      xs: [
        for (var i = 0; i < 22; i++)
          -0.05 + 1.1 * (0.7 * i / 21 + 0.3 * math.pow(i / 21, 2)),
      ],
      // A linear blend: with smooth colours every vertex leaves a blotch.
      smoothColors: false,
    );
  },
  knobs: const [Knob('Swell', 0.5), Knob('Flare', 0.5)],
  aspect: _aspect,
);
