import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 3 / 4;

// Everything is measured in half-widths of the capsule, from the middle of
// its round foot, y downwards.
const _cx = 0.5;
const _cy = 0.666;
const _hw = 0.25;

Offset _place(double x, double y) =>
    Offset(_cx + x * _hw, _cy + y * _hw * _aspect);

const double _deg = math.pi / 180;

/// Walks through [stops], each a position and a color, at [t].
Color _along(List<(double, Color)> stops, double t) {
  if (t <= stops.first.$1) return stops.first.$2;
  for (var i = 1; i < stops.length; i++) {
    final (b, cb) = stops[i];
    if (t <= b) {
      final (a, ca) = stops[i - 1];
      return mix(ca, cb, (t - a) / (b - a));
    }
  }
  return stops.last.$2;
}

// The sphere, and how far on either side of its rim the dark turns light.
const _sphere = 0.86;
const _rimSoft = 0.17;

// How far below the middle of the foot the sphere sits at Rise 0.
const _low = 0.2;

// How far up the sides of the sphere the cool colors climb.
const _bowl = 0.75;

// Inside the sphere and everywhere below it, from the crown down.
const List<(double, Color)> _cool = [
  (0.0, C(0xff16032c)),
  (0.27, C(0xff15023c)),
  (0.41, C(0xff1f0157)),
  (0.54, C(0xff270274)),
  (0.68, C(0xff310495)),
  (0.81, C(0xff3705b4)),
  (0.95, C(0xff3a13d2)),
  (1.08, C(0xff3836e2)),
  (1.22, C(0xff375df0)),
  (1.35, C(0xff3587f7)),
  (1.49, C(0xff34b4fb)),
  (1.62, C(0xff38ddfd)),
  (1.74, C(0xff52eefe)),
  (1.86, C(0xff74f6fe)),
  (2.0, C(0xffa8fcfd)),
  (2.2, C(0xffe8fefe)),
  (2.5, white),
];

// Above the sphere, by distance from its rim.
const List<(double, Color)> _warm = [
  (0.0, C(0xff8a0414)),
  (0.12, C(0xffb0070e)),
  (0.26, C(0xffe03c08)),
  (0.39, C(0xfff27000)),
  (0.53, C(0xfff9a002)),
  (0.66, C(0xfffbc222)),
  (0.8, C(0xfffcd838)),
  (0.93, C(0xfffdea44)),
  (1.07, C(0xfffdf45a)),
  (1.2, C(0xfffcf978)),
  (1.3, C(0xfffcfc90)),
  (1.41, C(0xfffcffb4)),
  (1.52, C(0xfffdfec6)),
  (1.62, C(0xfffefed8)),
  (1.73, C(0xfffefee4)),
  (1.84, C(0xfffefef0)),
  (2.06, white),
];

// Round the rim, by angle from the top: right against it, and a little way
// out from it.
const _haloDeep = [
  (10.0, C(0xffa8060f)),
  (25.0, C(0xffb80a24)),
  (38.0, C(0xffc40d4c)),
  (48.0, C(0xffd0168c)),
  (56.0, C(0xffd014b8)),
  (64.0, C(0xffb414d0)),
  (72.0, C(0xff8a24dc)),
  (82.0, C(0xff4060ec)),
  (95.0, C(0xff3890f4)),
];
const _haloLight = [
  (10.0, C(0xffe85010)),
  (25.0, C(0xfff05a18)),
  (38.0, C(0xfff86a30)),
  (46.0, C(0xfffa5c70)),
  (52.0, C(0xfff840b4)),
  (58.0, C(0xfff236d4)),
  (64.0, C(0xffe040e8)),
  (72.0, C(0xffc84cec)),
  (82.0, C(0xff9090f8)),
  (95.0, C(0xff60cefc)),
];

/// The color at [x], [y] from the middle of the sphere. [lift] is how far
/// the sphere has risen from the middle of the foot.
Color _field(double x, double y, double lift) {
  final r = math.sqrt(x * x + y * y);
  final deg = math.atan2(x.abs(), -y) / _deg;
  final sin = math.sin(deg * _deg);

  // One gradient from the crown down to the foot, climbing at the sides. It
  // stretches as the sphere rises, so the foot keeps its bright cyan.
  final s =
      (y + _sphere) * (1 + _sphere) / (1 + _sphere + lift) + _bowl * x * x;
  final cool = _along(_cool, s);

  // The dark is a little wider than tall, and fades out over a longer way
  // at the shoulders.
  final rim = _sphere + 0.07 * sin * sin;
  final soft = _rimSoft * (1 + 0.4 * sin * sin);

  // Warm colors by distance from the rim, further along at the sides so the
  // glow rises in a column. Near the rim they move with the sphere; far up
  // they stay where they are, so a rising sphere squeezes the orange.
  final out = math.max<double>(0, r - rim);
  final t = out * (1 + 0.75 * sin * sin);
  final warm = _along(_warm, t + lift * smooth(t / 0.9));

  // A band of crimson, magenta and violet round the rim: deep against it,
  // lighter further out (sooner at the shoulders), then giving way to the
  // warm colors above and to the cool ones below.
  final lighter = lerpD(0.3, 0.18, smooth((deg - 40) / 15));
  final halo = mix(
    _along(_haloDeep, deg),
    _along(_haloLight, deg),
    smooth((out - 0.02) / lighter),
  );
  final glow = smooth((deg - 10) / 30) * (1 - smooth((out - 0.2) / 0.35));
  final lit = mix(mix(warm, halo, glow), cool, smooth((deg - 72) / 30));
  return mix(cool, lit, smooth((r - rim + soft) / (2 * soft)));
}

