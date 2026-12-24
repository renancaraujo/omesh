import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;
const _night = C(0xff040406);

final GalleryEntry redArcEntry = stillLayers(
  'Slingshot',
  'The left end of an ellipse: a white row for its edge and, inside it, copies '
      'of the ellipse shrunk by different amounts, a hair apart for the fine '
      'streaks and far apart for the soft ones, all closing up toward the '
      'exit. A see-through copy grown outward is the bloom, over level rows '
      'for the haze and the floor.',
  (k) {
    final arc = _Arc(k);
    return [_ground(k[2]), arc.bloom(), arc.streaks()];
  },
  aspect: _aspect,
  knobs: const [
    Knob('Reach', 0.85),
    Knob('Trail', 0.4),
    Knob('Haze', 0.6),
  ],
);

/// Light as one number, its heat: from the maroon it dies into, at 0, up to
/// white-hot, at 1.
Color _glow(double heat) => ramp(
      const [
        C(0xff2c0c10),
        C(0xff5a1418),
        C(0xffb82230),
        C(0xffe43c2c),
        C(0xfff86a38),
        C(0xffffa874),
        C(0xffffdcbc),
        C(0xfffff8f0),
      ],
      heat,
    );

/// Level rows, each sampled from one smooth picture of the haze and the
/// floor, close enough together that the straight blends between them show
/// no seams.
OMeshRect _ground(double haze) {
  // Where the red haze starts to climb, and how hot it gets: higher and
  // hotter with more haze.
  final top = 0.56 - 0.22 * haze;
  final peak = 0.36 + 0.2 * haze;

  Color at(double x, double y) {
    // The haze: black, climbing to a level red streak under the turn.
    final rise = smooth((y - top) / (0.675 - top));
    final air = mix(
      _night,
      _glow(peak * math.pow(rise, 1.3)),
      smooth(rise * 4),
    );
    // The floor: darkest in the lower left corner, lit peach toward the
    // lower right, under the place where the arc leaves.
    final lit = 0.1 +
        0.18 * (1 - smooth((y - 0.74) / 0.3)) +
        0.66 *
            math.pow(x.clamp(0, 1), 1.3) *
            math.exp(-math.pow((y - 0.78) / 0.22, 2));
    final floor = ramp(
      const [
        C(0xff1e120e),
        C(0xff3a1a12),
        C(0xff6a2e22),
        C(0xffa64a34),
        C(0xffd88068),
        C(0xfff8c4ac),
      ],
      lit,
    );
    // The streak ends in a soft edge on the floor.
    return mix(air, floor, smooth((y - 0.69) / 0.07));
  }

  return bands(
    [
      for (final y in const [
        -0.05,
        0.3,
        0.4,
        0.46,
        0.51,
        0.55,
        0.585,
        0.615,
        0.64,
        0.665,
        0.69,
        0.71,
        0.73,
        0.755,
        0.79,
        0.85,
        0.93,
        1.05,
      ])
        Edge((_) => y, (x) => at(x, y)),
    ],
    cols: 8,
    smoothColors: false,
  );
}

/// The arc: the left end of a tilted ellipse.
///
/// Along it, u runs from the exit at the lower right (0), round the turn on
/// the left (0.5), to the entry at the upper right (1).
class _Arc {
  _Arc(List<double> k)
      : a = 0.68 + 0.095 * k[0],
        trail = k[1],
        haze = k[2];

  /// Half the height of the ellipse; [a] is half its width.
  static const b = 0.24;
  final double a;
  final double trail;
  final double haze;

  /// The point [u] of the way along the ellipse shrunk by [depth] on both
  /// axes (grown, if negative). An ellipse shrunk by more lies wholly inside,
  /// so rows at increasing depths never cross, whatever their depths do
  /// along u, and no patch can fold.
  ///
  /// Worked out in a space where the picture is _aspect wide and 1 tall, so
  /// the ellipse keeps its shape whatever the aspect.
  Offset at(double u, double depth) {
    const cx = 0.85;
    const cy = 0.567;
    const tilt = 0.11;
    final p = math.pi * (1 + (u - 0.5) * 0.9);
    final x = (a - depth) * math.cos(p);
    final y = (b - depth) * math.sin(p);
    return Offset(
      (cx + x * math.cos(tilt) - y * math.sin(tilt)) / _aspect,
      cy + x * math.sin(tilt) + y * math.cos(tilt),
    );
  }

