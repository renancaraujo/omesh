import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;

// Everything is laid out in picture widths, so circles stay round: the
// ball, the circle the crest of the ring runs along, and the dip in the
// light beside the ball, which sits off the middle of that circle.
const _ball = Offset(0.396, 0.995);
const _r = 0.1625;
const _hole = Offset(0.61, 0.95);
const _crest = Offset(0.52, 0.81);
const _crestR = 0.365;

/// From the layout to the picture.
Offset _place(Offset p) => Offset(p.dx, p.dy * _aspect);

Offset _dir(double radians) => Offset(math.cos(radians), math.sin(radians));

double _deg(double degrees) => degrees * math.pi / 180;

double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

/// How far the crest of the ring is from the middle of the dip, looking
/// along [dir].
double _reach(Offset dir) {
  final o = _hole - _crest;
  final along = _dot(o, dir);
  return -along + math.sqrt(along * along - _dot(o, o) + _crestR * _crestR);
}

Color _backdrop(Offset p) => mix(
      const C(0xff120504),
      const C(0xff223434),
      bell((p - const Offset(-0.05, -0.1)).distance, 0.42),
    );

// From the dark outside of the ring, through the red of the dip, to the
// gold of the crest.
const _heat = [
  C(0xff3a0f0a),
  C(0xff68140a),
  C(0xffa01907),
  C(0xffcb2205),
  C(0xffda3403),
  C(0xffdd4803),
  C(0xffde5d03),
  C(0xffde7403),
  C(0xffe29206),
];

/// The ring of light, [girth] times as big around the ball.
///
/// Inside the crest, rows are the crest drawn smaller around the dip.
/// Outside it they are ovals that grow and drift upwards, so the light
/// falls off quickly below the ring and slowly above it.
OMeshRect _ring(double girth) {
  const inside = [0.0, 0.2, 0.4, 0.6, 0.78, 0.92, 1.0];
  const outside = [0.1, 0.22, 0.34, 0.46, 0.58, 0.7, 0.82, 0.94, 1.1, 1.35];
  const far = 2.8;
  final rows = inside.length + outside.length + 1;

  Offset oval(Offset dir, double out) {
    // Where this column crosses the crest, as seen from its middle.
    final n = (_hole + dir * _reach(dir) - _crest) / _crestR;
    // It reaches furthest towards the top right corner.
    final o =
        out * (1 + 0.2 * bell(turn(math.atan2(n.dy, n.dx), _deg(-35)), 0.5));
    return _crest +
        const Offset(0.02, -0.11) * o +
        Offset(n.dx * (_crestR + 0.4 * o), n.dy * (_crestR + 0.42 * o));
  }

  Offset at(int row, double u) {
    final dir = _dir(tau * u);
    final p = row < inside.length
        ? _hole + dir * (_reach(dir) * inside[row])
        : oval(dir, row == rows - 1 ? far : outside[row - inside.length]);
    return _ball + (p - _ball) * girth;
  }

  // A column every 30 degrees, and every 15 through the cold corner, where
  // the light changes quickly along the rows too.
  final turns = [
    for (var a = 0; a < 180; a += 30) a,
    for (var a = 180; a < 270; a += 15) a,
    for (var a = 270; a <= 360; a += 30) a,
  ];

  return surface(
    cols: turns.length,
    rows: rows,
    us: [for (final t in turns) t / 360],
    closed: true,
    // Straight blends from row to row. The usual smoothstep would level
    // the colour off at every row, and a soft glow would show its rows as
    // bands.
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (row, u) => _place(at(row, u)),
    color: (row, _, u) {
      final p = at(row, u);
      if (row == rows - 1) return _backdrop(p);
      Color lit(double heat, [double left = 1]) => mix(
            _backdrop(p),
            ramp(_heat, 0.5 + 0.5 * heat),
            left,
          );
      final dir = _dir(tau * u);
      // The crest is at its most golden towards the lower right, and at
      // its reddest over the top.
      final gold =
          lerpD(0.78, 1, smooth((_dot(dir, _dir(_deg(25))) - 0.1) / 0.8)) -
              0.2 * smooth((_dot(dir, _dir(_deg(290))) - 0.3) / 0.7) +
              0.14 * bell(turn(tau * u, _deg(230)), 0.38);
      if (row < inside.length) {
        // Up from the red of the dip to the crest, or to a plateau where
        // the crest is far away.
        final reach = _reach(dir);
        final rise = smooth(reach * inside[row] / math.min(reach, 0.3));
        return lit(lerpD(-0.14, gold, rise));
      }
      final out = outside[row - inside.length];
      // Below the ball, where the crest is hidden behind its edge, the
      // light drops away from that edge at once instead of easing off.
      final below = 0.7 * bell(turn(tau * u, _deg(150)), 0.4);
      final rest = 1.0 - math.min(out, 1.0);
      final drop = lerpD(smooth(out), 1 - rest * rest, below);
      // Towards the top left corner the light gives way to the cold dark
      // soon after the crest, so the corner follows the ring round.
      final cold =
          bell(turn(tau * u, _deg(215)), 0.42) * smooth((out - 0.05) / 0.55);
      return lit(
        lerpD(gold, -1, drop),
        (1 - smooth((out - 0.6) / 0.95)) * (1 - cold),
      );
    },
  );
}

