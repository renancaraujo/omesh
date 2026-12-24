// Examples taken out of the gallery: shapes, cloth, and things that move.

import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';

final clipartForm = <GalleryEntry>[
  _twist,
  _silkDunes,
  _chrome,
  _curtain,
  _banner,
  _papercut,
  _sunburst,
  _lily,
  _pinwheel,
  _liquidMarble,
  _flow,
  _jelly,
  _candle,
  _lavaLamp,
  _equalizer,
  _glitch,
  _heartbeat,
  _iris,
  _vinyl,
  _diamond,
  _colorWheel,
  _goldenCorner,
  _pillars,
  _sodium,
];

final GalleryEntry _twist = animated(
  'Twist',
  'Three rows: two edges and a middle. Where the edges cross, the ribbon '
      'turns over and shows its other side.',
  (t, k) {
    double middle(double x) => 0.5 + 0.13 * math.sin(tau * x * 0.8 + t * 0.3);
    double half(double x) =>
        (0.06 + k[0] * 0.14) * math.cos(math.pi * x * (1 + k[1] * 2) + t * 0.6);
    // 1 where the front faces us, 0 where the back does.
    double face(double x) => smooth(half(x) / 0.06 + 0.5);
    Color edge(double x) =>
        mix(const C(0xffb03a1a), const C(0xff1a2bb0), face(x));
    Color core(double x) =>
        mix(const C(0xffffc27a), const C(0xff7ad0ff), face(x));

    return bands(
      [
        Edge((x) => middle(x) - half(x), edge),
        Edge(middle, core),
        Edge((x) => middle(x) + half(x), edge),
      ],
      cols: 17,
      bg: const C(0xff050510),
    );
  },
  knobs: const [Knob('Width', 0.5), Knob('Twists', 0.4)],
);

final GalleryEntry _silkDunes = still(
  'Silk Dunes',
  'Five layers. Each is lit along its top edge and fades down to the '
      'shadow it leaves on the next.',
  (k) {
    Color lit(double x) => ramp(
          const [C(0xff3a5be0), C(0xffc9a0ff), C(0xffffb080), C(0xffff7a3a)],
          x,
        );
    Color shade(double x) => ramp(
          const [C(0xff0c1450), C(0xff33246e), C(0xff8a3a34), C(0xff9a3014)],
          x,
        );
    double edge(int l, double x) =>
        0.04 +
        l * 0.2 +
        (k[1] - 0.5) * 0.6 * (x - 0.5) +
        k[0] * 0.09 * math.sin(tau * (x * (0.7 + l * 0.13) + l * 0.37));

    return bands(
      [
        Edge((_) => -0.4, (x) => mix(lit(x), white, 0.5)),
        for (var l = 0; l < 5; l++)
          ...hard(
            (x) => edge(l, x),
            (x) => l == 0
                ? mix(lit(x), white, 0.3)
                : mix(shade(x), black, (l - 1) * 0.06),
            (x) => mix(lit(x), white, 0.28 - l * 0.06),
          ),
        Edge((_) => 1.4, (x) => mix(shade(x), black, 0.3)),
      ],
      cols: 9,
    );
  },
  knobs: const [Knob('Swell', 0.7), Knob('Tilt', 0.7)],
);

final GalleryEntry _chrome = still(
  'Chrome',
  'The old chrome look: sky down to a white horizon, one crisp line, then '
      'earth up to gold.',
  (k) {
    double horizon(double x) =>
        0.3 + k[0] * 0.4 + k[1] * 0.07 * math.sin(tau * x * 1.2 + 1);

    return bands(
      [
        Edge.flat(-0.3, const C(0xff1a3fc4)),
        Edge((x) => horizon(x) - 0.3, (_) => const C(0xff2a5be0)),
        Edge((x) => horizon(x) - 0.12, (_) => const C(0xff7ac4ff)),
        ...hard(horizon, (_) => white, (_) => const C(0xff2a1408)),
        Edge((x) => horizon(x) + 0.12, (_) => const C(0xffa05a1a)),
        Edge((x) => horizon(x) + 0.3, (_) => const C(0xffffc24a)),
        Edge.flat(1.4, const C(0xfffff0c0)),
      ],
    );
  },
  knobs: const [Knob('Horizon', 0.5), Knob('Wave', 0.6)],
);

