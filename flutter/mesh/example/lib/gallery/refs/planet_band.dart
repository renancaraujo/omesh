import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';

/// Height of the picture in widths.
const double _h = 16 / 9;

/// The point on the limb that stays put when the curve changes, in widths
/// (left of the middle, about two thirds of the way down), and the
/// direction from the centre of the body out through it: up and to the
/// left, in radians.
const _crest = Offset(0.374, 1.243);
const _crestAngle = 4.0;

// The body and its rim, from black to hot orange.
const _deep = C(0xff060102);
const _body = C(0xff140304);
const _ember = C(0xff5a1206);
const _rust = C(0xff98290b);
const _burnt = C(0xffcc4a18);
const _orange = C(0xfff97d22);
const _amber = C(0xfff8a65a);
const _peach = C(0xfffad9b4);

// The glow.
const _cream = C(0xffe8d8bf);
const _white = C(0xfffffcf4);

// The sky, from dark to light.
const _navy = C(0xff0a1a5c);
const _royal = C(0xff1a5cd2);
const _powder = C(0xff84acf2);
const _ice = C(0xffc0d8ff);
const _mist = C(0xffcfd8e6);
const _pale = C(0xffe2dfd8);
const _warm = C(0xffede5d3);

/// The colour right at the limb, where the body rows end and the orange
/// begins.
final Color _edge = mix(_body, _ember, 0.6);

/// Where along the limb the glow is hottest and widest, in widths past
/// the crest.
const _peak = 0.08;

/// Where the glow has faded into blue, in widths of glow past its core.
const _tail = 2.4;

/// How far into the glow its core runs, in the same units; past it the
/// rows space out by the haze instead.
const _knee = 0.6;

/// One row of the picture: how far out from the limb it sits, and its
/// colour, both by `l`, the distance along the limb from the crest.
typedef _Row = (double Function(double l) d, Color Function(double l) color);

/// How much of the glow is left [x] widths of glow out from its core: a
/// broad core plus a long faint tail, the way an overexposed photo blooms.
/// It reaches zero at [_tail].
double _bloom(double x) {
  double raw(double x) =>
      0.6 * math.exp(-(x / 1.1) * (x / 1.1)) +
      0.4 * math.exp(-math.pow(x / 1.3, 1.5).toDouble());
  return (raw(x) - raw(_tail)) / (1 - raw(_tail));
}

/// Mixes [a] and [b] in linear light, the way light adds up, so a glow
/// fading into blue stays luminous instead of going grey halfway.
Color _light(Color a, Color b, double t) {
  double channel(double x, double y) {
    final mixed = (1 - t) * math.pow(x, 2.2) + t * math.pow(y, 2.2);
    return math.pow(mixed, 1 / 2.2).toDouble();
  }

  return Color.from(
    alpha: 1,
    red: channel(a.r, b.r),
    green: channel(a.g, b.g),
    blue: channel(a.b, b.b),
  );
}

/// The blue right outside the glow at [l] along the limb: bright around
/// the crest, deepening down towards the bottom left, where the glow has
/// died away.
Color _base(double l) => mix(_royal, _navy, 0.8 * smooth((0.02 - l) / 0.4));

/// The sky [q] rows past the glow, at [l] along the limb: bright blue (see
/// [_base]), a broad ring of navy, then saturated blue paling through mist
/// into a warm top.
Color _sky(double q, double l) {
  const at = [0.0, 0.17, 0.26, 0.38, 0.49, 0.59, 0.7, 1.3];
  final stops = [_base(l), _navy, _navy, _royal, _powder, _mist, _pale, _warm];
  for (var i = at.length - 2; i >= 0; i--) {
    if (q >= at[i]) {
      return mix(stops[i], stops[i + 1], (q - at[i]) / (at[i + 1] - at[i]));
    }
  }
  return stops.first;
}

