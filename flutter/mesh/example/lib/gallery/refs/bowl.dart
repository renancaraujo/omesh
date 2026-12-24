import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 3 / 4;

final GalleryEntry bowlEntry = stillLayers(
  'Vessel',
  'Rows nested like bowls, a hair apart along the arc; at each end of the '
      'arc they swing round the tip and fan out, so the crisp edge opens into '
      'a soft one. The reflection is the same mesh upside down, and the bowl '
      'rises to make room for it.',
  _build,
  knobs: const [
    Knob('Reflection', 0),
    Knob('Rise', 0.55),
    Knob('Depth', 0.5),
  ],
  aspect: _aspect,
);

// Everything below is in widths: x runs 0..1, y runs 0..1/aspect.
const _cx = 0.5;
const _half = 0.26;

/// The innermost and outermost rays of the fan at each end of the arc,
/// from straight up: the first climbs, the last dips under the mouth.
const double _lean = 18 * math.pi / 180;
const double _low = 105 * math.pi / 180;

const _stops = [
  C(0xff6a0c0a),
  C(0xff9a1608),
  C(0xffcc2c0b),
  C(0xffee5612),
  C(0xfff59a24),
  C(0xfff3c843),
  C(0xfffff8e2),
];

/// From nothing, through embers, to an overexposed white.
Color _heat(double level) => fade(ramp(_stops, level), smooth(level / 0.2));

List<OMeshRect> _build(List<double> k) {
  final twin = k[0];
  final rise = lerpD(0.3, 0.65, k[1]);
  final tipAngle = lerpD(36, 50, k[2]) * math.pi / 180;
  // As the reflection comes in, the bowl rises to make room for it.
  final bottom = lerpD(0.94, 0.65, smooth(twin));
  final horizon = bottom + 0.03;
  return [
    bands(
      [
        Edge.flat(-0.05, const C(0xff2a0b0b)),
        Edge.flat(horizon * _aspect, const C(0xff1e0a10)),
        Edge.flat(1.05, const C(0xff261630)),
      ],
      cols: 2,
    ),
    _bowl(tipAngle, rise, bottom, horizon),
    if (twin > 0)
      _bowl(
        tipAngle,
        rise,
        bottom,
        horizon,
        mirror: true,
        gain: lerpD(0.3, 0.7, twin),
        opacity: smooth(twin / 0.2),
        fall: lerpD(0.15, 0.5, twin),
      ),
  ];
}

