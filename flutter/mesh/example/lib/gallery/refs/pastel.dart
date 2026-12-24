import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

final GalleryEntry pastelEntry = animated(
  'Sorbet',
  'A fine grid of straight patches that never moves; each vertex mixes a '
      'pale ground, soft glows, a blue floor and a dark corner in OKLab. The '
      'colours slowly wander and trade hues with their neighbours.',
  _build,
  knobs: const [Knob('Drift', 0.7, min: 0.2)],
  aspect: _aspect,
);

// The mesh is only a fine, straight grid: the picture is all in its vertex
// colours. Each vertex samples a colour field built in four coats:
// - a pale ground from sky at the top to periwinkle at the bottom, fanned so
//   the lilac climbs toward the right lower down;
// - soft glows on top of it: sky in the top corners, the pink bloom over a
//   wider pink-lilac halo, pale haze and lilac on the right, coral and hot
//   pink in from the left edge;
// - a blue floor whose soft top rises toward the right;
// - a dark corner at the bottom left: navy at the core, turning plum going
//   up and deep blue going right, fading out by distance.
// Over time every glow and ramp stop wanders a little and trades its hue
// for two neighbouring ones. Ramps are smooth cubics, so no colour lingers
// at a stop and forms a band. The colour math (OKLab, a chroma-keeping mix,
// a gentle way back into sRGB) is at the bottom.

const double _aspect = 3 / 4;
const _cols = 15;
const _rows = 22;

/// A colour at a place along a ramp: its home hue first, then the two hues
/// it trades with.
typedef _Stop = (double, List<Color>);

/// The ground, top to bottom.
const _ground = <_Stop>[
  (0.00, [C(0xff6ad4fc), C(0xff7ee0f6), C(0xff6ac0fc)]),
  (0.09, [C(0xffa6d0f8), C(0xff9edaf8), C(0xffb4c8f8)]),
  (0.19, [C(0xffcec4f6), C(0xffc4ccf8), C(0xffdcbef4)]),
  (0.31, [C(0xffe6c6ee), C(0xffeec8e6), C(0xffdcc8f4)]),
  (0.45, [C(0xfff6c8da), C(0xfffccdd0), C(0xffeec8e8)]),
  (0.60, [C(0xfff2aad6), C(0xfffaaccc), C(0xffe4aae8)]),
  (0.74, [C(0xffcc96e0), C(0xffdc94d8), C(0xffb89cee)]),
  (0.88, [C(0xff9c98ee), C(0xffac94e8), C(0xff8aa4f4)]),
];

/// The floor, left to right along the bottom.
const _floor = <_Stop>[
  (0.20, [C(0xff23488e), C(0xff283c94), C(0xff1e5490)]),
  (0.42, [C(0xff2468b6), C(0xff2e5cc0), C(0xff1e7ab8)]),
  (0.62, [C(0xff52aae2), C(0xff44b8e8), C(0xff6aa0ee)]),
  (0.80, [C(0xff66c0f8), C(0xff56c8f6), C(0xff80b0fa)]),
  (1.00, [C(0xff4eaafc), C(0xff40c2fa), C(0xff64a2fa)]),
];

/// The dark corner, outward from it: going up the left edge...
const _plum = <_Stop>[
  (0.05, [C(0xff2a2253), C(0xff2c1e5a), C(0xff30204e)]),
  (0.16, [C(0xff70226a), C(0xff642478), C(0xff7c2064)]),
  (0.27, [C(0xffbc2a88), C(0xffaa2e98), C(0xffc82a7c)]),
  (0.38, [C(0xffe23292), C(0xffd034a4), C(0xffee3680)]),
];

/// ...and going right along the bottom.
const _deep = <_Stop>[
  (0.05, [C(0xff2a2253), C(0xff262658), C(0xff2c204e)]),
  (0.16, [C(0xff2a346e), C(0xff302c78), C(0xff243c6c)]),
  (0.27, [C(0xff254a8c), C(0xff2e4096), C(0xff1e5688)]),
  (0.38, [C(0xff2462a8), C(0xff3058b0), C(0xff1c70a8)]),
];

/// A soft light.
class _Glow {
  const _Glow(
    this.x,
    this.y,
    this.sx,
    this.sy,
    this.beat,
    this.hues, {
    this.strength = 1,
    this.drop = 1,
  });

  /// Where it sits.
  final double x;
  final double y;

