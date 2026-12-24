// Examples taken out of the gallery: a later batch, from every catalog.

import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/gist_meshes.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:example/gallery/sun_scene.dart';
import 'package:mesh/mesh.dart';

final retiredEntries = <GalleryEntry>[
  _daybreak,
  _liftoff,
  _harborLights,
  _outrun,
  _anamorphic,
  _lightTrails,
  _longExposure,
  _seventies,
  _voiceOrb,
  _gloss,
  _comet,
  _aura,
  _steps,
  _blackHole,
  _veil,
  _pretty,
];

final GalleryEntry _daybreak = animated(
  'Daybreak',
  'Five skies drawn on the same 7x8 mesh, walked through with '
      'OMeshRect.lerp.',
  (t, k) {
    final n = daySkies.length;
    final u = ((k[0] + t * 0.06) % 1) * n;
    final i = u.floor() % n;
    // Rest on each sky for a moment before moving to the next.
    final held = smooth((u - u.floorToDouble() - 0.2) / 0.6);
    return OMeshRect.lerp(daySkies[i], daySkies[(i + 1) % n], held);
  },
  knobs: const [Knob('Time of day', 0.45)],
);

final GalleryEntry _liftoff = animated(
  'Liftoff',
  'A flame that climbs out of the mist. Most of the eleven columns crowd '
      'around it, which keeps it thin.',
  (t, k) {
    final cx = k[0];
    final glow = k[1];
    final phase = (t * 0.07 + 0.4) % 1;
    final tip = lerpD(0.5, 0.08, smooth(phase / 0.85));
    // Fades in on the pad and out at the top, so the loop has no jump.
    final on = smooth(phase / 0.05) * (1 - smooth((phase - 0.88) / 0.12));
    const w = 0.016;
    const skyTop = C(0xff14283a);
    const skyLow = C(0xff35566b);
    const cloud = C(0xffc9a797);
    const hot = C(0xfffff1dc);
    const flame = C(0xffff9a5c);
    const water = C(0xff22384a);
    const deep = C(0xff101c26);

    Color sky(double y) => mix(skyTop, skyLow, y / 0.56);
    Color beam(Color base, Color light, double x, double width, double by) =>
        mix(base, light, bell(x - cx, width) * by);

    final middle = (tip + 0.56) / 2;
    return bands(
      [
        Edge.flat(-0.05, skyTop),
        Edge((_) => tip - 0.07, (_) => sky(tip - 0.07)),
        Edge((_) => tip, (x) => beam(sky(tip), hot, x, w, on)),
        Edge(
          (_) => middle,
          (x) => beam(sky(middle), mix(hot, flame, 0.5), x, w * 1.3, on),
        ),
        Edge(
          (_) => 0.56,
          (x) => beam(
            beam(skyLow, cloud, x, 0.16, glow),
            mix(flame, hot, 0.3),
            x,
            w * 1.6,
            on,
          ),
        ),
        Edge(
          (_) => 0.62,
          (x) => beam(const C(0xff6f8492), cloud, x, 0.2, glow * 0.6),
        ),
        Edge((_) => 0.7, (x) => beam(water, hot, x, w * 1.5, on * 0.8)),
        Edge(
          (_) => 0.86,
          (x) => beam(mix(water, deep, 0.6), flame, x, w * 1.2, on * 0.5),
        ),
        Edge.flat(1.05, deep),
      ],
      xs: [
        -0.05,
        cx - 0.3,
        cx - 0.12,
        cx - w * 2.5,
        cx - w,
        cx,
        cx + w,
        cx + w * 2.5,
        cx + 0.12,
        cx + 0.3,
        1.05,
      ],
    );
  },
  knobs: const [Knob('Position', 0.5, min: 0.3, max: 0.7), Knob('Glow', 0.9)],
);

