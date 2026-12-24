// Examples taken out of the gallery: scenes and things in the sky.

import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

final clipartScenes = <GalleryEntry>[
  _skyline,
  _shoreline,
  _nightTide,
  _moon,
  _saturn,
  _iridescentRing,
  _tunnel,
  _northStar,
];

final GalleryEntry _skyline = still(
  'Skyline',
  'Every building is two columns a hair from its neighbors, so the walls '
      'come out vertical.',
  tessellation: 2,
  (k) {
    const bounds = [0.0, 0.1, 0.21, 0.3, 0.44, 0.55, 0.63, 0.78, 0.9, 1.0];
    const far = [0.5, 0.38, 0.46, 0.33, 0.52, 0.41, 0.36, 0.48, 0.55];
    const near = [0.74, 0.62, 0.8, 0.66, 0.58, 0.77, 0.69, 0.6, 0.72];
    final xs = <double>[];
    final building = <int>[];
    for (var b = 0; b < far.length; b++) {
      xs
        ..add(b == 0 ? -0.05 : bounds[b] + 0.002)
        ..add(b == far.length - 1 ? 1.05 : bounds[b + 1] - 0.002);
      building
        ..add(b)
        ..add(b);
    }

    Color sky(double y) => ramp(
          const [C(0xff160f3a), C(0xff5a2a6e), C(0xffe0626a), C(0xffffb46a)],
          y / 0.6,
        );
    final lift = (k[0] - 0.5) * 0.24;
    final farColor = mix(const C(0xff2a1a44), sky(0.5), k[1] * 0.5);
    const nearColor = C(0xff0d0716);

    return grid(
      xs.length,
      7,
      bg: nearColor,
      straight: true,
      at: (c, r) {
        final f = far[building[c]] - lift;
        final n = near[building[c]] - lift * 0.5;
        return (
          xs[c],
          switch (r) {
            0 => -0.05,
            1 => 0.2,
            2 => f - 0.004,
            3 => f,
            4 => n - 0.004,
            5 => n,
            _ => 1.05,
          },
        );
      },
      color: (c, r) => switch (r) {
        0 => sky(0),
        1 => sky(0.2),
        2 => sky(far[building[c]] - lift),
        3 || 4 => farColor,
        _ => nearColor,
      },
    );
  },
  knobs: const [Knob('Height', 0.5), Knob('Haze', 0.6)],
);

final GalleryEntry _shoreline = animated(
  'Shoreline',
  'A beach from above. The foam is a white row with a crisp edge that the '
      'tide pushes up the sand and pulls back.',
  (t, k) {
    final tide = 0.12 * math.sin(t * 0.6) * k[0];
    double foam(double x) =>
        0.5 +
        tide +
        0.03 * math.sin(x * 9 + t) +
        0.02 * math.sin(x * 17 - t * 1.3);
    // The sand stays dark as far as the last wave reached.
    double wet(double x) => 0.72 + 0.02 * math.sin(x * 7 + 1);

    return bands(
      [
        Edge.flat(-0.05, const C(0xff0a4a6e)),
        Edge((x) => foam(x) - 0.26, (_) => const C(0xff1583a8)),
        Edge((x) => foam(x) - 0.07, (_) => const C(0xff46bcc8)),
        Edge((x) => foam(x) - 0.02, (_) => const C(0xffe9fbff)),
        ...hard(
          foam,
          (_) => const C(0xffffffff),
          (_) => const C(0xffb48d5a),
        ),
        Edge(wet, (_) => const C(0xffc9a56e)),
        Edge((x) => wet(x) + 0.07, (_) => const C(0xffecd7a6)),
        Edge.flat(1.05, const C(0xfff3e2b8)),
      ],
      cols: 11,
    );
  },
  knobs: const [Knob('Tide', 1)],
);

final GalleryEntry _nightTide = still(
  'Night Tide',
  'One swell of light under a black sky: six rows that follow the same '
      'curve at different distances.',
  (k) {
    double swell(double x) =>
        0.95 - k[0] * 0.5 - k[1] * 0.3 * math.sin((x - 0.1) * 2.6);

    return bands(
      [
        Edge.flat(-0.25, black),
        Edge((x) => swell(x) - 0.3, (_) => black),
        Edge((x) => swell(x) - 0.1, (_) => const C(0xff0a1a8a)),
        Edge(swell, (_) => const C(0xff3d5cff)),
        Edge((x) => swell(x) + 0.12, (_) => const C(0xffb9c2ff)),
        Edge((x) => swell(x) + 0.3, (_) => const C(0xfff1e9ff)),
        Edge.flat(1.3, const C(0xffe6dcff)),
      ],
      cols: 9,
      bg: black,
    );
  },
  knobs: const [Knob('Height', 0.45), Knob('Swell', 0.9)],
);