  /// How far it reaches (one sigma), as a fraction of the width and of the
  /// height.
  final double sx;
  final double sy;

  /// Glows on the same beat trade hues in step.
  final int beat;

  /// Its home hue first, then the two hues it trades with.
  final List<Color> hues;

  /// How much of what is under it it covers, at its middle.
  final double strength;

  /// How much further it reaches below its middle than above it.
  final double drop;
}

const _glows = [
  // Sky in the two top corners.
  _Glow(-0.04, -0.05, 0.28, 0.14, 0, [
    C(0xff2cc4fc),
    C(0xff30d4f4),
    C(0xff40b0fc),
  ]),
  _Glow(1.06, -0.02, 0.26, 0.19, 1, [
    C(0xff58bcfc),
    C(0xff60d4f6),
    C(0xff78a8fc),
  ]),
  // The pink bloom over a wider pink-lilac halo. The bloom and the coral warm
  // and cool together, so the bloom always stays the cooler of the two.
  _Glow(0.5, 0.34, 0.36, 0.15, 2, strength: 0.5, [
    C(0xffe6b8ee),
    C(0xfff0bce4),
    C(0xffd8baf6),
  ]),
  _Glow(0.5, 0.3, 0.155, 0.105, 3, drop: 1.45, [
    C(0xffff98e0),
    C(0xffffa4c8),
    C(0xffd898f4),
  ]),
  // Pale haze on the right.
  _Glow(1.06, 0.36, 0.3, 0.17, 4, strength: 0.9, [
    C(0xffe4e8f6),
    C(0xffdaf0fa),
    C(0xfff6e2ee),
  ]),
  // Orchid low in the middle, lilac on the right below the haze.
  _Glow(0.62, 0.68, 0.32, 0.12, 5, strength: 0.6, [
    C(0xffe69cdc),
    C(0xfff2a2cc),
    C(0xffd0a2ee),
  ]),
  _Glow(1.06, 0.56, 0.24, 0.15, 6, strength: 0.6, [
    C(0xffcaaaee),
    C(0xffd8a8e6),
    C(0xffb0aaf4),
  ]),
  // Coral and hot pink glowing in from the left edge.
  _Glow(-0.14, 0.56, 0.36, 0.12, 3, [
    C(0xffff8c72),
    C(0xffffa05a),
    C(0xffff8080),
  ]),
  _Glow(-0.14, 0.76, 0.34, 0.095, 7, [
    C(0xffff3c90),
    C(0xffff4078),
    C(0xffff42b0),
  ]),
];

/// The corner the dark is centred on, just outside the picture.
const _corner = Offset(-0.06, 1.06);

final List<List<_Lab>> _groundLabs = _labs(_ground);
final List<List<_Lab>> _floorLabs = _labs(_floor);
final List<List<_Lab>> _plumLabs = _labs(_plum);
final List<List<_Lab>> _deepLabs = _labs(_deep);
final List<List<_Lab>> _glowLabs = [
  for (final g in _glows) [for (final h in g.hues) _lab(h)],
];

List<List<_Lab>> _labs(List<_Stop> stops) => [
      for (final (_, hues) in stops) [for (final h in hues) _lab(h)],
    ];

/// A slow wobble in -1..1 that never repeats: two sines whose frequencies
/// are an irrational ratio apart, with a speed and phase for every seed.
double _wave(double t, int seed) {
  final f = 0.16 + 0.1 * hash(seed, 1);
  final p = hash(seed, 2) * tau;
  return (math.sin(t * f + p) + 0.4 * math.sin(t * f * math.sqrt2 + p * 1.7)) /
      1.4;
}

