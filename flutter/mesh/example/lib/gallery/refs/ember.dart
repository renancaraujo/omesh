import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;

final GalleryEntry emberEntry = stillLayers(
  'Molten',
  'A leaning white band with two shapes laid over it, each edged by a curve '
      'traced as its heading turns. Below, an orange rim a hair wide cools '
      'into black; above, a soft edge cools the light into deep red.',
  _build,
  knobs: const [Knob('Curl', 0.7), Knob('Haze', 0.45)],
  aspect: _aspect,
);

List<OMeshRect> _build(List<double> k) {
  final edge = _edge(k[0]);
  final light = _Light(edge);
  return [
    _field(light),
    _mass(light, k[1]),
    _mask(edge, light, k[0], k[1]),
    _swell(),
  ];
}

/// Black body colors, from cold to white hot. Past 1 the cream goes on to
/// white.
Color _heat(double t) => ramp(
      const [
        black,
        C(0xff2c0101),
        C(0xff800c00),
        C(0xffd63c00),
        C(0xffff8410),
        C(0xffffc862),
        C(0xfffbf8de),
        C(0xfffffef6),
      ],
      t * 6 / 7,
    );

/// A curve walked at constant speed while its heading turns.
class _Path {
  _Path(
    this.from,
    this.to,
    this.heading, {
    required Offset pin,
    required double pinAt,
  }) {
    final h = (to - from) / _n;
    for (var i = 0; i < _n; i++) {
      final a = heading(from + (i + 0.5) * h);
      _xs.add(_xs.last + math.cos(a) * h);
      _ys.add(_ys.last + math.sin(a) * h);
    }
    // Hold the point of the curve at [pinAt] in place.
    final at = ((pinAt - from) / h).round();
    _ox = pin.dx * _aspect - _xs[at];
    _oy = pin.dy - _ys[at];
  }

  static const _n = 800;

  final double from;
  final double to;
  final double Function(double l) heading;
  final _xs = [0.0];
  final _ys = [0.0];
  late final double _ox;
  late final double _oy;

  double l(double u) => lerpD(from, to, u);

  double u(double l) => (l - from) / (to - from);

  /// The curve at [l], moved [d] to its left. Distances are measured on the
  /// picture, not on the unit square, so a row keeps its distance from the
  /// edge all the way along.
  Offset at(double l, double d) {
    final f = (u(l) * _n).clamp(0.0, _n - 0.001);
    final i = f.floor();
    final a = heading(l);
    return Offset(
      (_ox + lerpD(_xs[i], _xs[i + 1], f - i) + math.sin(a) * d) / _aspect,
      _oy + lerpD(_ys[i], _ys[i + 1], f - i) - math.cos(a) * d,
    );
  }
}

/// Where the white spine is at height [y]: it leans most half way down.
double _axis(double y) => 0.07 + 0.3 * smooth((y - 0.05) / 0.6) + 0.12 * y;

/// How far the light reaches across the spine, to the left and the right.
const _leftWidth = 0.155;
const _rightWidth = 0.23;

/// How bright the band still is where it comes in at the top.
const _topDim = 0.27;

/// How much light turns over the lobe of the dark, and how much more of it
/// pools in the tip of the tongue.
const _turned = 0.5;
const _pool = 0.12;

/// How far past white the light is pushed: more makes a wider cream core.
const _exposure = 2.8;

/// The light of the fire, which takes its bearings from the dark's edge.
class _Light {
  _Light(_Path edge) {
    var top = 1.0;
    for (var i = 0; i <= 40; i++) {
      final p = edge.at(lerpD(0, edge.to, i / 40), 0);
      top = math.min(top, p.dy);
      if (p.dy > tip.dy) tip = p;
    }
    lobe = top - 0.04;
  }

  /// The height of the light that turns over the lobe of the dark.
  late final double lobe;

  /// The lowest point of the tongue.
  Offset tip = Offset.zero;