final GalleryEntry _curtain = interactive(
  'Curtain',
  'Nine columns, light and shadow by turns. The pointer pushes the folds '
      'apart, more so towards the hem.',
  (p, k) {
    const shadow = C(0xff1a0408);

    Edge fold(int c) => Edge(
          (y) {
            if (c == 0) return -0.05;
            if (c == 8) return 1.05;
            final hang = y.clamp(0.0, 1.0);
            var x = c / 8 + k[1] * 0.05 * hang * math.sin(c * 1.3 + hang * 3);
            if (p != null) {
              final d = x - p.dx;
              x += d.sign *
                  0.1 *
                  bell(d, 0.2) *
                  smooth((hang - p.dy + 0.5) / 0.6);
            }
            return x;
          },
          (y) {
            final cloth = c.isEven
                ? const C(0xffd2364a)
                : mix(const C(0xff8a1826), const C(0xff2a060c), k[0]);
            return mix(cloth, shadow, 0.45 * (1 - y.clamp(0.0, 1.0)));
          },
        );

    return vbands([for (var c = 0; c < 9; c++) fold(c)], rows: 6);
  },
  knobs: const [Knob('Depth', 0.7), Knob('Sway', 0.6)],
);

final GalleryEntry _banner = animated(
  'Banner',
  'Five stripes with crisp edges. One wave lifts every row, and the same '
      'wave shades the colors, so the cloth looks lit.',
  (t, k) {
    const stripes = [
      C(0xffe63946),
      C(0xfff4a261),
      C(0xffffe08a),
      C(0xff2a9d8f),
      C(0xff264653),
    ];
    // The cloth is held at the left and moves more the further out it is.
    double free(double x) => (x - 0.1).clamp(0.0, 1.0);
    double lift(double x) => k[0] * 0.06 * math.sin(x * 9 - t * 2.2) * free(x);
    Color cloth(int i, double x) {
      final slope = math.cos(x * 9 - t * 2.2) * free(x) * k[0];
      return slope > 0
          ? mix(stripes[i], white, slope * 0.25)
          : mix(stripes[i], black, -slope * 0.35);
    }

    double edge(int i) => 0.2 + i * 0.12;

    return bands(
      [
        Edge((x) => edge(0) + lift(x), (x) => cloth(0, x)),
        for (var i = 1; i < 5; i++)
          ...hard(
            (x) => edge(i) + lift(x),
            (x) => cloth(i - 1, x),
            (x) => cloth(i, x),
          ),
        Edge((x) => edge(5) + lift(x), (x) => cloth(4, x)),
      ],
      cols: 13,
      from: 0.1,
      to: 0.92,
      bg: const C(0xffcfe8ff),
    );
  },
  knobs: const [Knob('Wind', 0.8)],
);

final GalleryEntry _papercut = still(
  'Papercut',
  'Wobbly rings in threes: each sheet of paper ends on a crisp edge and '
      'drops a shadow on the sheet below.',
  tessellation: 6,
  (k) {
    const paper = [
      C(0xffffe08a),
      C(0xffff9a5a),
      C(0xffe0507a),
      C(0xff8a2a8a),
      C(0xff3a1a6a),
    ];
    const sizes = [0.16, 0.3, 0.46, 0.66];
    double rim(int i, double a) =>
        sizes[i] *
        (1 +
            k[0] *
                (0.12 * math.sin(3 * a + i * 1.3) +
                    0.06 * math.sin(5 * a + i * 2.1)));

    return polar(
      segments: 12,
      rings: 14,
      bg: paper.last,
      center: (_) => const Offset(0.5, 0.5),
      radius: (ring, a) {
        if (ring == 0) return 0;
        if (ring == 13) return 1.2;
        return rim((ring - 1) ~/ 3, a) -
            const [0.05, 0.004, 0.0][(ring - 1) % 3];
      },
      color: (ring, _, __) {
        if (ring == 0) return paper.first;
        if (ring == 13) return paper.last;
        final sheet = (ring - 1) ~/ 3;
        return switch ((ring - 1) % 3) {
          0 => paper[sheet],
          1 => mix(paper[sheet], const C(0xff1a0a2a), k[1] * 0.55),
          _ => paper[sheet + 1],
        };
      },
    );
  },
  knobs: const [Knob('Wobble', 0.8), Knob('Shadow', 0.8)],
);

