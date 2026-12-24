import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const _night = C(0xff05080e);
const _blue = C(0xff0a8cff);
const _orange = C(0xfff36a16);
const _ember = C(0xffdc4e1c);

/// 0 at [from] and 1 at [to]: a smoothstep that lingers near [from] and
/// hurries in near [to] as [lean] grows, with no corner at either end.
double _step(double y, double from, double to, [double lean = 1]) {
  final t = ((y - from) / (to - from)).clamp(0.0, 1.0);
  return smooth(math.pow(t, lean).toDouble());
}

/// The value at [s] of a curve through [knots], each an `(s, value)` pair,
/// with a smoothstep from one knot to the next.
double _through(List<(double, double)> knots, double s) {
  if (s <= knots.first.$1) return knots.first.$2;
  for (var i = 0; i < knots.length - 1; i++) {
    final (a, ya) = knots[i];
    final (b, yb) = knots[i + 1];
    if (s <= b) return lerpD(ya, yb, smooth((s - a) / (b - a)));
  }
  return knots.last.$2;
}

final GalleryEntry skyColumnEntry = still(
  'Equinox',
  'Thirty-seven rows, each one colour, run from night through blue to white '
      'and on through orange to ember. Near the edges the rows around the '
      'white bow apart, so the blue sags a little in the middle and the white '
      'opens out at the sides.',
  (k) {
    final softness = k[2];
    final horizon = k[1];
    final reach = 0.25 * softness;

    // Where the run changes, down the middle. The night darkens all the way
    // up to the top edge and turns blue slowly, reaching full blue just
    // after the blue starts to whiten; a softer run starts whitening sooner,
    // so its blue is paler. Below the horizon the white warms to peach and
    // then orange, which is full where the white has gone and deepens
    // towards ember at the bottom.
    final blueFull = horizon - 0.19;
    final skyFade = horizon - reach;
    final emberFrom = horizon + 0.7 * reach;
    final groundFade = horizon + 1.1 * reach;

    // Each half whitens towards the horizon, where it is exactly white, so
    // blue and orange never meet and never mix into grey.
    Color run(double y) {
      if (y < horizon) {
        final sky = mix(_night, _blue, _step(y, -0.05, blueFull, 1.3));
        return mix(sky, white, _step(y, skyFade, horizon));
      }
      final ground = mix(_orange, _ember, _step(y, emberFrom, 1.05));
      return mix(ground, white, _step(y, groundFade, horizon));
    }

    // How far each row moves at the edges: the light blue above the white
    // rises and the peach below it sinks, so the white between them opens
    // out. The night hardly moves, and the orange barely. Below the default
    // softness the bend shrinks faster than the run sharpens, so the bands
    // never bend into an outline.
    final bend = k[0] * math.pow(math.min(softness, 1), 2);
    final lift = [
      (0.1, 0.0),
      (horizon - 0.4 * reach, -0.037),
      (horizon + 0.35 * reach, 0.0295),
      (horizon + 1.2 * reach, 0.006),
      (1.05, 0.0),
    ];

    // 0 across the middle, rising near the edges to 1 at x = 0 and x = 1.
    double side(double x) => math.pow((2 * x - 1).abs(), 2.5).toDouble();

    // Each row is one colour, so the bend alone shapes the bands. The rows
    // are close and smoothColors is off, so the mesh blends linearly from
    // row to row and the run reads as one long gradient; with smoothColors
    // on, every row would hold its colour for a moment and show as a soft
    // step. Linear space is the same blend the run itself is made with.
    const rows = 37;
    return bands(
      [
        for (var r = 0; r < rows; r++)
          () {
            final s = -0.05 + 1.1 * r / (rows - 1);
            final shift = _through(lift, s) * bend;
            final color = run(s);
            return Edge((x) => s + shift * side(x), (_) => color);
          }(),
      ],
      xs: const [-0.05, 0.06, 0.18, 0.32, 0.5, 0.68, 0.82, 0.94, 1.05],
      smoothColors: false,
      space: OMeshColorSpace.linear,
    );
  },
  knobs: const [
    Knob('Waist', 0.85, min: 0.5, max: 1),
    Knob('Horizon', 0.54, min: 0.5, max: 0.58),
    Knob('Softness', 1, min: 0.9, max: 1.15),
  ],
  aspect: 9 / 16,
);