/// A soft streak of pale light, [long] either way along from [center] and
/// [short] either way across, at full [strength] over [core] of its length
/// and [coreWidth] of its width. It runs towards [lean] or, given a
/// [pivot], round the circle about it. With [taper] it narrows towards
/// its far end.
///
/// A plain four by four grid: one patch fades each edge, by the
/// smoothstep. Unlike a round glow, no patch is pinched to a point, which
/// is where a pale glow over colour can leave a stray bright pixel.
OMeshRect _streak(
  Offset center,
  Color color,
  double strength, {
  required double long,
  required double short,
  double lean = 0,
  Offset? pivot,
  double core = 0.05,
  double coreWidth = 0.05,
  double taper = 0,
}) {
  final along = [-1.0, -core, core, 1.0];
  final across = [-1.0, -coreWidth, coreWidth, 1.0];
  Offset at(double a, double s) {
    final wide = short * (1 - taper * a);
    if (pivot == null) {
      final d = _dir(lean);
      return center + d * (a * long) + Offset(-d.dy, d.dx) * (s * wide);
    }
    final o = center - pivot;
    final angle = math.atan2(o.dy, o.dx) + a * long / o.distance;
    return pivot + _dir(angle) * (o.distance + s * wide);
  }

  bool rim(int i, int n) => i == 0 || i == n - 1;
  return surface(
    cols: along.length,
    rows: across.length,
    us: [for (final a in along) (a + 1) / 2],
    space: OMeshColorSpace.linear,
    at: (row, u) => _place(at(u * 2 - 1, across[row])),
    color: (row, col, _) => fade(
      color,
      rim(row, across.length) || rim(col, along.length) ? 0 : strength,
    ),
  );
}

/// The ball at [n], a point of the unit disc: black, warm on the far side,
/// with teal coming up towards the lower left limb and grey towards the
/// shoulder under the bloom. Each grows in a straight line from the
/// middle, so the straight blends between rows draw it without a crease.
Color _shade(Offset n, double bloom) {
  final base = mix(
    const C(0xff240b08),
    const C(0xff12191a),
    (_dot(n, _dir(_deg(165))) + 1) / 2,
  );
  final r = n.distance;
  final angle = math.atan2(n.dy, n.dx);
  final teal = r * bell(turn(angle, _deg(148)), 0.6);
  final lit = r * bell(turn(angle, _deg(238)), 0.6);
  return mix(
    mix(base, const C(0xff0a4a4a), 0.95 * teal),
    const C(0xff5e6a68),
    0.35 * bloom * lit,
  );
}