final GalleryEntry _sunburst = animated(
  'Sunburst',
  'Rays with crisp sides: every boundary between two rays is two columns a '
      'hair apart. The whole fan turns.',
  tessellation: 4,
  (t, k) {
    const rays = 16;
    const step = math.pi / 12;
    const sun = C(0xfffff3c9);
    // Two rays make one repeat, so the fan can turn forever.
    final drift = (t * (0.03 + k[0] * 0.15)) % (step * 2);
    final us = <double>[
      for (var i = 0; i < rays; i++) ...[
        i / rays + (i == 0 ? 0 : 0.0004),
        (i + 1) / rays - (i == rays - 1 ? 0 : 0.0004),
      ],
    ];

    return polar(
      segments: us.length - 1,
      us: us,
      rings: 4,
      start: math.pi - step * 2 + drift,
      sweep: step * rays,
      center: (_) => const Offset(0.5, 1),
      radius: (ring, _) => const [0.0, 0.15, 0.154, 1.6][ring],
      color: (ring, col, _) {
        if (ring < 2) return sun;
        final ray =
            (col ~/ 2).isEven ? const C(0xffffcf5a) : const C(0xfff0703a);
        return ring == 3 ? mix(ray, const C(0xff7a1a1a), 0.25) : ray;
      },
    );
  },
  knobs: const [Knob('Turn', 0.3)],
);

final GalleryEntry _lily = still(
  'Lily',
  'A big polar mesh in pale colors whose rings pinch six times on the way '
      'around, pushed off to one corner.',
  (k) {
    final spin = k[1] * tau / 6;
    double petal(double a) => math.cos(6 * (a - spin));

    return polar(
      segments: 12,
      rings: 6,
      bg: const C(0xffe9ecf2),
      center: (_) => const Offset(0.3, 0.72),
      radius: (ring, a) =>
          const [0.0, 0.07, 0.18, 0.42, 0.72, 1.5][ring] *
          (ring == 5 ? 1 : 1 + k[0] * 0.3 * (ring / 4) * petal(a)),
      color: (ring, _, a) {
        // 1 in the gap between two petals.
        final gap = 0.5 - 0.5 * petal(a);
        return switch (ring) {
          0 => const C(0xffdfe85a),
          1 => mix(const C(0xffcfe04a), const C(0xff9ac23a), gap),
          2 => const C(0xfff6fad2),
          3 => mix(white, const C(0xffe6ebf2), gap * 0.5),
          4 => mix(const C(0xfffbfcfe), const C(0xffc9d2e0), gap),
          _ => const C(0xffe9ecf2),
        };
      },
    );
  },
  knobs: const [Knob('Petals', 0.8), Knob('Turn', 0.2)],
);

final GalleryEntry _pinwheel = animated(
  'Pinwheel',
  'Twelve directions, dark and bright by turns, and each ring turned '
      'further than the last. Time turns them all.',
  (t, k) {
    const dark = C(0xff0a0a14);
    const blades = [
      C(0xff2a5bff),
      C(0xffffffff),
      C(0xffff3d3d),
      C(0xffffd23d),
      C(0xff3dd68a),
      C(0xffff7ad9),
    ];

    return polar(
      segments: 12,
      rings: 5,
      flow: true,
      bg: dark,
      center: (_) => const Offset(0.5, 0.5),
      twist: (ring) => t * 0.4 + ring * (0.1 + k[0] * 0.6),
      radius: (ring, _) => const [0.0, 0.08, 0.26, 0.52, 1.0][ring],
      color: (ring, s, _) {
        final blade = s.isEven ? dark : blades[s ~/ 2];
        return switch (ring) {
          0 => white,
          1 => mix(blade, white, 0.45),
          4 => mix(blade, dark, 0.35),
          _ => blade,
        };
      },
    );
  },
  knobs: const [Knob('Swirl', 0.45)],
);

