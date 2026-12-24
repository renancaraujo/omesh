// Examples taken out of the gallery: light, screens and plain blends.

import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

final clipartLight = <GalleryEntry>[
  _radar,
  _holoFoil,
  _shimmer,
  _bokeh,
  _doorway,
  _thermal,
  _dome,
  _fringe,
  _fourCorners,
  _inferred,
  _cornerGlows,
  _candy,
  _stratosphere,
  _ferrofluid,
  _terminator,
];

final GalleryEntry _radar = animated(
  'Radar',
  'A polar mesh whose first and last columns sit a hair apart, bright on '
      'one side and dark on the other. That seam is the sweep.',
  (t, k) {
    const bg = C(0xff020a06);
    const scope = C(0xff062a1a);
    const beam = C(0xff5dffa8);
    const us = [0.0, 0.03, 0.1, 0.22, 0.4, 0.6, 0.8, 0.996, 1.0];

    return polar(
      segments: 8,
      us: us,
      rings: 6,
      bg: bg,
      start: t * (0.6 + k[0]),
      sweep: -tau,
      center: (_) => const Offset(0.5, 0.5),
      radius: (ring, _) => const [0.0, 0.14, 0.28, 0.42, 0.424, 1.0][ring],
      color: (ring, col, _) {
        if (ring >= 4) return bg;
        // Brightest at the head of the sweep, fading behind it.
        final glow = math.exp(-us[col] * 5);
        final lit = mix(scope, beam, glow * (0.4 + 0.2 * ring));
        return ring == 3 ? mix(lit, beam, 0.25) : lit;
      },
    );
  },
  knobs: const [Knob('Speed', 0.4)],
);

final GalleryEntry _holoFoil = interactive(
  'Holo Foil',
  'Slanted rows in the colors of a foil sticker. The pointer shifts which '
      'color each row gets and brightens whatever is near it.',
  (p, k) {
    const foil = [
      C(0xffff7ad9),
      C(0xffffd66b),
      C(0xff7affc9),
      C(0xff6ab8ff),
      C(0xffc79aff),
    ];
    const rows = 9;
    final at = p ?? const Offset(0.5, 0.5);
    double y(int i, double x) => -0.45 + i * 0.24 - 0.5 * (x - 0.5);

    return bands(
      [
        for (var i = 0; i < rows; i++)
          Edge(
            (x) => y(i, x),
            (x) {
              final phase =
                  i / rows * (1 + k[0] * 1.5) + at.dx * 0.9 - at.dy * 0.5;
              final near = bell((Offset(x, y(i, x)) - at).distance, 0.25);
              return mix(
                mix(const C(0xffc4cad4), loop(foil, phase), 0.75),
                white,
                near * 0.6,
              );
            },
          ),
      ],
      cols: 5,
    );
  },
  knobs: const [Knob('Density', 0.4)],
);

final GalleryEntry _shimmer = animated(
  'Shimmer',
  'A grey card and three slanted columns that carry a highlight across it, '
      'the way a loading placeholder does.',
  tessellation: 2,
  (t, k) {
    final at = lerpD(-0.3, 1.3, (t * 0.5) % 1);
    final width = 0.06 + k[0] * 0.14;
    Color card(double y) => mix(const C(0xffe6e9ee), const C(0xffd3d8e0), y);
    Edge column(double offset, Color? Function(double y) color) =>
        Edge((y) => at + offset + (0.5 - y) * 0.35, color);

    return vbands(
      [
        Edge((_) => -0.9, card),
        column(-width, card),
        column(0, (_) => white),
        column(width, card),
        Edge((_) => 1.9, card),
      ],
      rows: 3,
      round: false,
    );
  },
  knobs: const [Knob('Width', 0.5)],
);

