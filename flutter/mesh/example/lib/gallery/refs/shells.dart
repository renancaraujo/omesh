import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;

// The centre of every ring, off the left edge. Radii are in picture widths.
const _centre = Offset(-0.61, 0.26);

// Film response: red fills first, then green and blue follow to white.
const _film = [
  C(0xff070002),
  C(0xff1e0105),
  C(0xff3c020c),
  C(0xff5f0313),
  C(0xff87081e),
  C(0xffaf1430),
  C(0xffd2304b),
  C(0xffeb5f73),
  C(0xfffa96a2),
  C(0xffffd0d1),
  C(0xfffff6f4),
];

// Exposure onto film. It never clips, so an overexposed rim still stands
// out from the pink trough beside it.
Color _develop(double exposure) => ramp(_film, 1 - math.exp(-exposure));

// Where the columns sit along the arcs, from the top right (0) round to the
// bottom left (1); closer together where the light changes fastest.
const _us = [0.0, 0.15, 0.29, 0.41, 0.51, 0.6, 0.68, 0.76, 0.84, 0.92, 1.0];

// One band, from just past the rim before it (0) to its own rim (1), as
// (offset, how far from the trough up to the rim). It starts in the trough
// and climbs ever faster, blooming over its last quarter.
const _profile = [(0.0, 0.25), (0.12, 0.0), (0.75, 0.38)];

// The hot core of a rim: its width and how bright its inner foot is.
const _core = 0.0065;
const _foot = 0.7;

// How far past a rim the next band has dropped back to its trough.
const _cut = 0.0035;

final GalleryEntry shellsEntry = stillLayers(
  'Echo',
  'Bands of a polar mesh centred off the left edge, each dark on its inner '
      'side and climbing to a thin hot rim, then dropping back. A bloom at '
      'the bottom left overexposes the rims to white.',
  aspect: _aspect,
  (k) {
    final trough = 1 - k[1];
    const first = 0.76;

    // Every ring as (radius, how far from the trough up to the rim, band).
    // The first ring is the edge of the hollow. Bands are added until the
    // last rim lies past the far corner.
    final rings = <(double, double, int)>[(0.42, -0.6, 0)];
    var rim = first;
    var width = k[2];
    for (var i = 0;; i++) {
      final start = rim - width;
      for (final (s, climb) in _profile) {
        if (i == 0 && s == 0) continue;
        rings.add((start + math.max(_cut, s * width), climb, i));
      }
      rings
        ..add((rim - _core, _foot, i))
        ..add((rim, 1, i));
      if (rim > 2.09) break;
      width = k[2] * (0.94 + 0.12 * hash(3, i));
      rim += width;
    }

    // The light on a rim at radius r and angle a, and the haze that lifts
    // the whole band there.
    (double, double) light(double r, double a) {
      // The point in picture widths, across and down.
      final x = _centre.dx + r * math.cos(a);
      final y = _centre.dy / _aspect + r * math.sin(a);
      // The rings catch more light the further round they go.
      final shells = 0.3 + 0.95 * smooth((a + 0.4) / 1.2);
      // The innermost rings fade into the hollow; the outermost dim a little.
      final reach =
          smooth((r - 0.6) / 0.6) * (1 - 0.45 * smooth((r - 1.55) / 0.5));
      // A bloom just off the bottom-left corner, which spares the hollow.
      final bloom = k[0] *
          smooth((r - 0.7) / 0.35) *
          bell(math.sqrt(math.pow(x + 0.05, 2) + math.pow(y - 1.69, 2)), 0.45);
      return (reach * (shells + bloom), 0.12 * bloom);
    }

    Color shade(int ring, double a) {
      final (r, climb, band) = rings[ring];
      final (rimLight, haze) = light(r, a);
      // Some rims catch a little more light than others.
      final gain = 0.9 + 0.2 * hash(5, band);
      final share = math.max(0, trough + (1 - trough) * climb);
      return _develop(rimLight * gain * share + haze);
    }

    OMeshRect part(int from, int to) => polar(
          segments: _us.length - 1,
          us: _us,
          rings: to - from,
          start: -0.72,
          sweep: 1.94,
          squash: _aspect,
          // Straight blends between rows, so a rim is a crisp ridge rather
          // than a soft step.
          smoothColors: false,
          bg: from == 0 ? _film.first : null,
          center: (_) => _centre,
          radius: (ring, _) => rings[from + ring].$1,
          color: (ring, _, a) => shade(from + ring, a),
        );

    // A mesh holds at most 40 rings, so the stack is drawn in two parts that
    // overlap by one patch.
    final seam = rings.length ~/ 2;
    return [part(0, seam + 2), part(seam, rings.length)];
  },
  knobs: const [
    Knob('Bloom', 3, min: 1.6, max: 4),
    Knob('Depth', 0.6, min: 0.5, max: 0.72),
    Knob('Spacing', 0.17, min: 0.15, max: 0.21),
  ],
);