  /// How hot the fire is at [p].
  double at(Offset p) {
    final s = p.dx - _axis(p.dy);
    // A band of light across the spine, dim where it comes in at the top.
    final band = bell(s, s < 0 ? _leftWidth : _rightWidth) *
        lerpD(_topDim, 1, smooth((p.dy + 0.05) / 0.45));
    // Over the lobe the light turns right, and fades by the right edge.
    final turned = _turned *
        bell(p.dy - lobe, 0.06) *
        smooth(s / 0.1) *
        smooth((0.95 - p.dx) / 0.5);
    // Away from the light the fire is orange, deeper at the bottom left.
    final floor = lerpD(
      lerpD(0.66, 0.56, smooth((p.dy - 0.25) / 0.35)),
      0.52,
      smooth((s + 0.1) / 0.25),
    );
    // Light adds up, and is pushed past white and pressed back under it
    // with a soft shoulder, as film does: the core blows out wide and falls
    // away through pale peach before it turns orange.
    final film = 1 - math.exp(-_exposure * (band + turned));
    final pool = Offset((p.dx - tip.dx) * _aspect, p.dy - tip.dy).distance;
    return floor + (1 - floor) * film + _pool * bell(pool, 0.1);
  }
}

/// The fire. Its rows lean the way the spine does, close together near it;
/// its columns gather round the light over the lobe, so the peak of that
/// light falls between two of them and leaves no crease.
OMeshRect _field(_Light light) {
  const ss = [
    -0.8,
    -0.46,
    -0.36,
    -0.28,
    -0.21,
    -0.15,
    -0.1,
    -0.05,
    0.0,
    0.06,
    0.13,
    0.21,
    0.3,
    0.41,
    0.56,
    0.78,
    1.2,
  ];
  final lobe = light.lobe;
  final tip = light.tip.dy;
  final ys = [
    -0.05,
    0.06,
    0.15,
    for (final d in const [-0.12, -0.065, -0.022, 0.022, 0.065, 0.12]) lobe + d,
    tip - 0.09,
    tip + 0.03,
    1.05,
  ];
  Offset place(int row, double u) {
    final y = lerpD(ys.first, ys.last, u);
    return Offset(_axis(y) + ss[row], y);
  }

  return surface(
    cols: ys.length,
    rows: ss.length,
    us: [for (final y in ys) (y - ys.first) / (ys.last - ys.first)],
    bg: black,
    smoothColors: false,
    at: place,
    color: (row, _, u) => _heat(light.at(place(row, u))),
  );
}

/// How hot the cooler mass is at [p]: dark in the top right corner, and
/// hazier away from it, more so with more [haze].
double _ember(Offset p, double haze) {
  final r = Offset(
    math.max<double>(0, 1 - p.dx) * _aspect / 0.3,
    math.max<double>(0, p.dy) / 0.25,
  ).distance;
  final t = math.min<double>(1, r / 1.3);
  // Eased out, so the dark keeps to the corner. Near the top of the fire
  // the haze is lit a little more.
  final lit = 0.12 * smooth((0.5 - p.dx) / 0.3) * (1 - smooth(p.dy / 0.3));
  return lerpD(lerpD(0.08, 0.26, haze), lerpD(0.32, 0.62, haze), t * (2 - t)) +
      lit;
}

/// The edge of the cooler mass: down and a little to the left, straight
/// down, round the hook, then along the top of the dark.
final _curl = _Path(
  -0.42,
  0.55,
  (l) =>
      2.05 -
      0.6 * smooth((l + 0.42) / 0.3) -
      1.6 * smooth((l + 0.06) / 0.18) +
      0.4 * smooth((l - 0.14) / 0.3),
  pin: const Offset(0.46, 0.29),
  pinAt: 0.1,
);

