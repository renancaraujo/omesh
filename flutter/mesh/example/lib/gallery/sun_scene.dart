import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// The colors and the sun of a [sunScene].
class SunLook {
  const SunLook({
    required this.top,
    required this.low,
    required this.halo,
    required this.sun,
    required this.core,
    required this.ground,
    required this.y,
    required this.radius,
    this.x = 0.5,
    this.haze = 0.5,
  });

  final Color top;
  final Color low;
  final Color halo;
  final Color sun;
  final Color core;
  final Color ground;
  final double x;
  final double y;
  final double radius;
  final double haze;
}

const horizon = 0.72;

/// A 7x8 mesh: a sky, a sun with its halo, and the ground under a horizon.
///
/// The vertices around the middle one are moved onto two circles and given
/// bezier handles along them, which is what turns a rectangular grid into a
/// disc.
OMeshRect sunScene(SunLook s) {
  final small = s.radius;
  final big = small * 2.4 + 0.08 + s.haze * 0.3;
  // The sun flattens against the horizon instead of crossing it.
  const floor = horizon - 0.012;
  final cy = math.min(s.y, floor - 0.006);

  Color sky(double y) => mix(s.top, s.low, y / horizon);

  // The ring a vertex belongs to: 0 is the sun itself, 3 is everything else.
  int ringOf(int c, int r) =>
      r == 0 || r > 5 ? 3 : math.min(3, math.max((c - 3).abs(), (r - 3).abs()));

  // Where a vertex sits on its ring, as an angle.
  double angleOf(int c, int r) {
    final ring = ringOf(c, r);
    final dc = c - 3;
    final dr = r - 3;
    // Walk the square ring clockwise from its top-left corner.
    final int k;
    if (dr == -ring) {
      k = dc + ring;
    } else if (dc == ring) {
      k = 2 * ring + dr + ring;
    } else if (dr == ring) {
      k = 4 * ring + ring - dc;
    } else {
      k = 6 * ring + ring - dr;
    }
    return math.pi * 1.25 + k * tau / (8 * ring);
  }

  (double, double) position(int c, int r) {
    final ring = ringOf(c, r);
    if (r == 0) return (c == 0 ? -0.05 : (c == 6 ? 1.05 : c / 6), -0.05);
    if (r == 7) return (c == 0 ? -0.05 : (c == 6 ? 1.05 : c / 6), 1.05);
    if (ring == 0) return (s.x, cy);
    if (ring == 3) {
      final edge = c == 0 || c == 6;
      final x = edge ? (c == 0 ? -0.05 : 1.05) : position(c, 5).$1;
      // The sides follow the height of the halo next to them.
      return (x, r == 6 ? horizon + 0.05 : position(c == 0 ? 1 : 5, r).$2);
    }
    final angle = angleOf(c, r);
    final radius = ring == 1 ? small : big;
    final x = s.x + radius * math.cos(angle);
    // The horizon is a row of the mesh, so it stays level.
    if (r == 5) return (x, horizon);
    return (x, math.min(s.y + radius * math.sin(angle), floor));
  }

  OVertex vertex(int c, int r) {
    final (x, y) = position(c, r);
    final ring = ringOf(c, r);
    if (ring == 0 || ring == 3 || r == 5) return OVertex(x, y);

    final angle = angleOf(c, r);
    final radius = ring == 1 ? small : big;
    final reach = 4 / 3 * math.tan(tau / (8 * ring) / 4) * radius;
    final tx = -math.sin(angle) * reach;
    final ty = math.cos(angle) * reach;

    // A handle towards a neighbor that shares the ring follows the circle.
    OVertex? handle(int nc, int nr) {
      if (ringOf(nc, nr) != ring || nr == 5) return null;
      final (nx, ny) = position(nc, nr);
      final along = ((nx - x) * tx + (ny - y) * ty).sign;
      return OVertex(x + tx * along, math.min(y + ty * along, floor));
    }

    return OVertex(x, y).bezier(
      north: handle(c, r - 1),
      east: handle(c + 1, r),
      south: handle(c, r + 1),
      west: handle(c - 1, r),
    );
  }

  return OMeshRect(
    width: 7,
    height: 8,
    backgroundColor: s.ground,
    vertices: [
      for (var r = 0; r < 8; r++)
        for (var c = 0; c < 7; c++) vertex(c, r),
    ],
    colors: [
      for (var r = 0; r < 8; r++)
        for (var c = 0; c < 7; c++)
          () {
            if (r == 0) return s.top;
            if (r == 7) return mix(s.ground, black, 0.3);
            if (r == 6) {
              final glow = switch ((c - 3).abs()) {
                0 => 0.3,
                1 => 0.12,
                _ => 0.0,
              };
              return mix(s.ground, s.halo, glow);
            }
            final here = sky(position(c, r).$2);
            return switch (ringOf(c, r)) {
              0 => s.core,
              1 => s.sun,
              2 => mix(s.halo, here, 0.25 + (1 - s.haze) * 0.35),
              _ => here,
            };
          }(),
    ],
  );
}

/// A day in five skies, after the sky study in the reference video.
final List<OMeshRect> daySkies = [
  sunScene(
    const SunLook(
      top: Color(0xff0f0d1c),
      low: Color(0xff1a1424),
      halo: Color(0xff5a4a55),
      sun: Color(0xffffb070),
      core: Color(0xffffe8c0),
      ground: Color(0xff0b0914),
      y: 0.74,
      radius: 0.03,
      haze: 1,
    ),
  ),
  sunScene(
    const SunLook(
      top: Color(0xff3a2030),
      low: Color(0xff8a4a40),
      halo: Color(0xffffb36b),
      sun: Color(0xffffd9a0),
      core: Color(0xffffffff),
      ground: Color(0xff140a12),
      y: 0.58,
      radius: 0.05,
      haze: 0.8,
    ),
  ),
  sunScene(
    const SunLook(
      top: Color(0xffe9b56a),
      low: Color(0xffd9441a),
      halo: Color(0xfff28a2a),
      sun: Color(0xffffc23a),
      core: Color(0xffffe27a),
      ground: Color(0xff2a0c08),
      y: 0.44,
      radius: 0.11,
      haze: 0.2,
    ),
  ),
  sunScene(
    const SunLook(
      top: Color(0xffcfc8bd),
      low: Color(0xffe6e0d6),
      halo: Color(0xfff7f3ea),
      sun: Color(0xffffffff),
      core: Color(0xffffffff),
      ground: Color(0xff8a8378),
      y: 0.32,
      radius: 0.12,
      haze: 0.6,
    ),
  ),
  sunScene(
    const SunLook(
      top: Color(0xff3b2436),
      low: Color(0xff9a5a5a),
      halo: Color(0xffffc08a),
      sun: Color(0xfffff0c8),
      core: Color(0xffffffff),
      ground: Color(0xff1a0f18),
      y: 0.52,
      radius: 0.06,
      haze: 0.9,
    ),
  ),
];