/// The ball: sharp where its rows sit a hair apart, lower left, and out of
/// focus where they spread, over the top and down the right.
OMeshRect _sphere(double bloom) {
  // The blur, from its inner edge to its outer one: where each row sits
  // across it, and how much of the ball is left there. The steps follow a
  // smoothstep closely enough that the rows do not show.
  const across = [-1.0, -0.6, -0.3, 0.0, 0.3, 0.6, 1.0];
  const cover = [1.0, 0.896, 0.718, 0.5, 0.282, 0.104, 0.0];
  const blur = 0.5;

  double soft(double angle) {
    // Sharp from five o'clock round to nine; from there the blur grows
    // over the top and, faster, along the bottom, and is full all the way
    // round the far side.
    final off = turn(angle, _deg(135));
    final t =
        off > 0 ? (off - _deg(48)) / _deg(85) : (-off - _deg(48)) / _deg(90);
    return lerpD(0.012, blur, smooth(t));
  }

  // Down the right, against the red of the dip, the blur is narrower than
  // over the top.
  double shadow(double angle) => bell(turn(angle, _deg(10)), 0.7);

  double radius(int row, double angle) {
    final w = soft(angle);
    final middle = 1 - 0.06 * w * shadow(angle);
    final half = w * (1 - 0.15 * shadow(angle));
    return switch (row) {
      0 => 0,
      1 => 0.3,
      _ => middle + half * across[row - 2],
    };
  }

  return surface(
    cols: 25,
    rows: across.length + 2,
    closed: true,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (row, u) => _place(_ball + _dir(tau * u) * (_r * radius(row, tau * u))),
    color: (row, _, u) {
      final angle = tau * u;
      final n = _dir(angle) * math.min(1, radius(row, angle));
      return fade(_shade(n, bloom), row < 2 ? 1 : cover[row - 2]);
    },
  );
}

final GalleryEntry donutEntry = stillLayers(
  'Transit',
  'A soft ring whose rows follow its crest, blended in straight lines so '
      'no row shows. The ball is sharp where its rows sit a hair apart and '
      'out of focus where they spread; a pale band bent along the ring, and '
      'a tongue of it, make the bloom.',
  (k) {
    final bloom = k[0];
    final girth = k[1];
    // More bloom is brighter and also spills further.
    final spill = 0.55 + 0.5 * bloom;
    return [
      _ring(girth),
      // The red of the dip, deepest around the ball's right side: a round
      // glow whose middle sits under the ball's soft edge and whose ends
      // join along a line pointing into the ball.
      polar(
        segments: 8,
        rings: 3,
        start: _deg(194),
        squash: _aspect,
        space: OMeshColorSpace.linear,
        center: (_) => _place(_ball + const Offset(0.12, 0.03)),
        radius: (ring, _) => const [0.0, 0.35, 1.0][ring] * 0.21,
        color: (ring, _, __) => fade(const C(0xffc41d04), ring == 2 ? 0 : 0.9),
      ),
      // The bloom: a wide band along the ring's upper left, and a tongue
      // of it running down onto the ball's shoulder.
      _streak(
        const Offset(0.142, 0.49),
        const C(0xffdcd2d2),
        0.84 * bloom,
        pivot: const Offset(0.66, 0.9),
        long: 0.58 * spill,
        short: 0.34 * spill,
        core: 0.3,
        coreWidth: 0.15,
      ),
      _streak(
        _ball + const Offset(-0.12, -0.125),
        const C(0xffd8d6dc),
        0.95 * bloom,
        lean: _deg(102),
        long: 0.32 * spill,
        short: 0.165,
        taper: 0.45,
      ),
      _sphere(bloom),
    ];
  },
  knobs: const [
    Knob('Bloom', 0.9, min: 0.6),
    Knob('Girth', 1, min: 0.9, max: 1.3),
  ],
  aspect: _aspect,
);