/// The cooler mass that curls down from the top right corner and hooks
/// under itself. Across its edge the fire cools into it; behind the edge
/// its rows straighten into a slant across the corner.
OMeshRect _mass(_Light light, double haze) {
  final path = _curl;
  const ls = [
    -0.42,
    -0.3,
    -0.2,
    -0.12,
    -0.06,
    -0.02,
    0.01,
    0.04,
    0.07,
    0.1,
    0.15,
    0.22,
    0.32,
    0.43,
    0.55,
  ];
  // The edge: how far each row sits from the path, into the mass, how far
  // it has cooled from the fire to the mass, and how opaque it is. The
  // cooling starts and stops gently, so the edge leaves no line.
  const edge = [
    (-0.1, 0.0, 0.0),
    (-0.068, 0.14, 0.6),
    (-0.04, 0.38, 1.0),
    (-0.015, 0.72, 1.0),
    (0.01, 0.94, 1.0),
    (0.035, 1.0, 1.0),
  ];
  // Behind the edge: how far each row is on its way to the slant, and how
  // much of the notch it still shows.
  const inner = [(0.33, 0.5), (0.67, 0.15), (1.0, 0.0)];
  const slant = (Offset(0.75, -0.1), Offset(1.25, 0.08));
  const corner = Offset(1.08, -0.08);

  Offset place(int row, double u) {
    final l = path.l(u);
    if (row < edge.length) {
      final d = edge[row].$1;
      // The edge is a wide blur where it comes down from the top, and
      // tight along the belly, on the side of the light.
      final top = lerpD(2.4, 1, smooth((l + 0.25) / 0.3));
      final belly = d < 0 ? lerpD(1, 0.5, smooth((l - 0.05) / 0.15)) : 1.0;
      return path.at(l, d * top * belly);
    }
    if (row == edge.length + inner.length) return corner;
    return Offset.lerp(
      path.at(l, edge.last.$1),
      Offset.lerp(slant.$1, slant.$2, smooth((l + 0.3) / 0.85)),
      inner[row - edge.length].$1,
    )!;
  }

  return surface(
    cols: ls.length,
    rows: edge.length + inner.length + 1,
    us: [for (final l in ls) path.u(l)],
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: place,
    color: (row, _, u) {
      final at = place(row, u);
      // Just behind the edge, round the hook and along the belly, the mass
      // is darker: a notch over the light that turns over the lobe.
      final notch = row < edge.length
          ? 1.0
          : row < edge.length + inner.length
              ? inner[row - edge.length].$2
              : 0.0;
      final l = path.l(u);
      final along = smooth((l + 0.15) / 0.2) * (1 - smooth((l - 0.25) / 0.3));
      final body = _ember(at, haze) * (1 - 0.4 * notch * along);
      if (row >= edge.length) return _heat(body);
      final (_, cool, opacity) = edge[row];
      return fade(_heat(lerpD(light.at(at), body, cool)), opacity);
    },
  );
}

/// The S of the dark at a [curl]: the heading of its wall, and how long it
/// takes to turn into the wall and out of it. More curl leans the wall back
/// until the lobe hangs over the tongue.
({double wall, double turn1, double turn2}) _shape(double curl) => (
      wall: lerpD(-1.25, -2.02, curl),
      turn1: lerpD(0.22, 0.27, curl),
      turn2: lerpD(0.3, 0.35, curl),
    );

/// The edge of the dark: over a crest, down a slope, round the tongue, up
/// the wall and over the lobe.
_Path _edge(double curl) {
  final (:wall, :turn1, :turn2) = _shape(curl);
  const slope = 0.62;
  return _Path(
    -0.85,
    turn1 + turn2 + 0.3,
    (l) =>
        0.02 +
        (slope - 0.02) * smooth((l + 0.31) / 0.33) +
        (wall - slope) * smooth(l / turn1) +
        (0.3 - wall) * smooth((l - turn1) / turn2),
    pin: const Offset(0.56, 0.56),
    pinAt: turn1,
  );
}