const _bokehLights = [
  (Offset(0.22, 0.3), 0.13, C(0xffffb347)),
  (Offset(0.62, 0.22), 0.1, C(0xffff6f91)),
  (Offset(0.8, 0.5), 0.16, C(0xff4dd0c8)),
  (Offset(0.4, 0.6), 0.19, C(0xffffe0a3)),
  (Offset(0.15, 0.78), 0.11, C(0xffc79aff)),
  (Offset(0.68, 0.82), 0.14, C(0xffff8a3d)),
  (Offset(0.47, 0.18), 0.07, C(0xffffffff)),
];

final GalleryEntry _bokeh = animatedLayers(
  'Bokeh',
  'A dark backdrop and seven round meshes, see-through in the middle and '
      'brighter at the rim, each drifting on its own.',
  (t, k) {
    final backdrop = bands(
      [
        Edge.flat(-0.05, const C(0xff0a0612)),
        Edge.flat(0.6, const C(0xff1a0f2a)),
        Edge.flat(1.05, const C(0xff3a1a2a)),
      ],
      cols: 2,
    );

    return [
      backdrop,
      for (final (i, (home, size, color)) in _bokehLights.indexed)
        () {
          final at = home +
              Offset(
                0.03 * math.sin(t * 0.3 + i * 2),
                0.02 * math.cos(t * 0.23 + i * 1.7),
              );
          final r = size * (0.6 + k[0] * 0.8);
          final alpha = 0.3 + 0.25 * noise(t * 0.5 + i * 9, i);
          return polar(
            segments: 12,
            rings: 5,
            center: (_) => at,
            radius: (ring, _) => const [0.0, 0.75, 0.93, 1.0, 1.06][ring] * r,
            color: (ring, _, __) => switch (ring) {
              0 || 1 => fade(color, alpha * 0.8),
              2 => fade(mix(color, white, 0.3), alpha * 1.2),
              3 => fade(color, alpha),
              _ => fade(color, 0),
            },
          );
        }(),
    ];
  },
  knobs: const [Knob('Blur', 0.5)],
);

final GalleryEntry _doorway = interactive(
  'Doorway',
  'A dark room with one bright rectangle. Columns and rows doubled up a '
      'hair apart make its edges, and the pointer opens the door.',
  tessellation: 4,
  (p, k) {
    const right = 0.64;
    const top = 0.2;
    const floorY = 0.72;
    const wall = C(0xff14110f);
    const floor = C(0xff1f1a16);
    const warm = C(0xfffff0c8);
    final left = right - lerpD(0.05, 0.36, p?.dx ?? 0.3);
    final xs = [-0.05, left - 0.004, left, right, right + 0.004, 1.05];
    const ys = [-0.05, top - 0.004, top, floorY - 0.004, floorY, 1.05];
    // The light widens as it crosses the floor.
    final spill = [
      -0.05,
      left - 0.28,
      left - 0.1,
      right + 0.18,
      right + 0.4,
      1.05,
    ];

    return grid(
      6,
      6,
      straight: true,
      bg: wall,
      at: (c, r) => (r == 5 ? spill[c] : xs[c], ys[r]),
      color: (c, r) {
        final inDoor = c == 2 || c == 3;
        final beside = c == 1 || c == 4;
        return switch (r) {
          2 when inDoor => const C(0xffffb060),
          3 when inDoor => warm,
          4 when inDoor => mix(floor, warm, 0.85 * k[0]),
          4 when beside => mix(floor, warm, 0.12 * k[0]),
          5 when inDoor => mix(floor, warm, 0.3 * k[0]),
          4 || 5 => floor,
          _ => wall,
        };
      },
    );
  },
  knobs: const [Knob('Light', 1)],
);