const _lamps = [
  (Offset(0.3, 0.2), 0.1),
  (Offset(0.56, 0.34), 0.08),
  (Offset(0.62, 0.52), 0.17),
  (Offset(0.4, 0.52), 0.07),
  (Offset(0.76, 0.6), 0.09),
  (Offset(0.18, 0.4), 0.06),
];

final GalleryEntry _harborLights = animatedLayers(
  'Harbor Lights',
  'A town of dark reds on dark water, then one small round mesh per lamp on '
      'top. Each lamp flickers on its own noise.',
  (t, k) {
    const water = C(0xff232f3a);
    const deep = C(0xff141c25);
    const land = C(0xff4a1010);
    const brick = C(0xff7a1c14);
    const shadow = C(0xff2a0a0a);
    const lamp = C(0xffffd27a);

    final town = grid(
      5,
      5,
      bg: deep,
      at: (c, r) => (
        c / 4 * 1.1 -
            0.05 +
            (c > 0 && c < 4 ? (hash(5, r * 5 + c) - 0.5) * 0.1 : 0),
        r / 4 * 1.1 -
            0.05 +
            (r > 0 && r < 4 ? (hash(6, r * 5 + c) - 0.5) * 0.1 : 0),
      ),
      color: (c, r) => const [
        land, brick, land, shadow, water, //
        brick, land, brick, land, water, //
        deep, land, brick, brick, land, //
        water, deep, land, brick, deep, //
        water, water, deep, deep, water, //
      ][r * 5 + c],
    );

    return [
      town,
      for (final (i, (at, size)) in _lamps.indexed)
        () {
          final flicker = 0.55 + 0.45 * noise(t * 2.4 + i * 13.7, i);
          final glow = fade(lamp, flicker * k[0]);
          return disc(at, size, [
            glow,
            fade(const C(0xffffa23a), flicker * k[0] * 0.55),
            const C(0x00ff7a1a),
          ]);
        }(),
      // What the two brightest lamps leave on the water.
      disc(
        const Offset(0.3, 0.84),
        0.14,
        [fade(const C(0xffc9772b), 0.4 * k[0]), const C(0x00c9772b)],
        squash: 0.45,
      ),
      disc(
        const Offset(0.84, 0.82),
        0.1,
        [fade(const C(0xffc9772b), 0.3 * k[0]), const C(0x00c9772b)],
        squash: 0.45,
      ),
    ];
  },
  knobs: const [Knob('Glow', 1)],
);

final GalleryEntry _outrun = animatedLayers(
  'Outrun',
  'Three meshes stacked: a sky, a round sun, and see-through rows whose '
      'opaque bars cut the sun into slices.',
  (t, k) {
    const hz = 0.66;
    const center = Offset(0.5, 0.4);
    final radius = 0.2 + k[0] * 0.12;
    const stops = [C(0xff12052e), C(0xff3a0f5c), C(0xff8a1a6a), C(0xffff5a7a)];
    Color sky(double y) => ramp(stops, y / hz);
    const clear = C(0x0012052e);
    const floor = C(0xff1a0633);

    final backdrop = bands(
      [
        for (var i = 0; i < stops.length; i++)
          Edge.flat(i == 0 ? -0.05 : hz * i / (stops.length - 1), stops[i]),
        Edge.flat(1.05, stops.last),
      ],
      cols: 2,
      smoothColors: false,
    );

    final sun = polar(
      segments: 12,
      rings: 4,
      center: (_) => center,
      radius: (ring, _) => [0.0, radius * 0.6, radius, radius + 0.004][ring],
      color: (ring, _, angle) {
        if (ring == 3) return const C(0x00ff2a8a);
        final y = [0.0, 0.6, 1.0][ring] * math.sin(angle);
        return ramp(
          const [C(0xffffe85a), C(0xffff9a2a), C(0xffff2a8a)],
          (y + 1) / 2,
        );
      },
    );

    // The bars slide down the sun, growing as they go.
    const bars = 5;
    final slide = (t * 0.25) % 1;
    final lines = (t * 0.5) % 1;
    final front = bands(
      [
        Edge.flat(-0.05, clear),
        for (var b = 0; b < bars; b++)
          ...() {
            final at = (b + slide) / bars;
            // Bars that reach the horizon stack up against it.
            final limit = hz - 0.08 + b * 0.014;
            final y = math.min(
              center.dy - radius * 0.15 + at * radius * 1.3,
              limit,
            );
            final end = math.min(y + 0.006 + at * 0.045, limit + 0.004);
            return [
              ...hard((_) => y, (_) => clear, (_) => sky(y)),
              ...hard((_) => end + 0.004, (_) => sky(end), (_) => clear),
            ];
          }(),
        ...hard((_) => hz, (_) => clear, (_) => const C(0xffff8ae0)),
        Edge.flat(hz + 0.012, floor),
        for (var i = 0; i < 4; i++)
          ...() {
            final at = (i + lines) / 4;
            final y = math.max(
              hz + (1 - hz) * at * at * 1.1,
              hz + 0.03 + i * 0.016,
            );
            return [
              Edge.flat(y - 0.005, floor),
              Edge.flat(y, mix(floor, const C(0xffd04aff), 0.4 + at * 0.6)),
              Edge.flat(y + 0.006, floor),
            ];
          }(),
        Edge.flat(1.12, floor),
      ],
      cols: 2,
    );

    return [backdrop, sun, front];
  },
  knobs: const [Knob('Sun size', 0.5)],
);