  // Profiles along the arc, each from 0 to 1.

  /// How far the streaks have opened out from the edge: shut at the exit,
  /// wide at the entry. A longer trail opens sooner.
  double open(double u) => smooth((u - 0.2 + 0.16 * trail) / 0.5);

  /// How far the streaks have dissolved into the haze, toward the entry. A
  /// longer trail carries them further.
  double gone(double u) => smooth((u - 0.62 - 0.32 * trail) / 0.22);

  /// The exit, the whole bottom of the arc, and the turn: where the light is
  /// thickest and blown out to white.
  double exit(double u) => 1 - smooth((u - 0.04) / 0.22);
  double low(double u) => 1 - smooth((u - 0.3) / 0.3);
  double turn(double u) => bell(u - 0.48, 0.07);

  /// The heat of the edge: white from the exit past the turn, then cooling.
  double heat(double u) => 1 - 0.45 * smooth((u - 0.5) / 0.38);

  /// The color of heat [h] at [u], dissolving into dim red where the streaks
  /// are gone.
  Color lit(double h, double u) => _glow(lerpD(h, 0.14, 0.85 * gone(u)));

  /// The heat of the haze inside the arc, [t] of the way from the streaks to
  /// the middle of the ellipse: red-orange along the bottom, maroon along the
  /// top.
  double inside(double u, double t) {
    final rim = lerpD(
      0.68 - 0.26 * smooth((u - 0.1) / 0.45),
      0.05,
      smooth((u - 0.58) / 0.22),
    );
    // The middle of the ellipse, where its top and bottom halves meet, is one
    // dark red. The warmth of the rim carries far toward it along the bottom
    // and hardly at all along the top.
    final middle = 0.04 + 0.1 * haze;
    final carry = math.pow(2, 0.5 - 1.5 * smooth((u - 0.3) / 0.4));
    return lerpD(
      rim * (0.7 + 0.35 * haze),
      middle,
      math.pow(t, carry).toDouble(),
    );
  }

  /// The bloom outside the edge, see-through, under the streaks.
  OMeshRect bloom() {
    // How far it reaches out: far at the turn, and along the bottom, where it
    // spills onto the floor.
    double reach(double u) =>
        0.03 + 0.045 * turn(u) + 0.035 * low(u) + 0.03 * exit(u);
    double strength(double u) =>
        (0.5 + 0.5 * math.max(low(u), turn(u))) * (1 - 0.6 * gone(u));
    // Along the bottom a second, fainter line runs just outside the edge.
    double second(double u) => bell(u - 0.2, 0.09);

    // Each row: its share of the reach, its opacity, how much cooler than the
    // edge it is, and how much of the second line it carries. The first row
    // hides under the edge.
    const rows = [
      (0.0, 1.0, 0.0, 0.0),
      (0.05, 1.0, 0.15, 0.0),
      (0.15, 0.93, 0.3, 0.0),
      (0.18, 0.9, 0.34, 1.0),
      (0.21, 0.85, 0.4, 0.0),
      (0.3, 0.7, 0.48, 0.0),
      (0.45, 0.45, 0.54, 0.0),
      (0.65, 0.2, 0.58, 0.0),
      (1.0, 0.0, 0.62, 0.0),
    ];
    return surface(
      cols: 16,
      rows: rows.length,
      smoothColors: false,
      // Straight blends of premultiplied colors, so fading out adds no dark
      // fringe.
      space: OMeshColorSpace.linear,
      at: (row, u) => at(u, 0.003 - rows[row].$1 * reach(u)),
      color: (row, _, u) {
        final (_, opacity, cooler, line) = rows[row];
        final h =
            heat(u) - cooler * (1 - 0.6 * low(u)) + 0.4 * line * second(u);
        return fade(lit(h, u), opacity * strength(u));
      },
    );
  }

