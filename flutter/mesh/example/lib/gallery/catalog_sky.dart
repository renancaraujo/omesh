import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';

/// Skies, weather and landscapes.
final skyEntries = <GalleryEntry>[
  _launchHaze,
  _limb,
  _godRays,
  _aurora,
  _milkyWay,
  _thunder,
  _ridges,
];

final GalleryEntry _launchHaze = still(
  'Launch Haze',
  'Seven level rows. The glow and its reflection are colors that swell '
      'towards the middle of a row.',
  (k) {
    final cx = k[0];
    Color lit(Color base, Color glow, double x, double width) =>
        mix(base, glow, bell(x - cx, width) * k[1]);

    return bands(
      [
        Edge.flat(-0.05, const C(0xff7a4a22)),
        Edge(
          (_) => 0.24,
          (x) => lit(const C(0xffb5672b), const C(0xffe6a24e), x, 0.3),
        ),
        Edge(
          (_) => 0.5,
          (x) => lit(const C(0xffc97a30), const C(0xffffe6a8), x, 0.15),
        ),
        Edge(
          (_) => 0.585,
          (x) => lit(const C(0xff3a2412), const C(0xff8a5424), x, 0.2),
        ),
        Edge(
          (_) => 0.68,
          (x) => lit(const C(0xff2e1c10), const C(0xff5a3618), x, 0.2),
        ),
        Edge(
          (_) => 0.8,
          (x) => lit(const C(0xff8a5422), const C(0xfff2bc66), x, 0.09),
        ),
        Edge(
          (_) => 1.05,
          (x) => lit(const C(0xff3a2412), const C(0xff8a5a26), x, 0.1),
        ),
      ],
      cols: 11,
    );
  },
  knobs: const [Knob('Position', 0.5, min: 0.2, max: 0.8), Knob('Glow', 0.95)],
);

final GalleryEntry _limb = still(
  'Limb',
  'The edge of a planet: a bright row and a dark row a hair apart, both '
      'following the same arc.',
  (k) {
    final top = 0.18 + k[1] * 0.4;
    double arc(double x) => top + k[0] * 1.6 * (x - 0.5) * (x - 0.5);
    double warm(double x) => bell(x - 0.5, 0.2);

    return bands(
      [
        Edge.flat(-0.25, black),
        Edge((x) => arc(x) - 0.3, (_) => const C(0xff02040a)),
        Edge(
          (x) => arc(x) - 0.07,
          (x) => mix(
            const C(0xff02040a),
            mix(const C(0xff1746a8), const C(0xff8a5a2a), warm(x)),
            k[2] * 0.8,
          ),
        ),
        ...hard(
          arc,
          (x) => mix(const C(0xff7cc0ff), const C(0xffffeab8), warm(x)),
          (_) => const C(0xff0b1a33),
        ),
        Edge((x) => arc(x) + 0.14, (_) => const C(0xff050b18)),
        Edge.flat(1.3, const C(0xff010205)),
      ],
      cols: 9,
      bg: black,
    );
  },
  knobs: const [Knob('Curve', 0.5), Knob('Height', 0.4), Knob('Glow', 0.8)],
  aspect: 16 / 9,
);

final GalleryEntry _godRays = animated(
  'God Rays',
  'A polar mesh that only covers a quarter turn. Every other direction is '
      'a beam, each on its own slow pulse.',
  (t, k) {
    const bg = C(0xff06163a);
    double beam(int s) =>
        s.isOdd ? 0.1 : 0.3 + 0.7 * noise(t * 0.35 + s * 3.1, s);
    Color light(int s) => mix(const C(0xffcfe6ff), const C(0xffffc27a), s / 14);

    return polar(
      segments: 14,
      rings: 4,
      start: 0.1,
      sweep: 1.4,
      bg: bg,
      center: (_) => const Offset(-0.08, -0.1),
      radius: (ring, _) => const [0.0, 0.4, 1.0, 2.0][ring],
      color: (ring, s, _) => switch (ring) {
        0 => const C(0xfff4faff),
        1 => mix(bg, light(s), beam(s) * k[0]),
        2 => mix(bg, light(s), beam(s) * k[0] * 0.55),
        _ => bg,
      },
    );
  },
  knobs: const [Knob('Brightness', 0.9)],
);

final GalleryEntry _aurora = animated(
  'Aurora',
  'Curtains with a crisp lower hem. The brightness is noise that travels '
      'across the columns.',
  (t, k) {
    const sky = C(0xff030816);
    double hem(double x) =>
        0.66 +
        0.07 * math.sin(x * 5 + t * 0.3) +
        0.04 * math.sin(x * 11 - t * 0.5);
    double top(double x) => hem(x) - (0.36 + 0.14 * noise(x * 2 + t * 0.2, 3));
    double lit(double x) => (0.3 + 0.7 * noise(x * 4 - t * 0.45, 7)) * k[0];

    return bands(
      [
        Edge.flat(-0.25, sky),
        Edge(top, (x) => mix(sky, const C(0xff5a2cff), lit(x) * 0.45)),
        Edge(
          (x) => lerpD(top(x), hem(x), 0.6),
          (x) => mix(sky, const C(0xff23e6a0), lit(x) * 0.8),
        ),
        ...hard(
          hem,
          (x) => mix(sky, const C(0xffb8ffd9), lit(x)),
          (x) => mix(sky, const C(0xff0c3a3a), lit(x) * 0.5),
        ),
        Edge((x) => hem(x) + 0.12, (_) => sky),
        Edge.flat(1.05, const C(0xff04100f)),
      ],
      cols: 13,
      bg: sky,
    );
  },
  knobs: const [Knob('Brightness', 1)],
);