final GalleryEntry _thermal = interactive(
  'Thermal',
  'Seven rings, hot to cold, a little lopsided. Their center is wherever '
      'the pointer is.',
  (p, k) {
    const heat = [
      C(0xfffff7d6),
      C(0xffffd23d),
      C(0xffff7a1a),
      C(0xffd1126a),
      C(0xff5a0f9a),
      C(0xff10207a),
      C(0xff050a2a),
    ];
    final at = p ?? const Offset(0.5, 0.5);

    return polar(
      segments: 12,
      rings: 7,
      bg: heat.last,
      center: (_) => at,
      radius: (ring, a) =>
          const [0.0, 0.05, 0.12, 0.21, 0.33, 0.5, 1.7][ring] *
          (0.6 + k[0] * 0.8) *
          (ring == 6 ? 1 : 1 + 0.14 * math.sin(3 * a + ring)),
      color: (ring, _, __) => heat[ring],
    );
  },
  knobs: const [Knob('Heat', 0.5)],
);

final GalleryEntry _dome = still(
  'Dome',
  'Half of a polar mesh centered below the picture: a warm core, a cool '
      'glow around it, then black.',
  (k) {
    final rise = 0.35 + k[0] * 0.35;
    final aura = k[1];

    return polar(
      segments: 8,
      rings: 7,
      bg: black,
      start: math.pi,
      sweep: math.pi,
      center: (_) => const Offset(0.5, 1.12),
      radius: (ring, _) => [
        0.0,
        rise * 0.6,
        rise * 0.85,
        rise,
        rise + 0.06 + aura * 0.1,
        rise + 0.2 + aura * 0.3,
        1.7,
      ][ring],
      color: (ring, _, __) => const [
        C(0xfffff0e6),
        C(0xffff9a7a),
        C(0xffff5a4a),
        C(0xffc93a6a),
        C(0xff2a6bff),
        C(0xff0a1a5a),
        black,
      ][ring],
    );
  },
  knobs: const [Knob('Height', 0.5), Knob('Aura', 0.6)],
);

final GalleryEntry _fringe = still(
  'Fringe',
  'Thirty thin bars a hair apart. Each fades from the sky to black over its '
      'own distance, which smears the horizon into streaks.',
  tessellation: 2,
  (k) {
    const bars = 30;
    double top(int b) =>
        0.3 + k[0] * (0.28 * noise(b * 0.9, 4) + 0.1 * hash(9, b));
    double bottom(int b) => 0.93 - 0.14 * k[0] * hash(11, b);

    return grid(
      bars * 2,
      6,
      straight: true,
      bg: black,
      at: (c, r) {
        final b = c ~/ 2;
        final x = c.isEven ? b / bars + 0.0008 : (b + 1) / bars - 0.0008;
        return (
          x * 1.1 - 0.05,
          switch (r) {
            0 => -0.05,
            1 => 0.16,
            2 => top(b),
            3 => bottom(b),
            4 => 0.985,
            _ => 1.05,
          },
        );
      },
      color: (c, r) => switch (r) {
        0 => const C(0xffff9a7a),
        1 => const C(0xffec6e50),
        2 || 3 => black,
        4 => const C(0xffd9583c),
        _ => const C(0xff7a2a1c),
      },
    );
  },
  knobs: const [Knob('Smear', 0.8)],
);

final GalleryEntry _fourCorners = still(
  'Four Corners',
  'The smallest mesh there is: two by two vertices, one color each.',
  (_) => OMeshRect(
    width: 2,
    height: 2,
    vertices: [(0, 0).v, (1, 0).v, (0, 1).v, (1, 1).v],
    colors: const [
      C(0xffff3d7a), C(0xffffb03a), //
      C(0xff3d6bff), C(0xff3dffd0), //
    ],
  ),
);

final GalleryEntry _inferred = still(
  'Inferred',
  'Six vertices have a color. The other ten are null, and the mesh works '
      'them out.',
  (k) => grid(
    4,
    4,
    at: (c, r) => switch ((c, r)) {
      (1, 1) => (0.3 + k[0] * 0.2, 0.3),
      (2, 2) => (0.7 - k[0] * 0.2, 0.7),
      _ => (c / 3, r / 3),
    },
    color: (c, r) => switch ((c, r)) {
      (0, 0) => const C(0xff1a0a3d),
      (3, 0) => const C(0xffff7a3a),
      (0, 3) => const C(0xff3d2bff),
      (3, 3) => const C(0xff0a0a1e),
      (1, 1) => const C(0xffffd66b),
      (2, 2) => const C(0xffff3d9a),
      _ => null,
    },
  ),
  knobs: const [Knob('Pinch', 0.3)],
);

