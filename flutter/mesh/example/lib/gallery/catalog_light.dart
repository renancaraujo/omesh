import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// Light: beams, flares, glass and screens.
final lightEntries = <GalleryEntry>[
  _stageLight,
  _prismEdge,
  _dispersion,
  _flutedGlass,
  _lenses,
  _halo,
];

final GalleryEntry _stageLight = interactive(
  'Stage Light',
  'A 5x5 mesh pinched to a point at the top. The pointer drags the pool of '
      'light across the floor.',
  (p, k) {
    final px = (p?.dx ?? 0.5).clamp(0.14, 0.86);
    final spread = 0.1 + k[0] * 0.14;
    const floorY = 0.8;
    const bg = C(0xff07080d);
    const floor = C(0xff14151d);
    const light = C(0xfffff3c4);
    const ys = [-0.05, 0.25, 0.55, floorY, 1.05];

    return grid(
      5,
      5,
      straight: true,
      bg: bg,
      at: (c, r) {
        final y = ys[r];
        // 0 at the lamp, 1 where the beam lands.
        final along = ((y + 0.05) / (floorY + 0.05)).clamp(0.0, 1.0);
        final x = lerpD(0.5, px, along) + (r == 4 ? (px - 0.5) * 0.2 : 0);
        final half = lerpD(0.012, spread, along) * (r == 4 ? 1.5 : 1);
        return switch (c) {
          0 => (-0.05, y),
          1 => (x - half, y),
          2 => (x, y),
          3 => (x + half, y),
          _ => (1.05, y),
        };
      },
      color: (c, r) {
        final surround = r >= 3 ? floor : bg;
        if (c == 0 || c == 4) return surround;
        final strength = const [1.0, 0.55, 0.45, 0.95, 0.3][r];
        return c == 2
            ? mix(surround, light, strength)
            : mix(surround, const C(0xffb89a5a), strength * 0.3);
      },
    );
  },
  knobs: const [Knob('Spread', 0.5)],
);

final GalleryEntry _prismEdge = still(
  'Prism Edge',
  'Slanted bands that climb from dark to a bright edge, then drop straight '
      'back to dark.',
  (k) {
    const bg = C(0xff060208);
    final tilt = (k[0] - 0.5) * 1.6;
    final reach = 0.5 + k[1] * 0.8;
    double at(double d, double x) =>
        k[2] + (d - 0.5) * reach + tilt * (x - 0.5);
    Edge row(double d, Color color) => Edge((x) => at(d, x), (_) => color);

    return bands(
      [
        row(-2, bg),
        row(0.1, bg),
        row(0.32, const C(0xff2a0a4a)),
        row(0.5, const C(0xffc0126a)),
        row(0.66, const C(0xffff6a2a)),
        ...hard((x) => at(0.8, x), (_) => const C(0xffffe9c4), (_) => bg),
        row(3, bg),
      ],
      cols: 3,
      bg: bg,
    );
  },
  knobs: const [Knob('Tilt', 0.62), Knob('Spread', 0.5), Knob('Offset', 0.5)],
);

final GalleryEntry _dispersion = still(
  'Refraction',
  'Nine rows that start as one thin white line and fan out. Past the split, '
      'each row takes its own color.',
  (k) {
    const bg = C(0xff04040a);
    const spectrum = [
      bg,
      C(0xffff3d3d),
      C(0xffff9a2a),
      C(0xffffe14a),
      C(0xff4ade80),
      C(0xff3dd6ff),
      C(0xff3d6bff),
      C(0xffa13dff),
      bg,
    ];
    final split = 0.2 + k[0] * 0.3;
    final spread = 0.2 + k[1] * 0.5;
    final tilt = (k[2] - 0.5) * 0.4;

    double y(int i, double x) {
      final fan = x < split ? 0.0 : (x - split) / (1.05 - split);
      return 0.5 +
          tilt * (x - 0.5) +
          (i - 4) / 4 * (0.012 + fan * spread) +
          fan * 0.06;
    }

    return bands(
      [
        Edge.flat(-0.5, bg),
        for (var i = 0; i < 9; i++)
          Edge(
            (x) => y(i, x),
            (x) => i == 0 || i == 8
                ? bg
                : mix(white, spectrum[i], smooth((x - split) / 0.25)),
          ),
        Edge.flat(1.5, bg),
      ],
      xs: [
        -0.05,
        split - 0.12,
        split,
        split + 0.1,
        split + 0.25,
        (split + 1.3) / 2,
        1.05,
      ],
      bg: bg,
    );
  },
  knobs: const [Knob('Split', 0.4), Knob('Spread', 0.6), Knob('Angle', 0.5)],
);

