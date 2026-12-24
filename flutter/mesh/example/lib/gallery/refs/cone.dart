import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

// The colour of the light at a brightness from 0 to 1: the black
// background, grey-blue, pale blue, white.
const _light = [
  C(0xff08090c),
  C(0xff1a1d25),
  C(0xff2b303d),
  C(0xff3d4659),
  C(0xff525e78),
  C(0xff6a7898),
  C(0xff8494b5),
  C(0xffa0b0cd),
  C(0xffbccada),
  C(0xffd8dfea),
  C(0xffeff2f7),
];

// Where the rows sit on each side of the axis, as distances from it at the
// right end. The first is a hair from the axis, so the axis row shows as a
// thin brighter line. Then one every 0.025 through the core and its soft
// edge, where the light changes fastest, and wider apart out in the haze.
// By the last one the light is down to the background.
const _rows = [
  0.006, 0.025, 0.05, 0.075, 0.1, 0.125, 0.15, 0.175, 0.2, 0.235, 0.28, //
  0.34, 0.42, 0.52, 0.65, 0.8, 1.0, 1.3,
];

// Faint hairlines in the bright shoulder of the cone, in pairs and on
// their own: distance from the axis at the right end, half-width, strength,
// and how far along the cone each one lights up and goes out again.
const List<({double a, double o, double off, double on, double w})> _streaks = [
  (o: -0.112, w: 0.003, a: 0.8, on: 0.35, off: 0.8),
  (o: -0.09, w: 0.004, a: 1.0, on: 0.12, off: 0.6),
  (o: -0.08, w: 0.003, a: 0.7, on: 0.5, off: 1.0),
  (o: -0.058, w: 0.003, a: 0.9, on: 0.2, off: 0.55),
  (o: 0.055, w: 0.003, a: 0.8, on: 0.4, off: 0.85),
  (o: 0.072, w: 0.004, a: 0.9, on: 0.15, off: 0.65),
  (o: 0.094, w: 0.003, a: 1.0, on: 0.45, off: 1.0),
  (o: 0.106, w: 0.003, a: 0.7, on: 0.2, off: 0.6),
];

final GalleryEntry coneEntry = stillLayers(
  'Pinpoint',
  'Rows that all leave one point and open to the right, each lit by how far '
      'it is from the hairline axis, so a white core falls off smoothly into '
      'grey-blue haze. A second mesh adds faint hairlines that come and go '
      'in the bright part of the cone.',
  (k) {
    const ax = 0.3;
    const cy = 0.53;
    // From the point to the right end of every row.
    const span = 1.05 - ax;
    final spread = 0.7 + k[0] * 0.8;
    final glow = k[1];

    // Every row is a straight line from the point. The mesh measures its
    // handles a hair either side of each end, so the line is not clamped.
    double rayY(double o, double x) => cy + o * spread * (x - ax) / span;
    // How far along the cone, from 0 at the point to 1 at the right end.
    double along(double x) => ((x - ax) / span).clamp(0.0, 1.0);

    // How bright the light is [o] from the axis. A white core over a wide
    // haze that builds up away from the point. The core makes up what the
    // haze has not built yet, so the axis is as bright at the point as at
    // the right edge. Low Glow narrows the core's soft edge and drops the
    // haze.
    final soft = 0.1 + 0.48 * glow;
    final cut = 0.13 + soft;
    final haze = 0.06 + 0.55 * glow;
    final hazeWidth = 0.18 + 0.45 * glow;
    final hazeEdge = 2.9 - 0.8 * glow;
    final build = 1.0 - 0.5 * glow;
    double brightness(double o, double x) {
      final a = along(x);
      final h = haze * math.pow(a, build);
      final core = bell(o, 0.072) * smooth((cut - o.abs()) / soft);
      // A little more haze above the axis than below it. The axis sits
      // below the middle, so at the top and bottom of the frame the two
      // come out about even.
      final w = hazeWidth * (o < 0 ? 1.1 : 1);
      return (0.93 + 0.05 * a - h) * core +
          h * math.exp(-math.pow(o.abs() / w, hazeEdge));
    }

    Edge row(double o, [double lift = 0]) => Edge(
          (x) => rayY(o, x),
          (x) => ramp(_light, brightness(o, x) + lift),
        );
    // Colours blend linearly between rows: the rows are dense enough to
    // draw the falloff themselves, and a smoothstep would leave a small
    // plateau at every one.
    final beam = bands(
      [
        for (final o in _rows.reversed) row(-o),
        // The axis, a little brighter than the core around it.
        row(0, 0.05),
        for (final o in _rows) row(o),
      ],
      xs: [
        for (final f in const [0.0, 0.03, 0.08, 0.16, 0.28, 0.45, 0.7, 1.0])
          ax + span * f,
      ],
      from: ax,
      bg: _light.first,
      smoothColors: false,
    );

    // Each hairline is a lit row between two clear rows of the same colour.
    // It shows only where the cone under it is bright, so none crosses the
    // dim haze. Along its length it lights up, wanders and goes out again.
    // Glow widens the bright part of the cone, and the hairlines with it.
    const lit = C(0xffeef3fb);
    final hairXs = [
      for (var c = 0; c < 10; c++) ax + span * c / 9,
    ];
    double hairAlpha(int i, double x) {
      final s = _streaks[i];
      final f = along(x);
      final window = smooth((f - s.on) / 0.15) * smooth((s.off - f) / 0.15);
      final wander = 0.35 + 0.65 * noise(f * 5, 11 + i);
      final shoulder = smooth((brightness(s.o, x) - 0.4) / 0.3);
      return k[2] * 0.5 * s.a * window * wander * shoulder;
    }

    final hairs = bands(
      [
        for (final (i, s) in _streaks.indexed) ...[
          Edge((x) => rayY(s.o - s.w, x), (_) => fade(lit, 0)),
          Edge((x) => rayY(s.o, x), (x) => fade(lit, hairAlpha(i, x))),
          Edge((x) => rayY(s.o + s.w, x), (_) => fade(lit, 0)),
        ],
      ],
      xs: hairXs,
      from: ax,
      // Linear here too, so each hairline peaks on its row instead of
      // flattening into a wider band.
      smoothColors: false,
      // Colours reach the shader premultiplied by their alpha. Blended in
      // the default lab space, a clear row drags the hairline towards
      // black and it shows as a dark scratch; linear keeps it pure light.
      space: OMeshColorSpace.linear,
    );
    return [beam, hairs];
  },
  aspect: 16 / 10,
  knobs: const [
    Knob('Spread', 0.5),
    Knob('Glow', 0.6),
    Knob('Streaks', 0.25),
  ],
);