final GalleryEntry _cornerGlows = still(
  'Corner Glows',
  'A 4x4 mesh that is dark almost everywhere, with a light in two opposite '
      'corners.',
  (k) => grid(
    4,
    4,
    bg: const C(0xff07070c),
    at: (c, r) => switch ((c, r)) {
      (1, 1) => (0.2 + k[0] * 0.3, 0.2 + k[0] * 0.3),
      (2, 2) => (0.8 - k[0] * 0.3, 0.8 - k[0] * 0.3),
      _ => (c / 3 * 1.1 - 0.05, r / 3 * 1.1 - 0.05),
    },
    color: (c, r) => const [
      C(0xff3d2bff), C(0xff1a1466), C(0xff0a0a1a), C(0xff07070c), //
      C(0xff1a1466), C(0xff14104a), C(0xff0a0914), C(0xff0a0712), //
      C(0xff0a0a1a), C(0xff0a0914), C(0xff2a0a2a), C(0xff7a124a), //
      C(0xff07070c), C(0xff0a0712), C(0xff7a124a), C(0xffff2a8a), //
    ][r * 4 + c],
  ),
  knobs: const [Knob('Reach', 0.45)],
);

final GalleryEntry _candy = still(
  'Candy',
  'Sixteen colors on a 4x4 mesh, with the four inner vertices nudged out of '
      'line.',
  (k) => grid(
    4,
    4,
    at: (c, r) => switch ((c, r)) {
      (1, 1) => (0.33 - k[0] * 0.1, 0.33 + k[0] * 0.1),
      (2, 1) => (0.67 + k[0] * 0.06, 0.33 - k[0] * 0.14),
      (1, 2) => (0.33 + k[0] * 0.06, 0.67 + k[0] * 0.1),
      (2, 2) => (0.67 - k[0] * 0.06, 0.67 - k[0] * 0.1),
      _ => (c / 3 * 1.1 - 0.05, r / 3 * 1.1 - 0.05),
    },
    color: (c, r) => const [
      C(0xffb8f0d8), C(0xffd6f5c9), C(0xfffff0a8), C(0xffffd0a8), //
      C(0xffa8e0ff), C(0xffc9b6ff), C(0xffffc2e2), C(0xffff9a8b), //
      C(0xff8fb8ff), C(0xffb49cff), C(0xffff8fc7), C(0xffffb37a), //
      C(0xffc9d6ff), C(0xffe6c8ff), C(0xffffd6ea), C(0xfffff0c2), //
    ][r * 4 + c],
  ),
  knobs: const [Knob('Stir', 0.5)],
);

final GalleryEntry _stratosphere = still(
  'Stratosphere',
  'The air of a planet seen edge-on: eleven rows that follow one shallow '
      'arc, crowded together where the light is.',
  (k) {
    const space = C(0xff05060a);
    final top = 0.18 + k[1] * 0.3;
    final glow = 0.6 + k[2] * 0.8;
    double line(double x) => top + k[0] * 0.5 * (x - 0.55) * (x - 0.55);
    Edge at(double d, Color Function(double x) color) =>
        Edge((x) => line(x) + d, color);
    // The air is hazier on one side and deeper on the other.
    Color air(Color color, double x) =>
        mix(color, const C(0xffe9eefb), (1 - x).clamp(0.0, 1.0) * 0.4);

    return bands(
      [
        Edge.flat(-0.4, space),
        at(-0.26 * glow, (_) => const C(0xff060810)),
        at(-0.13 * glow, (_) => const C(0xff0b1c4a)),
        at(-0.065 * glow, (_) => const C(0xff1f5bd6)),
        at(-0.028 * glow, (_) => const C(0xff6fb0ff)),
        at(-0.01, (_) => const C(0xffe9e6ff)),
        at(
          0,
          // The thin line where the light turns pink, pinker to the sides.
          (x) => mix(
            const C(0xfff3ecf6),
            const C(0xffffc4d2),
            k[3] * (0.3 + 0.7 * (2 * (x - 0.5)).abs().clamp(0.0, 1.0)),
          ),
        ),
        at(0.02, (x) => air(const C(0xffd6dcf6), x)),
        at(0.1, (x) => air(const C(0xffa9c6ee), x)),
        at(0.36, (x) => air(const C(0xff6ea3dd), x)),
        Edge((_) => 1.4, (x) => air(const C(0xff4a7fc0), x)),
      ],
      cols: 9,
      bg: space,
    );
  },
  knobs: const [
    Knob('Curve', 0.5),
    Knob('Height', 0.4),
    Knob('Glow', 0.5),
    Knob('Warmth', 0.7),
  ],
);