final GalleryEntry _flutedGlass = interactive(
  'Fluted Glass',
  'Nine flutes, each two columns a hair from the next. A flute shows what '
      'is behind it squeezed and mirrored; the pointer moves the light back '
      'there.',
  tessellation: 2,
  (p, k) {
    const flutes = 9;
    final light = p ?? const Offset(0.5, 0.45);

    Color behind(double x, double y) {
      final glow = bell(x - light.dx, 0.18) * bell(y - light.dy, 0.45);
      return mix(
        mix(const C(0xff0a1440), const C(0xff2a5be0), y * 0.9),
        mix(const C(0xffff4a1a), const C(0xffffe6c0), glow),
        glow,
      );
    }

    double yOf(int r) => r / 4 * 1.1 - 0.05;

    return grid(
      flutes * 2,
      5,
      straight: true,
      at: (c, r) {
        final flute = c ~/ 2;
        final x =
            c.isEven ? flute / flutes + 0.0015 : (flute + 1) / flutes - 0.0015;
        return (x * 1.1 - 0.05, yOf(r));
      },
      color: (c, r) {
        final flute = c ~/ 2;
        final middle = (flute + 0.5) / flutes;
        final reach = 0.5 / flutes * (0.4 + k[0] * 2);
        final seen = behind(
          c.isEven ? middle + reach : middle - reach,
          yOf(r).clamp(0.0, 1.0),
        );
        return c.isEven ? mix(seen, black, 0.35) : mix(seen, white, 0.12);
      },
    );
  },
  knobs: const [Knob('Refraction', 0.5)],
);

final GalleryEntry _lenses = stillLayers(
  'Lenses',
  'Three see-through round meshes on black. Each has a thin rim that is '
      'bright on one side and fades as it goes around.',
  (k) {
    final spread = k[0];
    final size = 0.3 + k[1] * 0.25;

    OMeshRect lens(
      Offset center,
      double r,
      double brightAt,
      Color tint, {
      Color? bg,
    }) =>
        polar(
          segments: 16,
          rings: 5,
          bg: bg,
          center: (_) => center,
          radius: (ring, _) => [0.0, r * 0.8, r - 0.014, r, r + 0.008][ring],
          color: (ring, _, a) {
            final lit = 0.2 + 0.8 * (0.5 + 0.5 * math.cos(a - brightAt));
            return switch (ring) {
              0 => fade(tint, 0.05),
              1 => fade(tint, 0.06 + 0.1 * lit),
              2 => fade(tint, 0.25 * lit),
              3 => fade(mix(tint, white, 0.5), lit),
              _ => fade(tint, 0),
            };
          },
        );

    return [
      lens(
        Offset(0.5 - 0.28 * spread, 0.62),
        size,
        -2.2,
        const C(0xffffd9a8),
        bg: black,
      ),
      lens(
        Offset(0.5 + 0.3 * spread, 0.3),
        size * 0.8,
        -0.6,
        const C(0xffffc27a),
      ),
      lens(
        Offset(0.62 + 0.1 * spread, 0.84),
        size * 1.1,
        3.6,
        const C(0xffffe9c9),
      ),
    ];
  },
  knobs: const [Knob('Spread', 0.6), Knob('Size', 0.5)],
);

final GalleryEntry _halo = still(
  'Halo',
  'Half of a polar mesh again, but here the color lives in thin rings '
      'between wide dark ones.',
  (k) {
    const bg = C(0xff02030a);
    final size = k[0];
    final w = 0.025 + k[1] * 0.09;
    final radii = [
      size * 0.3,
      size * 0.5,
      size * 0.64,
      size - w,
      size,
      size + w,
      size + w * 3.2,
      1.9,
    ];
    const colors = [
      bg,
      C(0xff10246a),
      bg,
      C(0xff1a4bff),
      C(0xffcfe6ff),
      C(0xff2a6bff),
      bg,
      bg,
    ];

    return polar(
      segments: 8,
      rings: radii.length,
      bg: bg,
      start: math.pi,
      sweep: math.pi,
      center: (_) => Offset(k[2], 1.06),
      radius: (ring, _) => radii[ring],
      // The arcs fade as they come down to the ground.
      color: (ring, _, a) =>
          mix(colors[ring], bg, math.pow(math.cos(a), 4) * 0.7),
    );
  },
  knobs: const [
    Knob('Radius', 0.62, min: 0.3, max: 1),
    Knob('Thickness', 0.4),
    Knob('Center', 0.5, min: 0.2, max: 0.8),
  ],
);