final GalleryEntry _liquidMarble = animated(
  'Liquid Marble',
  'A 9x9 mesh. Two slow waves push the vertices around, and the colors are '
      'a rainbow looked up through a third.',
  tessellation: 6,
  (t, k) {
    const inks = [
      C(0xffb8f0d8),
      C(0xffc9b6ff),
      C(0xffff9ad5),
      C(0xffffe08a),
      C(0xffff9a6a),
      C(0xff7ad0ff),
    ];

    return grid(
      9,
      9,
      at: (c, r) {
        final x = c / 8;
        final y = r / 8;
        final dx = c > 0 && c < 8
            ? 0.05 * k[0] * math.sin(tau * (y * 1.3 + t * 0.05))
            : 0.0;
        final dy = r > 0 && r < 8
            ? 0.05 * k[0] * math.cos(tau * (x * 1.1 - t * 0.04))
            : 0.0;
        return (x * 1.1 - 0.05 + dx, y * 1.1 - 0.05 + dy);
      },
      color: (c, r) {
        final x = c / 8;
        final y = r / 8;
        final swirl = x * 1.1 +
            y * 0.5 +
            0.3 * math.sin(tau * (y * 1.2 + t * 0.03)) +
            0.25 * math.sin(tau * (x * 0.7 - y * 0.9) + t * 0.2);
        return loop(inks, swirl * (0.6 + k[1]));
      },
    );
  },
  knobs: const [Knob('Stir', 0.8), Knob('Veins', 0.3)],
);

final GalleryEntry _flow = animated(
  'Flow',
  'A 5x5 mesh colored along its diagonals. Every inner vertex rides its own '
      'small circle, so the bands never settle.',
  (t, k) {
    const colors = [
      C(0xff0a1a4a),
      C(0xff3d6bff),
      C(0xffa13dff),
      C(0xffff3d7a),
      C(0xffff7a3a),
      C(0xffffd66b),
    ];

    return grid(
      5,
      5,
      at: (c, r) => (
        c / 4 * 1.1 -
            0.05 +
            (c == 0 || c == 4
                ? 0
                : 0.09 * k[0] * math.sin(t * 0.7 + c * 1.3 + r * 0.7)),
        r / 4 * 1.1 -
            0.05 +
            (r == 0 || r == 4
                ? 0
                : 0.09 * k[0] * math.cos(t * 0.5 + c * 0.9 - r * 1.1)),
      ),
      color: (c, r) => ramp(colors, (c - r + 4) / 8),
    );
  },
  knobs: const [Knob('Drift', 0.9)],
);

final GalleryEntry _jelly = interactive(
  'Jelly',
  'A soft blob: the rim of a polar mesh gives way on the side the pointer '
      'presses and bulges everywhere else.',
  duration: const Duration(milliseconds: 800),
  curve: Curves.elasticOut,
  (p, k) {
    const home = Offset(0.5, 0.52);
    const bg = C(0xff1a0828);
    final size = k[0];

    var press = 0.0;
    var from = 0.0;
    var center = home;
    if (p != null) {
      final d = p - home;
      from = math.atan2(d.dy, d.dx);
      press = smooth(1 - (d.distance - size * 0.5) / 0.35);
      if (d.distance > 0.001) center = home - d / d.distance * (0.05 * press);
    }
    double rim(double a) =>
        size * (1 + 0.12 * press - 0.45 * press * bell(turn(a, from), 0.7));

    return polar(
      segments: 12,
      rings: 7,
      bg: bg,
      // The highlight sits up and to the left of the middle.
      center: (ring) =>
          ring == 0 ? center + const Offset(-0.25, -0.3) * size : center,
      radius: (ring, a) => switch (ring) {
        0 => 0,
        1 => rim(a) * 0.45,
        2 => rim(a) * 0.8,
        3 => rim(a),
        4 => rim(a) + 0.004,
        5 => rim(a) * 1.3,
        _ => 1.2,
      },
      color: (ring, _, __) => switch (ring) {
        0 => const C(0xffffe6f4),
        1 => const C(0xffff8ac4),
        2 => const C(0xffff4a9c),
        3 => const C(0xffd1126a),
        4 => mix(bg, const C(0xffff4a9c), 0.3),
        _ => bg,
      },
    );
  },
  knobs: const [Knob('Size', 0.26, min: 0.15, max: 0.36)],
);