final GalleryEntry _anamorphic = still(
  'Anamorphic',
  'A 7x7 mesh gathered on one point. Only its middle row and middle column '
      'are bright, which makes the cross.',
  (k) {
    const cx = 0.5;
    const cy = 0.46;
    const bg = C(0xff160303);
    final reach = 0.2 + k[0] * 0.28;
    final bloom = 0.5 + k[1] * 0.5;
    final xs = [-0.05, cx - reach, cx - 0.05, cx, cx + 0.05, cx + reach, 1.05];
    const ys = [-0.05, cy - 0.2, cy - 0.03, cy, cy + 0.03, cy + 0.2, 1.05];

    return grid(
      7,
      7,
      straight: true,
      bg: bg,
      at: (c, r) => (xs[c], ys[r]),
      color: (c, r) {
        final dc = (c - 3).abs();
        final dr = (r - 3).abs();
        if (dr == 0) {
          return const [
            white,
            C(0xffffe9a0),
            C(0xffff7a2a),
            C(0xffa01808),
          ][dc];
        }
        if (dc == 0) {
          return const [
            white,
            C(0xffffd27a),
            C(0xffc9401a),
            C(0xff4a0a04),
          ][dr];
        }
        if (dc == 1 && dr == 1) return mix(bg, const C(0xffff9a3a), bloom);
        if (dr == 1) {
          return mix(bg, const C(0xffa0280c), dc == 2 ? 0.6 * bloom : 0.3);
        }
        if (dc == 1) {
          return mix(bg, const C(0xff8a1c08), dr == 2 ? 0.45 * bloom : 0.2);
        }
        return mix(bg, const C(0xff3a0806), dc == 2 && dr == 2 ? bloom : 0.3);
      },
    );
  },
  knobs: const [Knob('Streak', 0.6), Knob('Bloom', 0.7)],
);

