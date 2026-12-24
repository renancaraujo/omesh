import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';

const double _aspect = 16 / 9;

/// Where the ember burns, as a fraction of the picture.
const _ember = Offset(0.175, 0.76);

/// Rings around the ember, in picture heights: close together near the core,
/// where the light changes fast. The last one reaches the farthest corner.
const _radii = [
  0.0,
  0.007,
  0.016,
  0.028,
  0.044,
  0.065,
  0.09,
  0.12,
  0.16,
  0.21,
  0.27,
  0.34,
  0.43,
  0.54,
  0.68,
  0.85,
  1.06,
  1.32,
  1.68,
];

/// Directions, as angles (radians) from the axis of the light, once round:
/// close together where the light is, loose in the dark behind the ember.
const _spokes = [
  -2.9,
  -2.3,
  -1.8,
  -1.4,
  -1.05,
  -0.78,
  -0.58,
  -0.43,
  -0.31,
  -0.22,
  -0.15,
  -0.09,
  -0.04,
  0.0,
  0.045,
  0.1,
  0.17,
  0.25,
  0.35,
  0.47,
  0.62,
  0.8,
  1.02,
  1.3,
  1.65,
  2.05,
  2.5,
];

/// Where the rows of the night and dusk layer sit.
const _dusk = [
  -0.05,
  0.04,
  0.12,
  0.2,
  0.28,
  0.36,
  0.44,
  0.52,
  0.76,
  0.795,
  0.83,
  0.865,
  0.9,
  0.935,
  0.97,
  1.05,
];

const _plum = C(0xff220018);

/// A [bell] that falls off over [up] below zero and [down] above.
double _uneven(double d, double up, double down) => bell(d, d < 0 ? up : down);

/// A bright point with soft shoulders and no rim, gone before it can grey
/// the dark around it.
double _glow(double r, double size) {
  final f = 1 / (1 + (r / size) * (r / size));
  return f * math.sqrt(f);
}

double _toSrgb(double c) => c <= 0.0031308
    ? c * 12.92
    : 1.055 * math.pow(c, 1 / 2.4).toDouble() - 0.055;

/// Film-like response: light piles up towards white instead of clipping.
Color _expose(double r, double g, double b) {
  double ch(double x) => _toSrgb(1 - math.exp(-x));
  return Color.from(alpha: 1, red: ch(r), green: ch(g), blue: ch(b));
}

final GalleryEntry emberDuskEntry = stillLayers(
  'Light Leak',
  'Rings around a hot point low on the left; each vertex takes the light '
      'found there, orange near the core and violet further out, leaning up '
      'to the right. Level rows laid over it sink the top to black and the '
      'bottom to plum.',
  (k) {
    final lean = 0.16 + k[0] * 0.2;
    final heat = k[1];
    final reach = k[2];
    final cosL = math.cos(lean);
    final sinL = math.sin(lean);
    const tilt = 0.16;
    final cosT = math.cos(tilt);
    final sinT = math.sin(tilt);

    /// The light at [dx], [dy] picture heights from the ember, [y] down the
    /// picture. Lights add up in linear RGB and are exposed once at the end.
    Color light(double dx, double dy, double y) {
      final r = math.sqrt(dx * dx + dy * dy);
      // How far along the beam, which leans up by [lean], and how far
      // below it.
      final along = dx * cosL - dy * sinL;
      final across = dx * sinL + dy * cosL;
      final ahead = math.max(along, 0);

      // Ember: white in the middle, then yellow, then orange, because blue
      // falls off first and red last.
      final emberR = 3.0 * _glow(r, 0.015);
      final emberG = 2.4 * _glow(r, 0.01);
      final emberB = 2.0 * _glow(r, 0.0065);

      // Warm light. Pool: stretched along the beam, longer ahead than
      // behind, tighter above than below. Beam: its upper edge is a short
      // gradient at the ember that blurs further out.
      final behind = math.max(-along, 0);
      final pool = 2.2 *
          bell(along, along > 0 ? 0.1 + 0.13 * heat : 0.08 + 0.2 * heat) *
          _uneven(
            across,
            0.03 + 0.01 * heat + 0.15 * behind,
            0.06 + 0.07 * heat + 0.3 * behind,
          );
      final beam = 1.3 *
          math.exp(-ahead / (0.22 + 0.2 * heat)) *
          _uneven(across, 0.018 + 0.05 * ahead, 0.1 + 0.45 * ahead) *
          smooth(along / 0.1 + 0.5);
      final warm = pool + beam;
      // Its hue, as green and blue for each part of red: orange near the
      // ember, hot pink further out, and plum where it is dim, so that
      // fading warm light never turns brown.
      final q = r / (0.06 + 0.24 * heat * heat);
      final green = 0.13 * math.exp(-q / 0.5) * smooth(warm / 1.2);
      final blue = 0.006 +
          0.1 * smooth((q - 0.7) / 1.0) +
          0.5 * smooth((q - 1.6) / 1.6) +
          0.9 * math.exp(-warm / 0.15);

      // Cool light, dimmer higher up. Swell: a broad violet dusk, nearly
      // level, as far out as Reach says. Shaft: the far part of the beam,
      // turning violet. Floor: a faint indigo around both.
      final level = dx * cosT - dy * sinT;
      final rise = dx * sinT + dy * cosT;
      final rv = 0.5 + 0.6 * reach;
      final swell = 1.1 *
          _uneven(level - rv, 0.2 + 0.2 * reach, 0.3 + 0.16 * reach) *
          _uneven(rise + 0.06, 0.13, 0.2);
      final shaft = 0.9 *
          _uneven(across, 0.04 + 0.08 * ahead, 0.15 + 0.3 * ahead) *
          bell(along - rv * 0.8, 0.3) *
          smooth((along - 0.2) / 0.4);
      final floor = 0.12 *
          smooth((level - 0.1) / 0.5) *
          bell(level - rv * 1.1, 0.8) *
          bell(rise, 0.45);
      final cool = smooth((y + 0.1) / 0.6) * (swell + shaft + floor);

      return _expose(
        warm + 0.12 * cool + emberR,
        warm * green + emberG,
        warm * blue + cool + emberB,
      );
    }

    final first = _spokes.first;
    return [
      polar(
        segments: _spokes.length,
        rings: _radii.length,
        center: (_) => _ember,
        // Rings are round in the picture, not in the unit square.
        radius: (ring, _) => _radii[ring] / _aspect,
        squash: _aspect,
        start: first - lean,
        us: [for (final s in _spokes) (s - first) / tau, 1],
        // The colours are sampled densely enough to be the gradient itself;
        // smoothstep blending would flatten every vertex into a spot.
        smoothColors: false,
        // Sampled through cos and sin, so the closing column, one full turn
        // on, gets exactly the colours of the first.
        color: (ring, _, angle) {
          final r = _radii[ring];
          final dy = r * math.sin(angle);
          return light(r * math.cos(angle), dy, _ember.dy + dy);
        },
      ),
      // Night over the top and a plum dusk along the bottom, laid over the
      // light in level rows, so the top stays black whatever the knobs do.
      bands(
        [
          for (final y in _dusk)
            Edge.flat(
              y,
              y < 0.6
                  ? fade(black, 1 - smooth((y - 0.04) / 0.46))
                  : fade(_plum, 0.8 * smooth((y - 0.76) / 0.3)),
            ),
        ],
        cols: 2,
        smoothColors: false,
      ),
    ];
  },
  knobs: const [
    Knob('Lean', 0.5),
    Knob('Heat', 0.6),
    Knob('Reach', 0.5),
  ],
  aspect: _aspect,
);