final GalleryEntry _candle = animatedLayers(
  'Candle',
  'Three meshes: the glow on the wall, the candle, and a flame whose rings '
      'stretch upwards and lean on a little noise.',
  (t, k) {
    const wall = C(0xff0d0806);
    const wick = Offset(0.5, 0.6);
    final flicker = noise(t * 5, 1);
    final sway = (noise(t * 2.3, 2) - 0.5) * 0.06 * k[0];

    final glow = disc(
      wick - const Offset(0, 0.05),
      0.62 + 0.04 * flicker,
      const [C(0xff5a2a0c), C(0xff2a1206), wall, wall],
      bg: wall,
    );

    final body = grid(
      2,
      3,
      straight: true,
      at: (c, r) => (c == 0 ? 0.44 : 0.56, const [0.655, 0.76, 1.05][r]),
      color: (c, r) => const [
        C(0xffffe9c0), C(0xfffff6e0), //
        C(0xffd9c29a), C(0xfff0dfba), //
        C(0xff7a6548), C(0xffa08a66), //
      ][r * 2 + c],
    );

    final flame = polar(
      segments: 12,
      rings: 5,
      center: (ring) => wick + Offset(sway * ring / 4, -0.035 - ring * 0.006),
      radius: (ring, a) {
        final up = math.max(0, -math.sin(a));
        return const [0.0, 0.026, 0.046, 0.064, 0.095][ring] *
            (1 + (1.2 + 0.6 * flicker) * k[1] * math.pow(up, 1.6));
      },
      color: (ring, _, a) {
        // The foot of the flame burns blue.
        final down = math.max(0, math.sin(a)).toDouble();
        return switch (ring) {
          0 => const C(0xfffffbe0),
          1 => mix(const C(0xfffff0a8), const C(0xff5a7bff), down * 0.8),
          2 => mix(const C(0xffffb84a), const C(0xff3a5bff), down * 0.9),
          3 => fade(
              mix(const C(0xffff6a1a), const C(0xff2a3bd0), down),
              0.85,
            ),
          _ => const C(0x00ff6a1a),
        };
      },
    );

    return [glow, body, flame];
  },
  knobs: const [Knob('Draft', 0.6), Knob('Height', 0.7)],
);

final GalleryEntry _lavaLamp = animatedLayers(
  'Lava Lamp',
  'A warm backdrop and four round meshes with soft rims. Each bobs at its '
      'own pace and stretches when it moves fastest.',
  (t, k) {
    final backdrop = bands(
      [
        Edge.flat(-0.05, const C(0xff2a0a3a)),
        Edge.flat(0.5, const C(0xff6a1438)),
        Edge.flat(1.05, const C(0xffff6a1a)),
      ],
      cols: 2,
    );

    return [
      backdrop,
      for (var i = 0; i < 4; i++)
        () {
          final phase = t * (0.22 + i * 0.05) * (0.5 + k[0]) + i * 1.9;
          final speed = math.cos(phase).abs();
          final at = Offset(
            0.5 + (i - 1.5) * 0.17 + 0.03 * math.sin(t * 0.3 + i),
            0.5 + 0.34 * math.sin(phase),
          );
          final r = 0.09 + 0.03 * (i % 2);
          return polar(
            segments: 12,
            rings: 4,
            center: (_) => at,
            radius: (ring, a) =>
                r *
                const [0.0, 0.6, 1.0, 1.3][ring] *
                (1 + 0.3 * speed * math.sin(a).abs()),
            color: (ring, _, __) => const [
              C(0xffffd66b),
              C(0xffff9a2a),
              C(0xe6ff5a1a),
              C(0x00ff5a1a),
            ][ring],
          );
        }(),
    ];
  },
  knobs: const [Knob('Heat', 0.5)],
);