final GalleryEntry _lightTrails = animated(
  'Light Trails',
  'Slanted rows whose brightness depends on the position along the row '
      'minus time, so the streaks run.',
  tessellation: 3,
  (t, k) {
    const bg = C(0xff050308);
    final slope = -(0.2 + k[0] * 0.6);

    Edge row(double b, Color Function(double x) color) =>
        Edge((x) => b + slope * (x - 0.5), color);
    Color dark(double _) => bg;
    Color Function(double) streak(
      Color color,
      double speed,
      double phase,
      double tail,
    ) =>
        (x) {
          // How far ahead of the head this point is, on a looping track.
          final s = ((x * 0.8 - t * speed + phase + 0.5) % 1) - 0.5;
          final lit =
              s <= 0 ? math.exp(s / tail) : (1 - s / 0.07).clamp(0.0, 1.0);
          return mix(bg, color, lit);
        };

    return bands(
      [
        row(-0.9, dark),
        row(0.12, dark),
        row(0.2, streak(const C(0xffff2a2a), 0.22, 0.1, 0.22)),
        row(0.28, dark),
        row(0.42, dark),
        row(0.46, streak(const C(0xfffff0d0), 0.36, 0.6, 0.3)),
        row(0.5, dark),
        row(0.64, dark),
        row(0.76, streak(const C(0xff3a7bff), 0.15, 0.35, 0.35)),
        row(0.88, dark),
        row(1.9, dark),
      ],
      cols: 21,
      bg: bg,
    );
  },
  knobs: const [Knob('Slant', 0.5)],
);

final GalleryEntry _longExposure = still(
  'Long Exposure',
  'Thirteen level rows of sunset colors, packed close. Each one drifts '
      'lighter and darker along its length.',
  (k) {
    const colors = [
      C(0xff241836),
      C(0xff5a2a4a),
      C(0xffc0503a),
      C(0xffffb060),
      C(0xff3a1a2a),
      C(0xffff8a4a),
      C(0xffffd9a0),
      C(0xff7a2a3a),
      C(0xff1a0f1f),
      C(0xffff7040),
      C(0xff401828),
      C(0xffa03a30),
      C(0xff150c16),
    ];
    const ys = [
      -0.05,
      0.1,
      0.2,
      0.27,
      0.33,
      0.42,
      0.47,
      0.55,
      0.62,
      0.7,
      0.78,
      0.88,
      1.05,
    ];
    final tilt = (k[1] - 0.5) * 0.3;

    return bands(
      [
        for (var i = 0; i < colors.length; i++)
          Edge(
            (x) => ys[i] + tilt * (x - 0.5),
            (x) => mix(
              colors[i],
              i.isEven ? black : white,
              k[0] * 0.35 * noise(x * 3 + i * 7.1, i),
            ),
          ),
      ],
      cols: 6,
    );
  },
  knobs: const [Knob('Smear', 0.7), Knob('Tilt', 0.5)],
);

final GalleryEntry _seventies = still(
  'Seventies',
  'A quarter of a polar mesh, centered on a corner. Rings in pairs a hair '
      'apart give five flat stripes.',
  tessellation: 8,
  (k) {
    const cream = C(0xfff3e6cc);
    const stripes = [
      C(0xffe63922),
      C(0xfff08a1d),
      C(0xfff6c443),
      C(0xff2a8a7a),
      C(0xff1d4a5a),
    ];
    final inner = 0.25 + k[0] * 0.3;
    final w = 0.06 + k[1] * 0.06;

    return polar(
      segments: 4,
      rings: 14,
      bg: cream,
      start: -math.pi / 2,
      sweep: math.pi / 2,
      center: (_) => const Offset(-0.02, 1.02),
      radius: (ring, _) {
        if (ring == 0) return 0;
        if (ring == 1) return inner - 0.004;
        if (ring == 12) return inner + 5 * w;
        if (ring == 13) return 1.8;
        final stripe = (ring - 2) ~/ 2;
        return ring.isEven
            ? inner + stripe * w
            : inner + (stripe + 1) * w - 0.004;
      },
      color: (ring, _, __) =>
          ring < 2 || ring > 11 ? cream : stripes[(ring - 2) ~/ 2],
    );
  },
  knobs: const [Knob('Radius', 0.5), Knob('Thickness', 0.5)],
);

