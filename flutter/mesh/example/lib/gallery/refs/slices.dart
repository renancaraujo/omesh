import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// Strips above the middle; the seven below mirror them.
const _half = 7;

/// From one hard edge to the next, as a share of the height.
const _pitch = 0.0614;

/// Half the widest strip, as a share of the width.
const _reach = 0.44;

/// The black between one strip's fringe and the next strip's hard edge.
const _gap = 0.0035;

const _core = C(0xfffff6f2);
const _pink = C(0xffffc6ce);
const _rose = C(0xffff9cb0);
const _yellow = C(0xffffd21c);
const _red = C(0xffff2a10);
const _coral = C(0xffff5a5a);
const _crimson = C(0xffc0002e);
const _dusk = C(0xff5a2a36);
const _cyan = C(0xff44e4f2);
const _blue = C(0xff1834e0);

/// Where the fringe rows sit, from the body (0) out to black (1): close
/// together by the body, far apart where the colour dies into black.
const _fringeRows = [0.0, 0.18, 0.48, 1.0];

/// The columns along each bowl: the two ends of the flat bottom, then on
/// each side the corner, the side and the tip on the hard edge.
const _sigmas = [-1.0, -0.75, -0.5, -0.25, 0.25, 0.5, 0.75, 1.0];
const _zones = [3, 2, 1, 0, 0, 1, 2, 3];

final GalleryEntry slicesEntry = stillLayers(
  'Slices',
  'Fourteen strips, one mesh each, mirrored about the middle: a straight '
      'row on the hard edge over nested bowls that carry the fringe, warm '
      'under the belly and cool up the sides.',
  aspect: 2 / 3,
  knobs: const [
    Knob('Fringe', 1.2, min: 0.9, max: 1.5),
    Knob('Bend', 0.5),
  ],
  (k) => [
    for (var i = 0; i < _half; i++)
      for (final lower in [false, true]) _strip(i, k[0], k[1], lower: lower),
  ],
);

OMeshRect _strip(int i, double fringe, double bend, {required bool lower}) {
  // How far out from the middle the strip sits, from 0 to 1.
  final h = (i + 0.5) / _half;
  final top = 0.5 - (i + 1) * _pitch;
  final cut = 0.5 - i * _pitch - (i == 0 ? _gap / 3 : _gap);
  final room = cut - top;

  // One round body: the hard edges span a squared-off circle, and the pink
  // inside narrows and hangs less deep towards the outside.
  final tip = _reach * math.pow(1 - h * h * h, 1 / 3);
  final body = tip * 0.96 * math.pow(1 - h * h, 1.5);
  final deep = 0.9 * math.max(0, 1 - math.pow(h / 0.7, 3));
  // The fringe band, centred where it would be at Fringe 1.
  final band = 0.36 * (1 - h * h);
  final wing = tip - body;
  final bodyW = tip - wing * (1 + fringe) / 2;
  final tipW = tip + wing * (fringe - 1) / 2;
  final bodyD = math.max<double>(0, deep + band * (1 - fringe) / 2);
  final endD = deep + band * (1 + fringe) / 2;
  // Flat bottoms shorten and sides lean out as the strips go outwards.
  final flat = 1 - (1 - (0.92 - 0.5 * h)) * 2 * bend;
  final rise = 1 - smooth(h / 0.6);

  // A bowl a share [e] of the way out through the fringe. Each half is a
  // level run along the flat bottom, then a bezier up to the hard edge.
  Offset Function(double) bowl(double e) {
    final w = lerpD(bodyW, tipW, e);
    final f = w * lerpD(flat, flat - 0.2, e).clamp(0.05, 1.0);
    final d = room * math.min(1.0, lerpD(bodyD, endD, e));
    final x1 = f + 0.55 * (w - f);
    final x2 = w - 0.45 * (1 - rise) * (w - f);
    return (s) {
      final a = s.abs();
      double x;
      double y;
      if (a < 0.25) {
        // The flat bottom runs at the speed the bezier sets off at, so the
        // handles surface() measures at its ends are right. It never
        // reaches s = 0 (no column sits there), so it need not meet its
        // mirror image.
        x = f - (0.25 - a) * 2 * (x1 - f);
        y = d;
      } else {
        // Columns bunch towards the corner.
        final q = (a - 0.25) / 0.75;
        final t = q * (1 + q) / 2;
        final m = 1 - t;
        x = 3 * m * m * t * x1 + 3 * m * t * t * x2 + t * t * t * w;
        x += m * m * m * f;
        y = (m * m * m + 3 * m * m * t) * d + 3 * m * t * t * 0.45 * d;
      }
      return Offset(0.5 + s.sign * x, top + y);
    };
  }

  final body0 = bowl(0);
  final rows = [
    // The hard edge: the body's columns, laid flat on the top line.
    (double s) => Offset(body0(s).dx, top),
    for (final e in _fringeRows) bowl(e),
  ];

  // The outer slices catch only the cool tail of the fringe.
  final dim = 2.2 * smooth((h - 0.62) / 0.35);
  final hot = mix(_core, _pink, smooth(h / 0.8));
  Color paint(int row, int zone) {
    // Warm hands over to cool one column further in on each strip out, and
    // always through a dark column, so red never meets blue.
    final heat = (4 - i - zone).clamp(-1, 1);
    final stops = [
      if (zone == 0) hot else _pink,
      if (zone == 0) _pink else _rose,
      ...switch (heat) {
        1 when zone == 0 => [_yellow, _red],
        1 => [_coral, _crimson],
        0 => [_dusk, black],
        _ => [_cyan, _blue],
      },
      black,
    ];
    return ramp(stops, (row + dim) / (stops.length - 1));
  }

  return surface(
    cols: _sigmas.length,
    rows: rows.length,
    us: [for (final s in _sigmas) (s + 1) / 2],
    bg: i == 0 && !lower ? black : null,
    smoothColors: false,
    space: OMeshColorSpace.lab,
    at: (row, u) {
      final p = rows[row](u * 2 - 1);
      return lower ? Offset(p.dx, 1 - p.dy) : p;
    },
    color: (row, col, _) => paint(row, _zones[col]),
  );
}