final GalleryEntry _equalizer = animated(
  'Equalizer',
  'Eight bars with crisp sides and tops. Each height follows its own noise.',
  tessellation: 2,
  (t, k) {
    const bars = 8;
    const last = bars * 4 + 1;
    const bg = C(0xff07060f);
    double top(int b) =>
        0.92 - 0.72 * math.pow(noise(t * (1.2 + k[0] * 2.4) + b * 7.3, b), 1.3);

    return grid(
      last + 1,
      5,
      straight: true,
      bg: bg,
      at: (c, r) {
        final b = math.min(math.max((c - 1) ~/ 4, 0), bars - 1);
        final left = 0.07 + b * 0.11;
        final x = c == 0
            ? -0.05
            : c == last
                ? 1.05
                : left + const [-0.003, 0.0, 0.08, 0.083][(c - 1) % 4];
        final y = top(b);
        return (
          x,
          switch (r) {
            0 => -0.05,
            1 => y - 0.004,
            2 => y,
            3 => (y + 1.05) / 2,
            _ => 1.05,
          },
        );
      },
      color: (c, r) {
        final slot = (c - 1) % 4;
        final inBar = c > 0 && c < last && (slot == 1 || slot == 2);
        if (!inBar || r < 2) return bg;
        return const [C(0xffff8ad0), C(0xff9a4bff), C(0xff3d6bff)][r - 2];
      },
    );
  },
  knobs: const [Knob('Tempo', 0.4)],
);

final GalleryEntry _glitch = animated(
  'Glitch',
  'Seven slices with crisp cuts between them. All sample the same soft '
      'picture; now and then one samples it from the side.',
  tessellation: 3,
  (t, k) {
    const slices = 7;

    Color picture(double x, double y) {
      final pink = bell(x - 0.38, 0.2) * bell(y - 0.45, 0.25);
      final cyan = bell(x - 0.66, 0.18) * bell(y - 0.6, 0.22);
      return mix(
        mix(const C(0xff0b0221), const C(0xffff2a6d), pink),
        const C(0xff05d9e8),
        cyan * 0.9,
      );
    }

    double shift(int s) {
      final tick = (t * 7).floor();
      return hash(tick, s) > 1 - 0.35 * k[0]
          ? (hash(tick, s + 20) - 0.5) * 0.5
          : 0.0;
    }

    double yOf(int r) {
      if (r == 0) return -0.05;
      if (r == slices * 2 - 1) return 1.05;
      final s = r ~/ 2;
      return r.isEven ? s / slices + 0.002 : (s + 1) / slices - 0.002;
    }

    return grid(
      7,
      slices * 2,
      straight: true,
      at: (c, r) => (c / 6 * 1.1 - 0.05, yOf(r)),
      color: (c, r) => picture(c / 6 + shift(r ~/ 2), yOf(r)),
    );
  },
  knobs: const [Knob('Damage', 0.6)],
);

final GalleryEntry _heartbeat = animated(
  'Heartbeat',
  'A closed mesh whose rows follow a heart curve at different sizes. Time '
      'drives the size in two quick beats.',
  (t, k) {
    const center = Offset(0.5, 0.47);
    const bg = C(0xff1a0510);
    const glow = C(0xffff2a5a);
    final phase = (t * (0.7 + k[0] * 0.8)) % 1;
    final beat = bell(phase - 0.12, 0.04) + 0.6 * bell(phase - 0.3, 0.045);
    final size = 0.0185 * (1 + 0.12 * beat);

    Offset heart(double u, double scale) {
      final a = u * tau;
      final s = math.sin(a);
      return center +
          Offset(
                16 * s * s * s,
                -(13 * math.cos(a) -
                    5 * math.cos(2 * a) -
                    2 * math.cos(3 * a) -
                    math.cos(4 * a)),
              ) *
              (size * scale);
    }

    return surface(
      cols: 17,
      rows: 6,
      closed: true,
      bg: bg,
      at: (row, u) => heart(
        u,
        const [0.0, 0.55, 1.0, 1.012, 1.25, 1.7][row] +
            (row >= 4 ? beat * 0.15 : 0),
      ),
      color: (row, _, __) => switch (row) {
        0 => const C(0xffffd6e0),
        1 => const C(0xffff5a7a),
        2 => const C(0xffe0103a),
        3 => fade(glow, 0.45 + 0.3 * beat),
        4 => fade(glow, 0.15),
        _ => const C(0x00ff2a5a),
      },
    );
  },
  knobs: const [Knob('Pulse', 0.5)],
);