final GalleryEntry planetBandEntry = still(
  'Dawnline',
  'Rows that follow the edge of a dark body off the corner: an orange rim '
      'that thickens down the curve, a near-white glow that blooms past the '
      'crest and dies away down the left, a broad navy ring and a pale top. '
      'Each row takes its colour from a falloff curve and rows blend '
      'linearly, so nothing rings.',
  (k) {
    // Curve turns the body about the crest, from a gentle arc (radius 1.5
    // widths) to a tight dome (0.8). Glow scales the glow's width.
    final radius = 1 / lerpD(0.42, 1.25, k[0]);
    final glow = lerpD(0.35, 1.65, k[1]);
    final c =
        _crest - Offset(math.cos(_crestAngle), math.sin(_crestAngle)) * radius;

    // Distance along the limb from the crest, in widths: positive towards
    // the right edge (about 0.7 away), negative down towards the bottom
    // left (about 0.6 away).
    double along(double a) => radius * (a - _crestAngle);

    // The orange is thin and hot at the right edge, broad and deeper down
    // the left.
    double rim(double l) => 0.035 + 0.1 * smooth((0.75 - l) / 1.5);
    double hot(double l) => smooth((l + 0.5) / 1.1);
    Color burnt(double l) => mix(_rust, _burnt, hot(l));
    Color orange(double l) => mix(_burnt, _orange, hot(l));

    // The glow has one hot centre just past the crest. Down the left it
    // fades fast, in whiteness and in strength, so the orange meets
    // nearly bare blue at the bottom left; towards the right only its
    // whiteness eases and the edge stays hot.
    double heat(double l) =>
        l < _peak ? smooth((l + 0.38) / 0.43) : bell(l - _peak, 0.5);
    double strength(double l) =>
        l < _peak ? 0.15 + 0.85 * heat(l) : 0.8 + 0.2 * heat(l);
    Color core(double l) => mix(_cream, _white, heat(l));
    Color shine(double x, double l) => _light(
          _base(l),
          // Cream near the core, ice blue out in the tail.
          mix(_ice, core(l), smooth((_bloom(x) - 0.3) / 0.65)),
          _bloom(x) * strength(l),
        );

    // The core of the glow is widest just past the crest and pinches
    // both ways, faster down the left. Its tail is about half as wide at
    // the crest, but draws out into a pale haze towards the right edge,
    // where the core is only a sliver.
    double width(double l) =>
        0.025 + 0.11 * bell(l - _peak, l < _peak ? 0.26 : 0.3);
    double haze(double l) =>
        0.45 * width(l) + 0.065 * smooth((l - 0.15) / 0.45);
    // From the orange to the core, then [x] widths of glow out from it,
    // for a glow [g] times the usual width.
    double feather(double l, double g) => 0.03 + 0.3 * g * width(l);
    double shineAt(double x, double l, double g) {
      final inner = width(l) * math.min(x, _knee);
      final outer = haze(l) * math.max(0.0, x - _knee);
      return rim(l) + feather(l, g) + g * (inner + outer);
    }

    // Where the glow has faded into blue.
    double shell(double l, double g) => shineAt(_tail, l, g);

    // Past the glow the rows first follow its edge, so the navy hugs it,
    // then settle into true circles around the body, out from where the
    // glow reaches furthest, so the pale top arcs like the rest. They
    // leave room for at least the usual glow, so a narrower one leaves
    // more bright blue instead of pulling the whole sky down.
    final room = math.max<double>(glow, 1);
    final dome = shell(_peak, room);
    double sky(double q, double l) =>
        lerpD(shell(l, glow), dome, smooth(q / 0.6)) + 0.75 * q;

    final rows = <_Row>[
      // The body: black in the middle, warming to ember at the edge.
      for (final d in [-0.97 * radius, -0.5 * radius, -0.22])
        ((_) => d, (_) => mix(_body, _deep, smooth(-d / 0.6))),
      for (final u in const [-1.2, -0.55, -0.2, 0.0])
        (
          (l) => u * rim(l),
          (_) => mix(_body, _ember, 0.6 * math.exp(u * 1.9)),
        ),
      // The limb: dark to burnt orange quickly, then on to full orange.
      for (final u in const [0.1, 0.2, 0.3])
        ((l) => u * rim(l), (l) => mix(_edge, burnt(l), smooth(u / 0.3))),
      for (final u in const [0.65, 1.0])
        (
          (l) => u * rim(l),
          (l) => mix(burnt(l), orange(l), smooth((u - 0.3) / 0.7)),
        ),
      // A short feather from the orange into the core: through amber and
      // peach where the glow is hot, straight across where it is dim.
      for (final (p, t) in const [(0.25, 0.22), (0.5, 0.5), (0.75, 0.8)])
        (
          (l) => rim(l) + p * feather(l, glow),
          (l) => mix(
                mix(orange(l), shine(0, l), t),
                ramp([orange(l), _amber, _peach, shine(0, l)], t),
                heat(l),
              ),
        ),
      // The glow, falling off into blue.
      for (final x in const [0.0, 0.15, 0.35, 0.6, 0.9, 1.2, 1.55, 1.95])
        ((l) => shineAt(x, l, glow), (l) => shine(x, l)),
      for (final q in const [
        0.0, 0.06, 0.12, 0.17, 0.22, 0.28, 0.35, 0.43, 0.52, 0.62, 0.73, //
        0.86, 1.0, 1.2, 1.5, 2.0,
      ])
        ((l) => sky(q, l), (l) => _sky(q, l)),
    ];

    // The arc spans every corner of the frame plus a margin. The centre
    // of the body is always below the frame, so the corners' angles all
    // lie in the upper half turn and never wrap past zero.
    double angle(Offset p) {
      final a = math.atan2(p.dy - c.dy, p.dx - c.dx);
      return a < 0 ? a + tau : a;
    }

    final corners = [
      angle(Offset.zero),
      angle(const Offset(1, 0)),
      angle(const Offset(0, _h)),
      angle(const Offset(1, _h)),
    ];
    final a0 = corners.reduce(math.min) - 0.08;
    final a1 = corners.reduce(math.max) + 0.08;

    return surface(
      cols: 11,
      rows: rows.length,
      // Dense rows, each with its colour already shaped, blended linearly:
      // the falloff follows the rows instead of easing at each one, which
      // is what would show as rings.
      smoothColors: false,
      at: (row, u) {
        final a = lerpD(a0, a1, u);
        final r = radius + rows[row].$1(along(a));
        return Offset(
          c.dx + r * math.cos(a),
          (c.dy + r * math.sin(a)) / _h,
        );
      },
      color: (row, col, u) => rows[row].$2(along(lerpD(a0, a1, u))),
    );
  },
  knobs: const [
    Knob('Curve', 0.6, min: 0.3),
    Knob('Glow', 0.5, min: 0.15),
  ],
  aspect: 1 / _h,
);