OMeshRect _build(double t, List<double> k) {
  final drift = k[0];

  // A hue list trades its home hue for the first of the others while its
  // wave is up, and for the second while it is down, as far as Drift
  // allows.
  _Lab hue(List<_Lab> hues, int seed) {
    final w = 1.5 * _wave(t * 0.6, seed);
    final up = _mix(hues[0], hues[1], drift * smooth(w));
    return _mix(up, hues[2], drift * smooth(-w));
  }

  // Ramp stops slide a little along the ramp and trade hues.
  _Ramp live(
    List<_Stop> stops,
    List<List<_Lab>> labs,
    double slide,
    int seed,
  ) =>
      _Ramp([
        for (var i = 0; i < stops.length; i++)
          (
            stops[i].$1 + drift * slide * _wave(t, seed + i),
            hue(labs[i], seed + 50 + i),
          ),
      ]);
  final ground = live(_ground, _groundLabs, 0.025, 100);
  final floor = live(_floor, _floorLabs, 0.03, 200);
  final plum = live(_plum, _plumLabs, 0.015, 300);
  final deep = live(_deep, _deepLabs, 0.015, 400);

  final glows = [
    for (var i = 0; i < _glows.length; i++)
      (
        x: _glows[i].x + drift * 0.05 * _wave(t, i),
        y: _glows[i].y + drift * 0.025 * _wave(t, 20 + i),
        sx: _glows[i].sx * (1 + drift * 0.08 * _wave(t, 40 + i)),
        sy: _glows[i].sy,
        drop: _glows[i].drop,
        strength: _glows[i].strength,
        lab: hue(_glowLabs[i], 500 + _glows[i].beat),
      ),
  ];
  final corner = _corner.translate(
    drift * 0.02 * _wave(t, 80),
    drift * 0.01 * _wave(t, 81),
  );
  final reach = 0.42 * (1 + drift * 0.08 * _wave(t, 82));
  final rise = 0.14 * (1 + drift * 0.15 * _wave(t, 83));

  Color field(double x, double y) {
    var c = ground.at(y + 0.3 * y * (x - 0.5) - 0.03 * math.pow(2 * x - 1, 2));
    for (final g in glows) {
      final u = (x - g.x) / g.sx;
      final v = (y - g.y) / (y > g.y ? g.sy * g.drop : g.sy);
      c = _mix(c, g.lab, g.strength * math.exp(-0.5 * (u * u + v * v)));
    }

    // The floor: a band along the bottom whose soft top rises to the right.
    c = _mix(c, floor.at(x), bell(1.06 - y, 0.05 + rise * x));

    // The dark corner, by distance in picture heights and by direction:
    // plum going up, deep blue going right.
    final dx = (x - corner.dx) * _aspect;
    final dy = corner.dy - y;
    final d = math.sqrt(dx * dx + dy * dy);
    final up = smooth((math.atan2(dy, dx) - 0.3) / 0.8);
    final dark = _mix(deep.at(d), plum.at(d), up);
    c = _mix(c, dark, 1 - smooth((d - 0.08) / reach));
    return _rgb(c);
  }

  // Columns sit closer on the left and rows closer at the bottom, where
  // the colours turn fastest.
  double at(int i, int n, double lean) {
    final u = i / (n - 1);
    return lerpD(-0.05, 1.05, u + lean * u * (1 - u));
  }

  return grid(
    _cols,
    _rows,
    straight: true,
    smoothColors: false,
    // The field is already mixed in OKLab and neighbouring vertices are
    // close, so a plain linear blend inside each patch is enough.
    space: OMeshColorSpace.linear,
    at: (c, r) => (at(c, _cols, -0.3), at(r, _rows, 0.3)),
    color: (c, r) => field(at(c, _cols, -0.3), at(r, _rows, 0.3)),
  );
}

/// A colour ramp through stops, as a smooth cubic in OKLab that never
/// overshoots a stop, so colours flow evenly with no plateau at any stop.
class _Ramp {
  _Ramp(List<(double, _Lab)> stops)
      : s = [for (final (s, _) in stops) s],
        v = [
          for (final (_, c) in stops)
            [c.$1, c.$2, c.$3, math.sqrt(c.$2 * c.$2 + c.$3 * c.$3)],
        ] {
    for (var j = 0; j < 4; j++) {
      m.add([
        for (var i = 0; i < s.length; i++) _slope(i, j),
      ]);
    }
  }

  final List<double> s;
  final List<List<double>> v;
  final List<List<double>> m = [];

  // Fritsch-Butland slopes: flat at the ends and wherever the channel
  // turns, a weighted harmonic mean elsewhere.
  double _slope(int i, int j) {
    if (i == 0 || i == s.length - 1) return 0;
    final h0 = s[i] - s[i - 1];
    final h1 = s[i + 1] - s[i];
    final d0 = (v[i][j] - v[i - 1][j]) / h0;
    final d1 = (v[i + 1][j] - v[i][j]) / h1;
    if (d0 * d1 <= 0) return 0;
    return 3 * (h0 + h1) / ((2 * h1 + h0) / d0 + (h1 + 2 * h0) / d1);
  }