final GalleryEntry _iris = interactiveLayers(
  'Iris',
  'An eye: the rings of a polar mesh each lean towards the pointer by a '
      'different amount, and the innermost one opens and closes.',
  (p, k) {
    const home = Offset(0.5, 0.5);
    const iris = 0.3;
    const lean = [1.0, 1.0, 1.0, 0.95, 0.88, 0.85, 0.6, 0.0];
    final gaze = p == null ? Offset.zero : (p - home) * 0.3;
    final far = p == null ? 0.4 : ((p - home).distance / 0.6).clamp(0.0, 1.0);
    final pupil = 0.07 + 0.07 * far * k[0];

    final eye = polar(
      segments: 16,
      rings: 8,
      bg: const C(0xffc9b9b0),
      center: (ring) => home + gaze * lean[ring],
      radius: (ring, _) => [
        0.0,
        pupil,
        pupil + 0.004,
        pupil + (iris - pupil) * 0.35,
        iris,
        iris + 0.025,
        iris + 0.08,
        1.2,
      ][ring],
      // Every other direction is a shade darker, like the fibers of an iris.
      color: (ring, s, _) => switch (ring) {
        0 || 1 => const C(0xff05060a),
        2 => mix(const C(0xffc9a04a), const C(0xff6a4a1a), s.isOdd ? 0.45 : 0),
        3 => mix(const C(0xff7ad0c0), const C(0xff3a9a9a), s.isOdd ? 0.5 : 0),
        4 => mix(const C(0xff2a6a8a), const C(0xff1a4a6a), s.isOdd ? 0.5 : 0),
        5 => const C(0xff14222e),
        6 => const C(0xfff4efe9),
        _ => const C(0xffc9b9b0),
      },
    );

    final glint = disc(
      home + gaze * 0.6 + const Offset(-0.08, -0.09),
      0.04,
      const [white, C(0xccffffff), C(0x00ffffff)],
    );

    return [eye, glint];
  },
  knobs: const [Knob('Dilation', 0.6)],
);

final GalleryEntry _vinyl = interactive(
  'Vinyl',
  'A record: rings in pairs make the label and the edge, and two wedges of '
      'sheen sit wherever the pointer puts them.',
  (p, k) {
    const home = Offset(0.5, 0.5);
    const bg = C(0xff2a2420);
    const vinyl = C(0xff0c0c0e);
    const label = C(0xffe0483a);
    final sheenAt =
        p == null ? -0.8 : math.atan2(p.dy - home.dy, p.dx - home.dx);
    double sheen(double a) =>
        math.max(
          bell(turn(a, sheenAt), 0.35),
          bell(turn(a, sheenAt + math.pi), 0.35),
        ) *
        k[0];

    return polar(
      segments: 16,
      rings: 10,
      bg: bg,
      center: (_) => home,
      radius: (ring, _) => const [
        0.0,
        0.012,
        0.016,
        0.13,
        0.134,
        0.22,
        0.32,
        0.44,
        0.444,
        1.0,
      ][ring],
      color: (ring, _, a) => switch (ring) {
        0 || 1 => bg,
        2 => label,
        3 => mix(label, black, 0.2),
        4 => mix(vinyl, const C(0xff7a7a86), sheen(a) * 0.8),
        5 => mix(vinyl, const C(0xff5a5a66), sheen(a) * 0.55),
        6 => mix(vinyl, const C(0xff8a8a96), sheen(a) * 0.9),
        7 => mix(vinyl, const C(0xff6a6a76), sheen(a) * 0.6),
        _ => bg,
      },
    );
  },
  knobs: const [Knob('Sheen', 1)],
);

final GalleryEntry _diamond = interactive(
  'Diamond',
  'A polar mesh with straight edges and linear colors, so it has facets. '
      'They catch the light on the side the pointer is.',
  (p, k) {
    const home = Offset(0.5, 0.5);
    const bg = C(0xff0a1020);
    const ice = [
      C(0xffe9f6ff),
      C(0xffa8d8ff),
      C(0xff5aa8e8),
      C(0xff2a6bb8),
      C(0xff0f3a7a),
    ];
    final lightAt =
        p == null ? -2.2 : math.atan2(p.dy - home.dy, p.dx - home.dx);

    return polar(
      segments: 8,
      rings: 6,
      round: false,
      smoothColors: false,
      bg: bg,
      center: (_) => home,
      // The middle ring sits half a facet round from the others.
      twist: (ring) => ring == 2 ? math.pi / 8 : 0,
      radius: (ring, _) => const [0.0, 0.17, 0.3, 0.42, 0.424, 1.2][ring],
      color: (ring, s, a) {
        if (ring >= 4) return bg;
        if (ring == 0) return mix(ice.first, white, 0.5);
        final glint = bell(turn(a, lightAt), 0.6);
        return mix(ice[(s * 3 + ring * 2) % 5], white, glint * 0.8 * k[0]);
      },
    );
  },
  knobs: const [Knob('Sparkle', 1)],
);