final GalleryEntry _milkyWay = still(
  'Milky Way',
  'Eleven slanted rows: haze, a bright core, and a dark lane through the '
      'middle of it.',
  (k) {
    final slope = -(0.3 + k[0] * 0.9);
    const sky = C(0xff05060f);
    const haze = C(0xff1c2050);
    const glow = C(0xff6a5a9a);

    Edge row(double d, Color Function(double x) color) => Edge(
          (x) => 0.5 + slope * (x - 0.5) + d * (1 + k[1] * bell(x - 0.5, 0.22)),
          color,
        );
    Color bright(double x) =>
        mix(const C(0xffa89ad0), const C(0xfff3e2c0), bell(x - 0.5, 0.25));

    return bands(
      [
        row(-0.6, (_) => sky),
        row(-0.3, (_) => sky),
        row(-0.15, (_) => haze),
        row(-0.075, (_) => glow),
        row(-0.03, bright),
        row(0, (_) => const C(0xff2a1c30)),
        row(0.03, bright),
        row(0.075, (_) => glow),
        row(0.15, (_) => haze),
        row(0.3, (_) => sky),
        row(0.6, (_) => sky),
      ],
      cols: 9,
      bg: sky,
    );
  },
  knobs: const [Knob('Tilt', 0.45), Knob('Bulge', 0.6)],
);

final GalleryEntry _thunder = animated(
  'Thunder',
  'Storm clouds in six soft rows. Every few seconds a flash runs through '
      'their colors and decays.',
  (t, k) {
    final phase = t % 6;
    double spike(double at) => phase < at ? 0 : math.exp(-(phase - at) * 7);
    final first = spike(1.2) + 0.6 * spike(1.38);
    final second = spike(4.1) + 0.8 * spike(4.22) + 0.4 * spike(4.5);

    Color lit(Color cloud, double x, double weight) => mix(
          cloud,
          const C(0xffe6ecff),
          (first * bell(x - 0.3, 0.3) + second * bell(x - 0.72, 0.28)) *
              weight *
              k[0],
        );
    double roll(double x, double f, double p) =>
        0.06 * math.sin(x * f + p + t * 0.12);

    return bands(
      [
        Edge((_) => -0.05, (x) => lit(const C(0xff222c40), x, 0.4)),
        Edge(
          (x) => 0.2 + roll(x, 7, 0),
          (x) => lit(const C(0xff46526c), x, 1),
        ),
        Edge(
          (x) => 0.36 + roll(x, 5, 2),
          (x) => lit(const C(0xff0e1420), x, 0.45),
        ),
        Edge(
          (x) => 0.55 + roll(x, 9, 4),
          (x) => lit(const C(0xff3a4660), x, 1),
        ),
        Edge(
          (x) => 0.72 + roll(x, 6, 1),
          (x) => lit(const C(0xff0b101a), x, 0.4),
        ),
        Edge.flat(1.05, const C(0xff05070c)),
      ],
      cols: 9,
    );
  },
  knobs: const [Knob('Flash', 1)],
);

final GalleryEntry _ridges = interactive(
  'Ridges',
  'Four ridges, each a pair of rows that nearly touch. The pointer slides '
      'the near ones further than the far ones.',
  (p, k) {
    final travel = p == null ? 0.0 : (p.dx - 0.5) * 3;
    final lift = p == null ? 0.0 : (p.dy - 0.5) * 0.06;
    const skyTop = C(0xffbfb6ff);
    const skyLow = C(0xffffe1ea);
    const near = C(0xff231d44);

    Color layer(int l) =>
        mix(mix(skyLow, const C(0xff8f82d6), 0.55), near, (l + 1) / 4);
    double crest(int l, double x) {
      final shift = travel * (l + 1) * 0.5;
      return 0.36 +
          lift * (l + 1) +
          l * 0.15 +
          k[0] *
              0.05 *
              (math.sin(x * 6.2 + l * 2.3 + shift) +
                  0.5 * math.sin(x * 11 + l * 1.7 + shift));
    }

    return bands(
      [
        Edge.flat(-0.05, skyTop),
        for (var l = 0; l < 4; l++)
          ...hard(
            (x) => crest(l, x),
            (_) => l == 0 ? skyLow : mix(layer(l - 1), skyLow, k[1] * 0.6),
            (_) => layer(l),
          ),
        Edge.flat(1.05, near),
      ],
      cols: 9,
      bg: near,
    );
  },
  knobs: const [Knob('Roughness', 0.8), Knob('Haze', 0.7)],
);