final GalleryEntry _ferrofluid = interactiveLayers(
  'Ferrofluid',
  'Ink around a bright hole, on a studio backdrop. Every spike is four '
      'columns of one mesh, and the spikes reach for the pointer.',
  tessellation: 2,
  (p, k) {
    const home = Offset(0.5, 0.46);
    const ink = C(0xff0b0b0a);
    const spikes = 28;
    const cols = spikes * 4 + 1;
    const hole = 0.045;
    const ring = 0.085;

    var pull = 0.0;
    var toward = 0.0;
    var center = home;
    if (p != null) {
      final d = p - home;
      toward = math.atan2(d.dy, d.dx);
      pull = smooth(d.distance / 0.25);
      center = home + d * 0.04;
    }

    final backdrop = grid(
      3,
      3,
      at: (c, r) => (c / 2 * 1.1 - 0.05, r / 2 * 1.1 - 0.05),
      color: (c, r) => const [
        C(0xff8d8a84), C(0xffaaa7a1), C(0xffbdbab3), //
        C(0xffa3a09a), C(0xffcbc8c1), C(0xffdcd9d2), //
        C(0xffb3b0a9), C(0xffd6d3cc), C(0xffebe8e1), //
      ][r * 3 + c],
    );

    // A plate on the floor, and the shadow under it.
    final shadow = disc(
      const Offset(0.5, 0.912),
      0.36,
      const [C(0x59000000), C(0x2e000000), C(0x00000000)],
      squash: 0.11,
    );
    final plate = polar(
      segments: 16,
      rings: 4,
      squash: 0.09,
      center: (_) => const Offset(0.5, 0.9),
      radius: (ring, _) => const [0.0, 0.21, 0.275, 0.28][ring],
      color: (ring, _, __) => const [
        C(0xffe4e1da),
        C(0xffcfccc5),
        C(0xff1c1b19),
        C(0x001c1b19),
      ][ring],
    );

    // A hairline circle: three rings a few thousandths apart.
    final circle = polar(
      segments: 24,
      rings: 3,
      center: (_) => home,
      radius: (ring, _) => 0.34 + (ring - 1) * 0.003,
      color: (ring, _, __) =>
          ring == 1 ? const C(0x99302f2c) : const C(0x00302f2c),
    );

    // No two spikes point quite where an even spacing would put them.
    double lean(int s) => 0.5 + (hash(7, s) - 0.5) * 0.5;

    double reach(int s) {
      final angle = (s + lean(s)) / spikes * tau;
      // Most spikes are short; a few run long.
      final rest =
          0.1 + k[0] * (0.04 + 0.2 * math.pow(hash(3, s), 1.6).toDouble());
      final drawn = bell(turn(angle, toward), 0.7) * pull;
      return math.min(rest * (1 + k[1] * (1.1 * drawn - 0.2 * pull)), 0.44);
    }

    final corona = grid(
      cols,
      6,
      straight: true,
      at: (c, r) {
        final s = (c ~/ 4) % spikes;
        // Each spike is a valley, a flank, a tip and another flank.
        final slot = c % 4;
        final tip = slot == 2;
        final within = switch (slot) {
          0 => 0.0,
          1 => lean(s) - 0.16,
          2 => lean(s),
          _ => lean(s) + 0.16,
        };
        final a = (c ~/ 4 + within) / spikes * tau;
        final radius = switch (r) {
          0 => 0.0,
          1 => hole - 0.004,
          2 => hole,
          3 => ring + (tip ? 0.01 : 0),
          4 => tip ? ring + (reach(s) - ring) * 0.45 : ring + 0.02,
          _ => tip ? reach(s) : ring + 0.045,
        };
        return (
          center.dx + radius * math.cos(a),
          center.dy + radius * math.sin(a),
        );
      },
      color: (c, r) {
        final tip = c % 4 == 2;
        return switch (r) {
          0 => const C(0xfff4f2ec),
          1 => const C(0xffe2dfd8),
          2 => ink,
          3 => fade(ink, tip ? 0.95 : 0.72),
          4 => fade(ink, tip ? 0.7 : 0.22),
          _ => fade(ink, 0),
        };
      },
    );

    return [backdrop, shadow, plate, circle, corona];
  },
  knobs: const [Knob('Spikes', 0.7), Knob('Pull', 0.8)],
);