final GalleryEntry _moon = interactive(
  'Moon',
  'A polar mesh whose inner rings slide towards the light, which is all the '
      'shading a sphere needs. The pointer is the sun.',
  (p, k) {
    const center = Offset(0.5, 0.5);
    const bg = C(0xff05060a);
    final size = k[0];

    var light = -2.4;
    var reach = 0.62;
    if (p != null) {
      final d = p - center;
      light = math.atan2(d.dy, d.dx);
      reach = (d.distance / size).clamp(0.0, 1.0) * 0.8;
    }
    final lightAt =
        center + Offset(math.cos(light), math.sin(light)) * (size * reach);
    // With the light straight ahead the whole rim is lit.
    double lit(double a) =>
        lerpD(1, 0.5 + 0.5 * math.cos(a - light), reach / 0.8);

    return polar(
      segments: 12,
      rings: 7,
      bg: bg,
      center: (ring) => switch (ring) {
        0 => lightAt,
        1 => Offset.lerp(lightAt, center, 0.35)!,
        2 => Offset.lerp(lightAt, center, 0.75)!,
        _ => center,
      },
      radius: (ring, _) => switch (ring) {
        0 => 0,
        1 => size * 0.38,
        2 => size * 0.72,
        3 => size,
        4 => size + 0.004,
        5 => size * 1.3,
        _ => 1.1,
      },
      color: (ring, _, a) => switch (ring) {
        0 => const C(0xfffaf7ee),
        1 => const C(0xffe6e1d3),
        2 => const C(0xffb9b4a6),
        3 => mix(const C(0xff0c0c12), const C(0xff8a8679), lit(a)),
        4 => mix(bg, const C(0xff6a7a9a), 0.3 * lit(a)),
        _ => bg,
      },
    );
  },
  knobs: const [Knob('Size', 0.3, min: 0.15, max: 0.42)],
);

final GalleryEntry _saturn = stillLayers(
  'Saturn',
  'Three meshes: the rings, the planet over them, and the near half of the '
      'rings once more on top.',
  (k) {
    final tilt = (k[0] - 0.5) * 1.2;
    final open = 0.1 + k[1] * 0.34;
    const center = Offset(0.5, 0.5);
    const size = 0.19;
    const bg = C(0xff05060c);

    OMeshRect rings(double sweep, {Color? bg}) => polar(
          segments: sweep > 4 ? 16 : 8,
          rings: 7,
          bg: bg,
          sweep: sweep,
          squash: open,
          tilt: tilt,
          center: (_) => center,
          radius: (ring, _) =>
              size * const [1.25, 1.31, 1.62, 1.68, 1.74, 2.1, 2.17][ring],
          color: (ring, _, __) => const [
            C(0x00d9c7a0),
            C(0xccd9c7a0),
            C(0xe6efe2c4),
            C(0x40a8946a),
            C(0xd9cdb78a),
            C(0xb3a8946a),
            C(0x00a8946a),
          ][ring],
        );

    const bandColors = [
      C(0xffe8d5a8),
      C(0xffc9a877),
      C(0xffefe2c4),
      C(0xffb8905c),
      C(0xffdcc59a),
    ];
    final planet = polar(
      segments: 12,
      rings: 5,
      center: (_) => center,
      radius: (ring, _) => size * const [0.0, 0.55, 0.9, 1.0, 1.02][ring],
      color: (ring, _, a) {
        if (ring == 4) return const C(0x00b8905c);
        final r = const [0.0, 0.55, 0.9, 1.0][ring];
        // How far up the planet a vertex is, measured along its tilted axis.
        final latitude =
            r * (math.sin(a) * math.cos(tilt) - math.cos(a) * math.sin(tilt));
        final band = ramp(bandColors, (latitude + 1) / 2);
        // The light comes from the upper left.
        final shade = (0.5 + 0.5 * math.cos(a - 0.9)) * r;
        return mix(band, const C(0xff140d06), shade * 0.75 + r * 0.1);
      },
    );

    return [rings(tau, bg: bg), planet, rings(math.pi)];
  },
  knobs: const [Knob('Tilt', 0.32), Knob('Opening', 0.45)],
);