final GalleryEntry _voiceOrb = animated(
  'Voice Orb',
  'A polar mesh whose rim is three waves added together, each running '
      'around at its own speed.',
  (t, k) {
    const bg = C(0xff05060d);
    const colors = [
      C(0xff3dd6ff),
      C(0xff7a5bff),
      C(0xffff4ad0),
      C(0xff3d7bff),
    ];
    double rim(double a) =>
        0.24 *
        (1 +
            k[0] *
                (0.08 * math.sin(3 * a + t * 1.7) +
                    0.06 * math.sin(5 * a - t * 2.3) +
                    0.035 * math.sin(7 * a + t * 3.1)));

    return polar(
      segments: 16,
      rings: 6,
      bg: bg,
      center: (_) => const Offset(0.5, 0.5),
      radius: (ring, a) => rim(a) * const [0.0, 0.5, 0.85, 1.0, 1.3, 4.0][ring],
      color: (ring, _, a) {
        final hue = loop(colors, a / tau + t * 0.1);
        final other = loop(colors, a / tau - t * 0.07 + 0.3);
        return switch (ring) {
          0 => const C(0xffeaf6ff),
          1 => mix(hue, white, 0.25),
          2 => other,
          3 => hue,
          4 => mix(bg, hue, 0.3),
          _ => bg,
        };
      },
    );
  },
  knobs: const [Knob('Voice', 1)],
);

final GalleryEntry _gloss = interactive(
  'Gloss',
  'A dark tube across black: its rows all share one curve. One of them is '
      'the highlight, and the pointer slides it across the tube.',
  (p, k) {
    const navy = C(0xff050a20);
    double spine(double x) => 0.52 - 0.24 * math.sin((x - 0.2) * 3);
    final w = 0.1 + k[0] * 0.12;
    // Where across the tube the highlight sits: -1 is its top, 1 its bottom.
    final shine =
        p == null ? -0.4 : ((p.dy - spine(p.dx)) / w).clamp(-0.75, 0.6);
    Edge at(double across, Color color) =>
        Edge((x) => spine(x) + across * w, (_) => color);

    return bands(
      [
        Edge.flat(-0.6, black),
        ...hard((x) => spine(x) - w, (_) => black, (_) => navy),
        at(shine - 0.2, const C(0xff0a1a5a)),
        at(shine, const C(0xffd6e8ff)),
        at(shine + 0.2, const C(0xff1a4bff)),
        at((shine + 1.12) / 2, const C(0xff081440)),
        at(0.93, const C(0xff3d7bff)),
        ...hard((x) => spine(x) + w, (_) => const C(0xff16307a), (_) => black),
        Edge.flat(1.6, black),
      ],
      cols: 9,
      bg: black,
    );
  },
  knobs: const [Knob('Thickness', 0.5)],
);

double _swing(double t) => 0.5 - 0.5 * math.cos(t * 0.9);

final GalleryEntry _comet = animated(
  'Comet',
  'Two playground meshes that differ by a few vertices, looped with '
      'OMeshRect.lerp.',
  (t, _) => OMeshRect.lerp(gistComet1, gistComet2, _swing(t)),
);

final GalleryEntry _aura = still(
  'Aura',
  'Nine vertices on a pale ground; the middle one carries the color and '
      'sits off-center.',
  (k) => grid(
    3,
    3,
    at: (c, r) => c == 1 && r == 1
        ? (0.25 + k[0] * 0.5, 0.3 + k[1] * 0.4)
        : (c / 2 * 1.1 - 0.05, r / 2 * 1.1 - 0.05),
    color: (c, r) => const [
      C(0xfff6f2ff), C(0xffefe6ff), C(0xfffdf2f6), //
      C(0xffe6ddff), C(0xffa98bff), C(0xffffd6ea), //
      C(0xfff2f0ff), C(0xffffe6f0), C(0xfffff6f0), //
    ][r * 3 + c],
  ),
  knobs: const [Knob('Across', 0.42), Knob('Down', 0.55)],
);

