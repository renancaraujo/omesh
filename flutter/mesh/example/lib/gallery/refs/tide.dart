import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;

// The dark behind the band: at the top and bottom edges, and in the middle.
const _deep = C(0xff010626);
const _night = C(0xff03114a);

// The light of a pool, from its outer halo inwards; the disc at its heart is
// white laid thinly over the glow.
const _royal = C(0xff0b46d2);
const _sea = C(0xff26d4ff);

// The pools, in order around a loop wider than the picture. For each: where
// it starts along the loop, in picture widths; its radius, as a fraction of
// the picture's width; how hot its disc burns; which side of the wave it
// rides (-1 above, 1 below); and how far ahead of and behind its place it
// surges, and how fast.
const List<
    ({
      double at,
      double heat,
      double r,
      double rate,
      double side,
      double surge
    })> _pools = [
  (at: 0.28, r: 0.14, heat: 0.9, side: -1.0, surge: 0.12, rate: 0.11),
  (at: 0.67, r: 0.19, heat: 0.95, side: 1.0, surge: -0.14, rate: 0.083),
  (at: 1.05, r: 0.21, heat: 1.0, side: -1.0, surge: 0.1, rate: 0.097),
  (at: 1.49, r: 0.17, heat: 0.9, side: 1.0, surge: 0.15, rate: 0.071),
  (at: 1.76, r: 0.24, heat: 1.0, side: -1.0, surge: -0.13, rate: 0.089),
  (at: 2.15, r: 0.15, heat: 0.95, side: 1.0, surge: 0.14, rate: 0.104),
  (at: 2.52, r: 0.12, heat: 0.85, side: -1.0, surge: -0.11, rate: 0.077),
  (at: 2.88, r: 0.2, heat: 1.0, side: 1.0, surge: 0.12, rate: 0.093),
];
const _span = 3.0;
const _from = -1.0;
const _pace = 0.05;

/// Where a pool is at one moment, how big and how hot, and how far it has
/// faded in from the wrap of the loop.
typedef _Spot = ({Offset c, double r, double heat, double on});

/// A pool of light centred on [c], round on screen. Each stop is a ring: its
/// radius, in multiples of [r] (a fraction of the picture's width), and its
/// colour.
OMeshRect _pool(
  Offset c,
  double r,
  List<(double, Color)> stops,
  int segments,
) =>
    polar(
      segments: segments,
      rings: stops.length,
      squash: _aspect,
      space: OMeshColorSpace.linear,
      center: (_) => c,
      radius: (ring, _) => stops[ring].$1 * r,
      color: (ring, _, __) => stops[ring].$2,
    );

final GalleryEntry tideEntry = animatedLayers(
  'Shallows',
  'Pools of light drift along a slow wave. Each pool is three round meshes, '
      'a royal halo, a cyan glow and a pale disc; every halo is drawn before '
      'every glow and every glow before every disc, so where pools overlap '
      'the light only grows whiter.',
  (t, k) {
    final swell = k[0];
    final bloom = lerpD(0.8, 1.2, k[1]);

    // The wave the pools ride: a long swell and a shorter ripple.
    final amp = 0.012 + 0.03 * swell;
    double mid(double x) =>
        0.5 +
        amp * math.sin(tau * x / 1.6 - t * 0.05) +
        0.01 * math.sin(tau * x / 0.9 + t * 0.07 + 1);

    // Where pool [i] is now. It keeps its place in the line, but surges,
    // bobs, swells and flickers on its own clock, so neighbours merge and
    // part again.
    _Spot place(int i) {
      final p = _pools[i];
      final x =
          (p.at + _pace * t + p.surge * math.sin(p.rate * t)) % _span + _from;
      // Fades in and out only beyond x = -0.8 and x = 1.8, where even the
      // widest halo is wholly outside the picture, so the wrap is unseen.
      final on = smooth((x - _from) / 0.2) * smooth((_from + _span - x) / 0.2);
      // Above or below the wave, in picture heights.
      final lift =
          p.side * (0.03 + 0.05 * swell) + 0.015 * math.sin(t * 0.43 + i * 1.9);
      return (
        c: Offset(x, mid(x) + lift),
        r: p.r * bloom * (1 + 0.1 * math.sin(t * 0.37 + i * 2.4)),
        heat: p.heat * (0.8 + 0.2 * math.sin(t * 0.5 + i * 2.0)) * on,
        on: on,
      );
    }

    final spots = [for (var i = 0; i < _pools.length; i++) place(i)];

    final layers = [
      // Linear blends, so the dark does not pause at each row.
      bands(
        [
          Edge.flat(-0.05, _deep),
          Edge.flat(0.25, mix(_deep, _night, 0.4)),
          Edge.flat(0.5, _night),
          Edge.flat(0.75, mix(_deep, _night, 0.4)),
          Edge.flat(1.05, _deep),
        ],
        cols: 2,
        smoothColors: false,
        space: OMeshColorSpace.linear,
        bg: _deep,
      ),
    ];

    // One light of every pool. Layers of a single colour stack in any order,
    // so overlapping halos stay royal, glows stay cyan and discs add up to
    // white. A pool is left out once its last ring, where the light is gone,
    // is past the edge.
    void light(int segments, List<(double, Color)> Function(_Spot) stops) {
      for (final s in spots) {
        final rings = stops(s);
        final reach = s.r * rings.last.$1;
        if (s.c.dx + reach > -0.02 && s.c.dx - reach < 1.02) {
          layers.add(_pool(s.c, s.r, rings, segments));
        }
      }
    }

    light(4, (s) {
      final halo = fade(_royal, s.on);
      return [(0, halo), (1.2, fade(halo, 0.85)), (2.4, fade(halo, 0))];
    });
    light(5, (s) {
      final glow = fade(_sea, s.on);
      return [(0, glow), (0.85, glow), (1.8, fade(glow, 0))];
    });
    // A flat plateau with a soft rim; where two overlap they burn white.
    light(6, (s) {
      final disc = fade(white, 0.72 * s.heat);
      return [(0, disc), (0.6, disc), (1.08, fade(disc, 0))];
    });
    return layers;
  },
  knobs: const [Knob('Swell', 0.7, min: 0.35), Knob('Bloom', 0.5)],
  aspect: _aspect,
  // The pools are soft, so coarse patches look the same and cost less.
  tessellation: 4,
);