final GalleryEntry _iridescentRing = animated(
  'Iridescent Ring',
  'Seven rings on black. The colors depend on the direction and on time, so '
      'they travel around; one side is thicker than the other.',
  (t, k) {
    const colors = [
      C(0xff3d5cff),
      C(0xffc04bff),
      C(0xffff5a3d),
      C(0xffffd66b),
      C(0xff3dffd0),
    ];
    final size = k[0];

    return polar(
      segments: 16,
      rings: 7,
      bg: black,
      center: (_) => const Offset(0.5, 0.5),
      radius: (ring, a) {
        final thick = 1 + 0.4 * math.cos(a - t * 0.3);
        return switch (ring) {
          0 => 0,
          1 => size * 0.68,
          2 => size * 0.86,
          3 => size,
          4 => size + 0.045 * thick,
          5 => size + 0.14 * thick,
          _ => 1.0,
        };
      },
      color: (ring, _, a) {
        final hue = loop(colors, a / tau + t * 0.08);
        final next = loop(colors, a / tau + t * 0.08 + 0.18);
        return switch (ring) {
          2 => mix(black, next, 0.5),
          3 => mix(hue, white, 0.35),
          4 => next,
          5 => mix(black, hue, 0.25),
          _ => black,
        };
      },
    );
  },
  knobs: const [Knob('Size', 0.27, min: 0.15, max: 0.38)],
);

final GalleryEntry _tunnel = animated(
  'Tunnel',
  'Rings whose radii grow by a fixed ratio. Time pushes them all outwards '
      'and a new one opens in the middle.',
  (t, k) {
    const dark = C(0xff0a0420);
    const bright = [
      C(0xffff3d9a),
      C(0xff7a3dff),
      C(0xff3dc8ff),
      C(0xffffd66b),
    ];
    final travel = t * 0.6;
    final passed = travel.floor();
    final phase = travel - passed;
    final wander =
        Offset(0.12 * math.sin(t * 0.4), 0.09 * math.cos(t * 0.31)) * k[0];

    // Ring 0 is the vanishing point; the others start one ratio apart.
    double radiusOf(int ring) =>
        ring == 0 ? 0 : 0.02 * math.pow(1.7, ring - 1 + phase).toDouble();
    Color band(int m) => m.isOdd ? dark : loop(bright, m / 8);

    return polar(
      segments: 12,
      rings: 11,
      bg: dark,
      center: (ring) {
        // The far end of the tunnel drifts; the near end stays put.
        final near = (radiusOf(ring) / 0.7).clamp(0.0, 1.0);
        return const Offset(0.5, 0.5) + wander * (1 - near);
      },
      radius: (ring, _) => radiusOf(ring),
      color: (ring, _, __) => band(ring - 1 - passed),
    );
  },
  knobs: const [Knob('Bend', 1)],
);

final GalleryEntry _northStar = animatedLayers(
  'North Star',
  'A glow, then a star on top: a polar mesh with straight edges whose '
      'radius is long on four directions and short between them.',
  (t, k) {
    const center = Offset(0.5, 0.48);
    const night = C(0xff04071a);
    final lean = 0.06 * math.sin(t * 0.5);

    final glow = disc(
      center,
      0.85,
      const [C(0xffdfe9ff), C(0xff3d58a8), C(0xff101c4a), night, night],
      bg: night,
    );

    double length(int s) {
      final twinkle = 1 + 0.14 * math.sin(t * 2.1 + s * 1.3);
      if (s % 4 == 0) return (0.3 + k[0] * 0.2) * twinkle;
      if (s.isEven) return 0.15 * twinkle;
      return 0.032;
    }

    final star = polar(
      segments: 16,
      rings: 4,
      round: false,
      start: lean,
      center: (_) => center,
      // Directions are a sixteenth of a turn apart, so this picks the segment.
      radius: (ring, a) {
        final s = ((a - lean) / tau * 16).round() % 16;
        return switch (ring) {
          0 => 0,
          1 => 0.022,
          2 => length(s) * 0.4,
          _ => length(s),
        };
      },
      color: (ring, _, __) => switch (ring) {
        0 || 1 => white,
        2 => const C(0xb3cfe0ff),
        _ => const C(0x00cfe0ff),
      },
    );

    return [glow, star];
  },
  knobs: const [Knob('Rays', 0.6)],
);