final GalleryEntry _colorWheel = still(
  'Color Wheel',
  'Twelve directions, one hue each, around a white middle. Try the color '
      'spaces on this one.',
  (k) {
    const bg = C(0xff16161a);
    Color hue(double a, double saturation) => HSVColor.fromAHSV(
          1,
          ((a + k[1] * tau) / tau * 360) % 360,
          saturation,
          1,
        ).toColor();
    final inner = 0.08 + k[0] * 0.24;

    return polar(
      segments: 12,
      rings: 5,
      bg: bg,
      center: (_) => const Offset(0.5, 0.5),
      radius: (ring, _) => [0.0, inner, 0.42, 0.424, 1.2][ring],
      color: (ring, _, a) => switch (ring) {
        0 => white,
        1 => hue(a, 0.45),
        2 => hue(a, 1),
        _ => bg,
      },
    );
  },
  knobs: const [Knob('Middle', 0.5), Knob('Turn', 0)],
);

final GalleryEntry _goldenCorner = still(
  'Golden Corner',
  'Six rings around the lower left corner, warm to cool.',
  (k) {
    const colors = [
      C(0xffffe14a),
      C(0xffff9a1a),
      C(0xffff3d6a),
      C(0xffc0128a),
      C(0xff5a2ad6),
      C(0xff2a4bff),
    ];

    return polar(
      segments: 8,
      rings: 6,
      bg: colors.last,
      center: (_) => const Offset(0.05, 1),
      radius: (ring, _) =>
          const [0.0, 0.25, 0.5, 0.78, 1.1, 1.7][ring] * (0.6 + k[0] * 0.8),
      color: (ring, _, __) => colors[ring],
    );
  },
  knobs: const [Knob('Reach', 0.5)],
);

final GalleryEntry _pillars = still(
  'Pillars',
  'Columns of light standing in the dark: a 7x4 mesh where every other '
      'column is pushed up.',
  (k) {
    const bg = C(0xff05030f);
    final tall = 0.62 - k[0] * 0.5;
    final low = tall + k[1] * 0.35;

    return grid(
      7,
      4,
      bg: bg,
      at: (c, r) {
        final x = c == 0 ? -0.05 : (c == 6 ? 1.05 : c / 6);
        final y = c.isOdd ? tall : low;
        return switch (r) {
          0 => (x, -0.05),
          1 => (x, y - 0.25),
          2 => (x, y + (1 - y) * 0.45),
          _ => (x, 1.05),
        };
      },
      color: (c, r) => const [
        bg,
        C(0xff24167a),
        C(0xff7a5cff),
        C(0xfff1ecff),
      ][r],
    );
  },
  knobs: const [Knob('Height', 0.5), Knob('Depth', 0.7)],
);

final GalleryEntry _sodium = still(
  'Sodium',
  'The edge of something very large: a polar mesh centered far outside the '
      'picture, brightest just before it ends.',
  (k) {
    const bg = C(0xff0c0b06);
    final size = 0.8 + k[0] * 0.5;

    return polar(
      segments: 16,
      rings: 6,
      bg: bg,
      center: (_) => const Offset(1.15, 1.25),
      radius: (ring, _) => size * const [0.0, 0.7, 0.93, 1.0, 1.12, 2.4][ring],
      color: (ring, _, __) => const [
        C(0xffd9cc8a),
        C(0xfff0e4a4),
        C(0xfffff4bc),
        C(0xff8a7f3c),
        C(0xff24210f),
        bg,
      ][ring],
    );
  },
  knobs: const [Knob('Size', 0.5)],
);