final GalleryEntry _steps = still(
  'Steps',
  'Parallel edges, each a pair of rows a hair apart: every step starts '
      'bright right where the last one ended dark.',
  (k) {
    final slope = 0.1 + k[0] * 0.5;
    const lit = C(0xffffd9a0);
    final dark = mix(const C(0xffe07a3a), const C(0xff5a1c12), k[1]);
    double edge(int i, double x) => -0.2 + i * 0.2 + slope * (x - 0.5);

    return bands(
      [
        Edge((x) => edge(0, x) - 0.3, (_) => dark),
        for (var i = 0; i < 8; i++)
          ...hard((x) => edge(i, x), (_) => dark, (_) => lit),
        Edge((x) => edge(7, x) + 0.3, (_) => dark),
      ],
      cols: 3,
    );
  },
  knobs: const [Knob('Slope', 0.5), Knob('Contrast', 0.8)],
);

final GalleryEntry _blackHole = animatedLayers(
  'Black Hole',
  'A round mesh for the shadow and the light bent over it, and a flattened '
      'half ring in front for the disc.',
  (t, k) {
    const center = Offset(0.5, 0.48);
    const hot = C(0xfffff2d0);
    const amber = C(0xffffb04a);
    final glow = k[1];

    final lensed = polar(
      segments: 16,
      rings: 6,
      bg: black,
      center: (_) => center,
      radius: (ring, _) => const [0.0, 0.15, 0.154, 0.2, 0.31, 0.55][ring],
      color: (ring, _, a) {
        // The far side of the disc shows as an arch over the top.
        final up = smooth((-math.sin(a) + 0.3) / 1.3);
        return switch (ring) {
          0 || 1 => black,
          2 => hot,
          3 => mix(fade(const C(0xff7a2a08), 0.6), amber, up * glow),
          4 => fade(const C(0xffa03a0a), 0.1 + 0.6 * up * glow),
          _ => const C(0x00a03a0a),
        };
      },
    );

    final disc = polar(
      segments: 12,
      rings: 5,
      sweep: math.pi,
      squash: 0.12 + k[0] * 0.3,
      center: (_) => center,
      radius: (ring, _) => const [0.16, 0.2, 0.32, 0.5, 0.64][ring],
      color: (ring, _, a) {
        // The side that turns towards us is brighter, and the gas is uneven.
        final doppler = 0.55 + 0.45 * math.cos(a - math.pi);
        final gas = 0.7 + 0.3 * noise(a * 3 + t * 1.2, 2);
        final by = doppler * gas * glow;
        return switch (ring) {
          0 => const C(0x00fff0c0),
          1 => fade(hot, by),
          2 => fade(amber, by),
          3 => fade(const C(0xffc0400a), by * 0.8),
          _ => const C(0x00c0400a),
        };
      },
    );

    return [lensed, disc];
  },
  knobs: const [Knob('Tilt', 0.35), Knob('Glow', 1)],
);

final GalleryEntry _veil = still(
  'Veil',
  'Light falling across black from one side: slanted rows, each darker and '
      'warmer than the one before.',
  (k) {
    final tilt = (k[0] - 0.5) * 1.4;
    final reach = 0.6 + k[1] * 0.8;
    Edge row(double d, Color color) => Edge(
          (x) => d * reach + tilt * (x - 0.5) + 0.04 * math.sin(x * 4 + d * 5),
          (_) => color,
        );

    return bands(
      [
        row(-2.5, const C(0xfff6e4d8)),
        row(-0.1, const C(0xffecc9b4)),
        row(0.18, const C(0xffc9826a)),
        row(0.42, const C(0xff6a2418)),
        row(0.68, const C(0xff1a0605)),
        row(0.95, black),
        row(4, black),
      ],
      bg: black,
    );
  },
  knobs: const [Knob('Tilt', 0.7), Knob('Reach', 0.5)],
);

final GalleryEntry _pretty = still(
  'Pretty',
  'Made by hand on the playground: only the corners and six inner '
      'vertices have a color.',
  (_) => gistPretty,
);