const _rings = [
  0.0, 0.25, 0.47, 0.62, 0.72, 0.8, 0.86, 0.92, 0.98, 1.05, 1.13, 1.23, //
  1.35, 1.5, 1.68, 1.9, 2.17, 2.5, 2.95, 4.0,
];
const _angles = [
  0.0, 14.0, 28.0, 40.0, 50.0, 58.0, 66.0, 74.0, 83.0, 94.0, 110.0, //
  132.0, 156.0,
];

OMeshRect _light(double lift) {
  final us = [
    for (final a in _angles) a / 360,
    0.5,
    for (final a in _angles.reversed) (360 - a) / 360,
  ];
  Offset local(int ring, double u) {
    final r = _rings[ring];
    final a = u * tau;
    return Offset(r * math.sin(a), -r * math.cos(a));
  }

  return surface(
    cols: us.length,
    rows: _rings.length,
    us: us,
    closed: true,
    bg: white,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (ring, u) {
      final p = local(ring, u);
      return _place(p.dx, p.dy - lift);
    },
    color: (ring, _, u) {
      if (ring == _rings.length - 1) return white;
      final p = local(ring, u);
      return _field(p.dx, p.dy, lift);
    },
  );
}

// The capsule's straight sides run from the middle of the foot up to the
// middle of the top cap.
const _top = 1.7;

// How far the card goes from clear to white, on each side of the outline:
// the same down both sides and round the foot; at the very top, further.
const _sideSoft = 0.13;
const _capIn = 0.45;
const _capOut = 0.7;

// The card's outer edge, well outside the picture.
const _far = 5.0;

/// A white card over the light with a capsule-shaped hole in it, which goes
/// from clear to white across a band around the outline.
OMeshRect _card(double blur) {
  const length = 2 * _top + 2 * math.pi;
  // The arc length along the outline where each column sits: on the joins
  // between sides and caps, and spread round the caps.
  final us = [
    0.0,
    _top,
    for (var i = 1; i < 4; i++) _top + math.pi * i / 4,
    _top + math.pi,
    2 * _top + math.pi,
    for (var i = 1; i < 6; i++) 2 * _top + math.pi + math.pi * i / 6,
    length,
  ].map((a) => a / length).toList();

  Offset at(int ring, double u) {
    final a = (u % 1) * length;
    // A point on the outline, its outward normal, and how far over the top
    // cap it is (0 at its ends, 1 at the top).
    final double x;
    final double y;
    final double nx;
    final double ny;
    final double over;
    if (a < _top) {
      (x, y, nx, ny, over) = (1, a - _top, 1, 0, 0);
    } else if (a < _top + math.pi) {
      final g = a - _top;
      (nx, ny) = (math.cos(g), math.sin(g));
      (x, y, over) = (nx, ny, 0);
    } else if (a < 2 * _top + math.pi) {
      (x, y, nx, ny, over) = (-1, _top + math.pi - a, -1, 0, 0);
    } else {
      final g = a - 2 * _top;
      (nx, ny) = (math.cos(g), math.sin(g));
      (x, y, over) = (nx, ny - _top, ny * ny);
    }
    final d = switch (ring) {
      0 => -lerpD(_sideSoft, _capIn, over) * blur,
      1 => lerpD(_sideSoft, _capOut, over) * blur,
      _ => _far - 1,
    };
    return _place(x + nx * d, y + ny * d);
  }

  return surface(
    cols: us.length,
    rows: 3,
    us: us,
    closed: true,
    // Fading to clear goes grey in the other color spaces.
    space: OMeshColorSpace.linear,
    at: at,
    color: (ring, _, __) => ring == 0 ? fade(white, 0) : white,
  );
}

final GalleryEntry capsuleEntry = stillLayers(
  'Nightcap',
  'A ring mesh round a dark sphere, warm above, cool below and magenta at '
      'the shoulders, seen through a white card with a soft, capsule-shaped '
      'hole.',
  (k) => [_light(k[0] - _low), _card(k[1])],
  knobs: const [
    Knob('Rise', 0.2, min: 0, max: 0.6),
    Knob('Blur', 1, min: 0.6, max: 1.6),
  ],
  aspect: _aspect,
);