  _Lab at(double x) {
    if (x <= s.first) return _of(v.first);
    if (x >= s.last) return _of(v.last);
    var i = 0;
    while (x > s[i + 1]) {
      i++;
    }
    final h = s[i + 1] - s[i];
    final u = (x - s[i]) / h;
    final u2 = u * u;
    final u3 = u2 * u;
    double ch(int j) =>
        (2 * u3 - 3 * u2 + 1) * v[i][j] +
        (u3 - 2 * u2 + u) * h * m[j][i] +
        (3 * u2 - 2 * u3) * v[i + 1][j] +
        (u3 - u2) * h * m[j][i + 1];
    return _of([ch(0), ch(1), ch(2), ch(3)]);
  }

  // Puts back the chroma the cubic in a and b lost between two hues.
  static _Lab _of(List<double> c) {
    final have = math.sqrt(c[1] * c[1] + c[2] * c[2]);
    final boost = have < 1e-6 ? 1.0 : math.min(c[3] / have, 1.5);
    return (c[0], c[1] * boost, c[2] * boost);
  }
}

// Colour math: OKLab, a mix that keeps chroma, and a gentle way back into
// sRGB.

typedef _Lab = (double, double, double);

/// Mixes in OKLab, then puts back the chroma the mix lost, so two pastels
/// meet in a third pastel instead of in grey.
_Lab _mix(_Lab a, _Lab b, double t) {
  final l = lerpD(a.$1, b.$1, t);
  final x = lerpD(a.$2, b.$2, t);
  final y = lerpD(a.$3, b.$3, t);
  final want = lerpD(
    math.sqrt(a.$2 * a.$2 + a.$3 * a.$3),
    math.sqrt(b.$2 * b.$2 + b.$3 * b.$3),
    t,
  );
  final have = math.sqrt(x * x + y * y);
  final boost = have < 1e-6 ? 1.0 : math.min(want / have, 1.5);
  return (l, x * boost, y * boost);
}

double _toLinear(double c) =>
    c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double _toGamma(double c) {
  final v = c <= 0.0031308
      ? 12.92 * c
      : 1.055 * math.pow(c, 1 / 2.4).toDouble() - 0.055;
  return v.clamp(0.0, 1.0);
}

double _cbrt(double v) => v <= 0 ? 0 : math.pow(v, 1 / 3).toDouble();

_Lab _lab(Color c) {
  final r = _toLinear(c.r);
  final g = _toLinear(c.g);
  final b = _toLinear(c.b);
  final l = _cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  final m = _cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  final s = _cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  return (
    0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
    1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
    0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
  );
}

/// OKLab to linear sRGB, unclamped.
(double, double, double) _linear(double ll, double aa, double bb) {
  final l = math.pow(ll + 0.3963377774 * aa + 0.2158037573 * bb, 3);
  final m = math.pow(ll - 0.1055613458 * aa - 0.0638541728 * bb, 3);
  final s = math.pow(ll - 0.0894841775 * aa - 1.2914855480 * bb, 3);
  return (
    4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
    -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
    -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
  );
}

/// Back to sRGB. A colour too vivid for sRGB keeps its lightness and hue and
/// gives up chroma, eased in before the edge so no blend creases.
Color _rgb(_Lab c) {
  final l = c.$1.clamp(0.0, 1.0);
  final chroma = math.sqrt(c.$2 * c.$2 + c.$3 * c.$3);
  var keep = 1.0;
  if (chroma > 1e-6) {
    // The most chroma sRGB can show at this lightness and hue.
    var lo = 0.0;
    var hi = 0.5;
    for (var i = 0; i < 16; i++) {
      final mid = (lo + hi) / 2;
      final (r, g, b) = _linear(l, c.$2 / chroma * mid, c.$3 / chroma * mid);
      if (r >= 0 && r <= 1 && g >= 0 && g <= 1 && b >= 0 && b <= 1) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    // Up to 90% of that, chroma stays; past it, it eases in under the edge.
    final over = chroma / math.max(lo, 1e-6) - 0.9;
    if (over > 0) keep = (0.9 + 0.1 * over / (0.1 + over)) * lo / chroma;
  }
  final (r, g, b) = _linear(l, c.$2 * keep, c.$3 * keep);
  return Color.from(
    alpha: 1,
    red: _toGamma(r),
    green: _toGamma(g),
    blue: _toGamma(b),
  );
}