  /// The edge, the streaks inside it, and the haze that fills the ellipse.
  OMeshRect streaks() {
    // Three widths, from the edge in: the white core; the fine streaks
    // bunched against it; and the broad soft ones.
    double core(double u) =>
        0.002 + 0.004 * low(u) + 0.006 * exit(u) + 0.006 * turn(u);
    double fine(double u) => 0.016 + 0.014 * open(u) + 0.016 * turn(u);
    double broad(double u) => (0.016 + 0.09 * open(u)) * (0.75 + 0.5 * trail);
    // The depth [f] of the way through the fine streaks and then [g] of the
    // way through the broad ones.
    double Function(double u) depth(double f, [double g = 0]) =>
        (u) => core(u) + f * fine(u) + g * broad(u);
    // A streak is [cooler] than the edge at the turn, where the edge is
    // white-hot; less so along the bottom, where all of it is blown out, and
    // high up, where the edge itself has cooled. It can flare up around one
    // point [at] along the arc.
    double cooled(double u, double cooler) =>
        heat(u) -
        cooler * (1 - 0.5 * low(u)) * (1 - 0.45 * smooth((u - 0.5) / 0.3));
    Color streak(double u, double cooler, [double at = 0, double flare = 0]) =>
        lit(cooled(u, cooler) + flare * bell(u - at, 0.12), u);

    // Each row: how deep it sits, and its color along the arc.
    final rows = <(double Function(double u), Color Function(double u))>[
      // The rim: the edge fading out over a hair, softer as it climbs.
      (
        (u) => -0.003 - 0.02 * smooth((u - 0.55) / 0.35),
        (u) => fade(lit(heat(u), u), 0),
      ),
      ((_) => 0, (u) => lit(heat(u), u)),
      (depth(0), (u) => lit(heat(u) - 0.02, u)),
      // Fine streaks, each lit along its own part of the arc: a razor-thin
      // one against the edge, then wider and softer ones further in.
      (depth(0.06), (u) => streak(u, 0.22)),
      (depth(0.12), (u) => streak(u, 0.22, 0.42, 0.3)),
      (depth(0.2), (u) => streak(u, 0.3)),
      (depth(0.38), (u) => streak(u, 0.3, 0.58, 0.3)),
      (depth(0.52), (u) => streak(u, 0.42)),
      (depth(0.74), (u) => streak(u, 0.42, 0.72, 0.26)),
      (depth(1), (u) => streak(u, 0.5)),
      // Broad soft streaks: a red-orange smear, a dark gap, and a crimson
      // one that only shows high on the arc and melts into the haze inside.
      (depth(1, 0.3), (u) => streak(u, 0.36)),
      (depth(1, 0.46), (u) => streak(u, 0.62)),
      (
        depth(1, 0.66),
        (u) => lit(
              lerpD(cooled(u, 0.62), inside(u, 0), 0.5) +
                  0.28 * bell(u - 0.74, 0.08),
              u,
            ),
      ),
      // The haze inside, out to the middle of the ellipse.
      for (final t in const [0.0, 0.12, 0.35, 0.65, 1.0])
        (
          (u) => lerpD(depth(1, 1)(u), b, t),
          (u) => _glow(inside(u, t)),
        ),
    ];

    return surface(
      // An odd count puts a column at the turn, u = 0.5, where the last row
      // folds back on itself along the middle of the ellipse.
      cols: 17,
      rows: rows.length,
      smoothColors: false,
      // Straight blends of premultiplied colors, so fading out adds no dark
      // fringe.
      space: OMeshColorSpace.linear,
      at: (row, u) => at(u, rows[row].$1(u)),
      color: (row, _, u) => rows[row].$2(u),
    );
  }
}