/// The dark: everything below [path], the edge for [curl].
OMeshRect _mask(_Path path, _Light light, double curl, double haze) {
  final (:wall, :turn1, :turn2) = _shape(curl);
  final ls = [
    path.from,
    -0.36,
    -0.2,
    -0.08,
    -0.02,
    for (final t in const [0.16, 0.34, 0.52, 0.7, 0.88]) turn1 * t,
    for (final t in const [0.05, 0.18, 0.33, 0.48, 0.63, 0.79, 0.97])
      turn1 + turn2 * t,
    turn1 + turn2 + 0.1,
    path.to,
  ];
  // The rim, the same at every setting: how far each row sits from the
  // edge, towards the light, how hot it is and how opaque.
  const rim = [
    (0.02, 0.8, 0.0),
    (0.0106, 0.72, 0.65),
    (0.004, 0.58, 1.0),
    (-0.0026, 0.47, 1.0),
    (-0.0092, 0.36, 1.0),
  ];
  // Beyond the rim the dark goes on cooling, to black, over a distance set
  // by [reach]: how far each row is, in reaches.
  const tail = [0.22, 0.52, 0.9, 1.4, 2.4];
  final reach = lerpD(0.05, 0.13, haze);
  final parallel = rim.length + tail.length;
  // Round the lobe the edge bends tightly round the dark, so from the
  // bottom of the tongue on the tail is drawn in, enough that no row
  // reaches the middle of that bend.
  final radius = turn2 / (1.5 * (0.3 - wall));
  final tight = math.min<double>(1, 0.8 * radius / (reach * tail.last));

  // How far row [row] is from the edge at [l], towards the light.
  double offset(int row, double l) {
    if (row < rim.length) return rim[row].$1;
    final drawn = lerpD(1, tight, smooth((l - 0.3 * turn1) / (0.7 * turn1)));
    return rim.last.$1 - reach * tail[row - rim.length] * drawn;
  }

  // How hot the dark still is [x] reaches beyond the rim.
  final end = math.exp(-tail.last);
  double cooled(double x) => rim.last.$2 * (math.exp(-x) - end) / (1 - end);

  // Everything further is black: one last row, the one before it pushed a
  // long way off. Both rows are black, so where this strip turns over
  // nothing shows.
  final away = Offset(math.cos(0.6) / _aspect, math.sin(0.6)) * 1.6;

  return surface(
    cols: ls.length,
    rows: parallel + 1,
    us: [for (final l in ls) path.u(l)],
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (row, u) {
      final l = path.l(u);
      return row < parallel
          ? path.at(l, offset(row, l))
          : path.at(l, offset(parallel - 1, l)) + away;
    },
    color: (row, _, u) {
      if (row >= parallel - 1) return black;
      final fire = light.at(path.at(path.l(u), rim.first.$1));
      // The dark side is lit by the fire next to it.
      final spill = lerpD(0.85, 1, smooth((fire - 0.6) / 0.3));
      if (row >= rim.length) {
        return _heat(spill * cooled(tail[row - rim.length]));
      }
      final (d, heat, opacity) = rim[row];
      // The rim is never hotter than the fire behind it.
      return d > 0
          ? fade(_heat(math.min(fire, heat)), opacity)
          : _heat(heat * spill);
    },
  );
}

/// A second wave further down, its back just catching the light.
OMeshRect _swell() {
  double crest(double x) =>
      0.72 + 0.1 * smooth(x / 0.45) - 0.14 * smooth((x - 0.45) / 0.35);
  final glow = _heat(0.11);
  // Out under the lobe the back of the wave is in the dark.
  double lit(double x) => 1 - smooth((x - 0.55) / 0.25);
  return bands([
    Edge((x) => crest(x) - 0.1, (_) => fade(glow, 0)),
    Edge(crest, (x) => fade(glow, lit(x))),
    Edge((x) => crest(x) + 0.07, (_) => black),
    Edge.flat(1.1, black),
  ]);
}