OMeshRect _bowl(
  double tipAngle,
  double rise,
  double bottom,
  double horizon, {
  bool mirror = false,
  double gain = 1,
  double opacity = 1,
  double fall = 1,
}) {
  // Rows inside the rim, as fractions of the way up to the top...
  const ts = [1.0, 0.7, 0.45, 0.27, 0.14, 0.06, 0.015, 0.0];
  // ...then the rim and the rows outside it: this far out under the arc,
  // this far round the fan from the innermost ray to the outermost,
  // carrying this much of the light where they are, and this much of the
  // bloom at the end of the arc once they are up the fan.
  const ds = [0.0, 0.004, 0.025, 0.07, 0.18];
  const fans = [0.0, 0.24, 0.5, 0.75, 1.0];
  const shares = [1.0, 1.0, 0.9, 0.55, 0.0];
  const spills = [0.0, 0.5, 0.2, 0.0, 0.0];
  // Columns: -1..1 is the arc, past that the two fans, both bunched towards
  // the ends of the arc.
  const arcPs = [0.0, 0.32, 0.6, 0.82, 0.94, 1.0];
  const fanQs = [0.08, 0.18, 0.3, 0.46, 0.7, 1.0];
  final ps = [
    for (final q in fanQs.reversed) -1 - q,
    for (final p in arcPs.reversed) -p,
    for (final p in arcPs.skip(1)) p,
    for (final q in fanQs) 1 + q,
  ];
  final rim = ts.length - 1;

  final radius = _half / math.sin(tipAngle);
  final cy = bottom - radius;
  final tipY = cy + radius * math.cos(tipAngle);

  /// The arc, [d] outside it, for p in -1..1. It comes to rest just before
  /// its ends, so the rows can turn a corner there: the mesh takes its
  /// handles from how fast each row moves.
  Offset arc(double p, double d) {
    final phi = (p / 0.997).clamp(-1.0, 1.0) * tipAngle;
    return Offset(
      _cx + (radius + d) * math.sin(phi),
      cy + (radius + d) * math.cos(phi),
    );
  }

  // Each row of the edge leaves the right-hand end along a ray of its own,
  // from straight up (positive is outwards). All of them run out to a
  // circle round the end that clears the far corner of the picture.
  final tip = arc(1, 0);
  final normal = math.pi - tipAngle;
  final aims = [for (final f in fans) lerpD(_lean, _low, f)];
  final far = (const Offset(1, 0) - tip).distance + 0.1;

  /// Row [k] of the edge on a fan, for q in 0..1. The rows outside the rim
  /// start on the normal, where the arc left them, and swing round the end
  /// to their rays, so the glow under the arc wraps round it. All of them
  /// start from rest.
  Offset fan(double side, double q, int k) {
    final a = k == 0 ? aims[0] : lerpD(normal, aims[k], smooth(q / 0.3));
    final r = ds[k] + (far - ds[k]) * q * q;
    return Offset(
      _cx + side * (tip.dx - _cx + r * math.sin(a)),
      tip.dy - r * math.cos(a),
    );
  }

  Offset edge(double p, int k) =>
      p.abs() <= 1 ? arc(p, ds[k]) : fan(p.sign, p.abs() - 1, k);

  // Inside, rows close up on the top. Over the arc the columns rise
  // straight from it; over the fans they spread from the end of the arc
  // out to where the rim leaves.
  final end = fan(1, 1, 0);
  final top = math.min(end.dy, -0.05) - 0.04;
  Offset at(int row, double p) {
    if (row >= rim) return edge(p, row - rim);
    final q = p.abs() - 1;
    final x = q <= 0 ? p * _half : p.sign * lerpD(_half, end.dx - _cx, q);
    return Offset.lerp(edge(p, 0), Offset(_cx + x, top), ts[row])!;
  }

  /// How far [o] is above a line that follows the arc part of the way up.
  double above(Offset o) {
    const follow = 0.7;
    final x = (o.dx - _cx).abs();
    final sag = x < _half
        ? radius - math.sqrt(radius * radius - x * x)
        : bottom -
            tipY +
            math.tan(tipAngle) * 0.05 * (1 - math.exp(-(x - _half) / 0.05));
    return math.max(bottom - follow * sag - o.dy, 0);
  }

  /// The light at [o]: it falls off with height [above] the arc, and
  /// towards the sides as the mouth of the bowl, seen from [o], gets
  /// narrower. From [outside] the bowl the mouth is only seen from above.
  double field(Offset o, {bool outside = false}) {
    const floor = 0.18;
    const mouth = _half + 0.035;
    const soft = 0.012;
    final dx = o.dx - _cx;
    final core = floor + (0.92 - floor) / (1 + math.pow(above(o) / rise, 2));
    final lift = math.max(tipY - o.dy, 0) + soft;
    final seen =
        math.atan((mouth - dx) / lift) + math.atan((mouth + dx) / lift);
    final ahead = 2 * math.atan(mouth / lift);
    final hidden = outside ? smooth((o.dy - tipY) / 0.02) : 0.0;
    return core * math.max(seen / ahead, 0) * (1 - hidden);
  }

  /// The glow that spills over the rim, by distance from the nearest point
  /// of the arc: tight under the middle, wide round the ends, where the
  /// light above is close.
  double glow(Offset o) {
    final v = o - Offset(_cx, cy);
    final p = math.atan2(v.dx, v.dy) / tipAngle;
    final near = arc(p.clamp(-1.0, 1.0), 0);
    final reach = lerpD(0.03, 0.08, smooth((p.abs() - 0.3) / 0.7));
    return field(near) * 0.32 * math.exp(-(o - near).distance / reach);
  }

  /// The ends of the arc burn brightest: a bloom that hugs the inside of
  /// the rim at p, by how far it is from the end, along the arc or up the
  /// fan.
  double bloom(double p) {
    final q = p.abs() - 1;
    final away = q <= 0 ? -q * tipAngle * radius : far * q * q;
    return 0.42 * math.exp(-away / (q <= 0 ? 0.04 : 0.035));
  }

  double level(int row, double p) {
    final o = at(row, p);
    if (row < rim) return field(o) + bloom(p) * math.exp(-ts[row] / 0.02);
    final k = row - rim;
    if (k == 0) {
      // Along the arc a hairline of the rim runs hot, until near its ends.
      final hot = p.abs() > 1 ? 0.0 : 1 - smooth((p.abs() - 0.86) / 0.14);
      return lerpD(field(o), 1, 0.35 * hot) + bloom(p);
    }
    final q = p.abs() - 1;
    final spill = q <= 0 ? 0.0 : spills[k] * smooth(q / 0.2);
    return math.max(glow(o), field(o, outside: true)) * shares[k] +
        bloom(p) * spill;
  }

  return surface(
    cols: ps.length,
    rows: ts.length + ds.length - 1,
    smoothColors: false,
    us: [for (final p in ps) (p / 2 + 1) / 2],
    at: (row, u) {
      final o = at(row, (2 * u - 1) * 2);
      return Offset(o.dx, (mirror ? 2 * horizon - o.dy : o.dy) * _aspect);
    },
    color: (row, col, _) {
      final p = ps[col];
      // The reflection fades, the same way at every x, with distance from
      // the line it is mirrored in.
      final deep = math.max(bottom - at(row, p).dy, 0);
      final sink = mirror ? math.exp(-deep / fall) : 1.0;
      return fade(_heat(level(row, p) * gain * sink), opacity);
    },
  );
}