final GalleryEntry _terminator = stillLayers(
  'Terminator',
  'Where day ends on something round: rows that run along the shadow '
      'line. The line itself is scalloped and crisp, and space cuts in with '
      'a second mesh.',
  tessellation: 4,
  (k) {
    // Towards the light: to the right and a little down.
    const lightward = Offset(0.94, 0.35);
    const depth = [-0.6, -0.004, 0, 0.03, 0.1, 0.25, 0.5, 1.0, 1.8];
    // The ground is darkest where the light only grazes it.
    const grey = [
      black,
      black,
      C(0xff383838),
      C(0xff585858),
      C(0xff7a7a7a),
      C(0xff969696),
      C(0xffababab),
      C(0xffbbbbbb),
      C(0xffc6c6c6),
    ];
    final relief = k[1];

    // The shadow line, from the top of the picture to the bottom.
    Offset line(double u) {
      const p0 = Offset(0.6, -0.05);
      const p1 = Offset(0.55, 0.55);
      const p2 = Offset(0.2, 1.08);
      return Offset.lerp(
            Offset.lerp(p0, p1, u),
            Offset.lerp(p1, p2, u),
            u,
          )! +
          Offset((k[0] - 0.5) * 0.4, 0);
    }

    // Shadows bite into the light in rounded bays, no two the same size.
    double bite(double u) {
      final bays = math.pow(math.sin(u * 19 + 4 * noise(u * 4, 2)).abs(), 0.5) *
          (0.25 + 0.75 * noise(u * 7, 3));
      return relief * (0.09 * bays + 0.05 * noise(u * 23, 4) - 0.04);
    }

    final ground = surface(
      cols: 41,
      rows: depth.length,
      bg: black,
      at: (row, u) {
        // The bays fade out a little way into the light.
        final follow =
            switch (row) { 1 || 2 => 1.0, 3 => 0.8, 4 => 0.4, _ => 0.0 };
        return line(u) + lightward * (depth[row] + bite(u) * follow);
      },
      color: (row, _, u) => row < 2
          ? black
          : mix(
              grey[row],
              row.isEven ? black : white,
              0.1 * relief * noise(u * 13 + row * 3.7, row + 5),
            ),
    );

    // Space, ending on the edge of the sphere.
    final limb = polar(
      segments: 8,
      rings: 3,
      start: -2,
      sweep: 1.75,
      center: (_) => const Offset(0.42, 1.28),
      radius: (ring, _) => const [1.247, 1.25, 2.5][ring],
      color: (ring, _, __) => ring == 0 ? const C(0x00000000) : black,
    );

    return [ground, limb];
  },
  knobs: const [Knob('Phase', 0.5), Knob('Relief', 0.8)],
);
