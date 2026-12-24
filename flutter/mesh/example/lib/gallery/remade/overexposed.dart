import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const overexposedGrain = OMeshGrain(
  amount: 0.04,
  scatter: 0.6,
  shadows: 0.16,
  midtones: 0.5,
  highlights: 0.12,
);

final GalleryEntry overexposedEntry = stillLayers(
  'Overexposed',
  'A white band that burns to black through close rows, with nested red drops '
      'around one point, cut off along a hairline.',
  (k) => [
    _band(lerpD(-0.04, 0.04, k[0]), lerpD(0.42, 1.32, k[1])),
    _slit(lerpD(0.5, 1.5, k[2])),
  ],
  knobs: const [
    Knob('Band width', 0.5),
    Knob('Softness', 0.6),
    Knob('Slit size', 0.5),
  ],
  aspect: _w / _h,
);

// The slit is measured in units of 1/816 of the picture's width.
const _w = 816.0;
const _h = 1456.0;

/// A smooth curve through [points], read at [x]; straight past both ends.
double _through(List<(double, double)> points, double x) {
  var i = 0;
  while (i < points.length - 2 && x > points[i + 1].$1) {
    i++;
  }
  double slope(int j) {
    final a = points[math.max(j - 1, 0)];
    final b = points[math.min(j + 1, points.length - 1)];
    return (b.$2 - a.$2) / (b.$1 - a.$1);
  }

  final (x0, y0) = points[i];
  final (x1, y1) = points[i + 1];
  if (x <= x0) return y0 + slope(i) * (x - x0);
  if (x >= x1) return y1 + slope(i + 1) * (x - x1);
  final d = x1 - x0;
  final t = (x - x0) / d;
  final s = 1 - t;
  return y0 * s * s * (1 + 2 * t) +
      slope(i) * d * t * s * s +
      y1 * t * t * (1 + 2 * s) -
      slope(i + 1) * d * t * t * s;
}

/// Where the upper and the lower edge of the band are half lit.
double _upper(double x) => _through(
      const [(0, 0.507), (0.25, 0.445), (0.5, 0.39), (0.75, 0.342), (1, 0.306)],
      x,
    );
double _lower(double x) => _through(
      const [(0, 0.871), (0.25, 0.83), (0.5, 0.78), (0.75, 0.718), (1, 0.643)],
      x,
    );

/// The seam between the white upper half of the band and its rosy lower
/// half: wide at both sides of the picture and nearly closed in the middle.
double _seamTop(double x) => _through(
      const [(0, 0.63), (0.2, 0.588), (0.39, 0.586), (0.64, 0.535), (1, 0.45)],
      x,
    );
double _seamFoot(double x) => _through(
      const [(0, 0.69), (0.2, 0.622), (0.39, 0.59), (0.64, 0.549), (1, 0.515)],
      x,
    );

/// The burn from black to white across an edge of the band: how far inside
/// the half-lit line each color sits.
const _burn = <(double, Color)>[
  (-0.162, C(0xff000000)),
  (-0.113, C(0xff070400)),
  (-0.079, C(0xff170b02)),
  (-0.05, C(0xff391b11)),
  (-0.022, C(0xff793934)),
  (0, C(0xffb76a65)),
  (0.02, C(0xffdca3a1)),
  (0.045, C(0xfff1d6d6)),
  (0.074, C(0xfff9f3f3)),
];

OMeshRect _band(double grow, double soft) {
  final lit = _burn.last.$1;

  // Toward the sides of the picture the seam moves along with the upper
  // edge; around the slit it stays put.
  double seam(double y, double x) {
    final out = (x < 0.39 ? 0.39 - x : x - 0.39) / (x < 0.39 ? 0.39 : 0.61);
    return y - 0.6 * grow * out * out * out;
  }

  // How far a color sits from the half-lit line. Softness spreads the dark
  // side more than the lit side, which always stops short of the seam,
  // [room] away.
  double reach(double d, double scale, double room) => d < 0
      ? d * soft * scale
      : d * math.min((0.6 + 0.4 * soft) * scale, 0.85 * room / lit);

  // The upper edge opens up a little at the far right.
  double top(double x, double d) {
    final scale = 1 + 0.08 * smooth((x - 0.64) / 0.38);
    final y = _upper(x) - grow;
    return y + reach(d, scale, seam(_seamTop(x), x) - y);
  }

  // The lower edge falls off sooner, and opens up toward the right.
  double foot(double x, double d) {
    final open = smooth((x - 0.3) / 0.7);
    final scale = d < 0 ? 0.64 + 0.3 * open : 0.92 + 0.33 * open;
    final y = _lower(x) + grow;
    return y - reach(d, scale, y - seam(_seamFoot(x), x));
  }

  // A color for each side of the picture and one for its middle.
  Color across(Color left, Color middle, Color right, double x) => x < 0.4
      ? mix(left, middle, x / 0.4)
      : mix(middle, right, smooth((x - 0.55) / 0.45));

  return bands(
    [
      for (final (d, color) in _burn)
        // The lit side turns a little grey toward the right.
        Edge(
          (x) => top(x, d),
          (x) => d == lit
              ? mix(color, const C(0xfff8efee), smooth((x - 0.64) / 0.38))
              : color,
        ),
      Edge(
        (x) => lerpD(top(x, lit), seam(_seamTop(x), x), 0.4),
        (x) => across(
          const C(0xfff9f6f5),
          const C(0xfffdfcfb),
          const C(0xfffaf7f5),
          x,
        ),
      ),
      Edge(
        (x) => seam(_seamTop(x), x),
        (x) => across(
          const C(0xfff8f7f5),
          const C(0xfffefefd),
          const C(0xfffbf9f7),
          x,
        ),
      ),
      Edge(
        (x) => seam(_seamFoot(x), x),
        (x) => across(
          const C(0xfff9f1f0),
          const C(0xfffaecea),
          const C(0xfff8f0ef),
          x,
        ),
      ),
      Edge(
        (x) => lerpD(foot(x, lit), seam(_seamFoot(x), x), 0.35),
        (x) => across(
          const C(0xfffaf6f5),
          const C(0xfff9f2f1),
          const C(0xfff8efef),
          x,
        ),
      ),
      for (final (d, color) in _burn.reversed)
        // The lit side turns rosier toward the right.
        Edge(
          (x) => foot(x, d),
          (x) => d == lit
              ? mix(
                  const C(0xfff8eeef),
                  const C(0xfff6e9ea),
                  smooth((x - 0.3) / 0.4),
                )
              : color,
        ),
    ],
    xs: const [-0.02, 0.2, 0.39, 0.64, 1.02],
    smoothColors: false,
    space: OMeshColorSpace.linear,
    bg: black,
  );
}

/// The point the drops are laid out around.
const _tip = Offset(313, 853.9);

/// The outline of a drop, from just under the hairline on, clockwise around
/// its long tail at the lower left: directions in degrees and how far out
/// the outline is there, as a fraction of the tail.
const _outline = <(double, double)>[
  (7, 0.6),
  (30, 0.38),
  (78, 0.32),
  (119, 0.47),
  (139, 0.75),
  (153, 1.0),
  (166, 0.76),
  (178, 0.47),
];

/// The hairline: its height at [x].
double _hairline(double x) => _through(
      const [
        (313, 853.3),
        (320, 853),
        (328, 852.1),
        (345, 848.9),
        (375, 841.3),
        (410, 830.5),
        (440, 820.5),
        (480, 805.5),
        (540, 784),
      ],
      x,
    );

/// One drop: how far its tail reaches, where it starts on the hairline, how
/// wide the hairline is there, how it closes over the tip (a shoulder, a
/// crown and the point where it turns white), and its color on the side of
/// the hairline and on the side of the tail.
typedef _Drop = ({
  double reach,
  double start,
  double hair,
  List<Offset> close,
  Color near,
  Color far,
});

/// The drops, inside out.
const _drops = <_Drop>[
  (
    reach: 0,
    start: 313,
    hair: 1.2,
    close: [Offset.zero, Offset.zero, Offset.zero],
    near: C(0xff8e0002),
    far: C(0xffba0003),
  ),
  (
    reach: 29,
    start: 334,
    hair: 1.7,
    close: [Offset(-8, -0.9), Offset(-4, -1.4), Offset(2, -1.4)],
    near: C(0xff9a0004),
    far: C(0xffee0b19),
  ),
  (
    reach: 46,
    start: 366,
    hair: 2.1,
    close: [Offset(-13, -1.8), Offset(-6.5, -2.6), Offset(3, -2.2)],
    near: C(0xfff24e49),
    far: C(0xfff55450),
  ),
  (
    reach: 60,
    start: 379,
    hair: 2.6,
    close: [Offset(-17, -3), Offset(-8.5, -4), Offset(3.5, -3.2)],
    near: C(0xfff58a7f),
    far: C(0xfff77f75),
  ),
  (
    reach: 76,
    start: 390,
    hair: 3.8,
    close: [Offset(-20.5, -4.4), Offset(-10.5, -5.6), Offset(4, -4.2)],
    near: C(0xfff5aea4),
    far: C(0xfff79e94),
  ),
  (
    reach: 98,
    start: 404,
    hair: 5.5,
    close: [Offset(-26, -7.2), Offset(-13.5, -8.7), Offset(5, -6.3)],
    near: C(0xfff8c8c0),
    far: C(0xfff7b8b0),
  ),
  (
    reach: 131,
    start: 428,
    hair: 9,
    close: [Offset(-33, -11), Offset(-17, -13.5), Offset(5.5, -11)],
    near: C(0xfff8d8d3),
    far: C(0xfff8d1cb),
  ),
  (
    reach: 186,
    start: 465,
    hair: 14,
    close: [Offset(-43, -18), Offset(-21.5, -23), Offset(6, -20)],
    near: C(0xfff9e6e3),
    far: C(0xfff9e6e3),
  ),
  (
    reach: 295,
    start: 515,
    hair: 20,
    close: [Offset(-66, -40), Offset(-32, -50), Offset(4, -46)],
    near: C(0xfffaebe9),
    far: C(0xfffaeeec),
  ),
];

/// A smooth curve from [b] to [c], with [a] before and [d] after them.
Offset _curve(Offset a, Offset b, Offset c, Offset d, double t) =>
    (b * 2.0 +
        (c - a) * t +
        (a * 2.0 - b * 5.0 + c * 4.0 - d) * (t * t) +
        (b * 3.0 - a - c * 3.0 + d) * (t * t * t)) /
    2;

/// How far the drops turn white over the tip: at the last point of the
/// outline, the shoulder and the crown.
const _pale = [0.15, 0.32, 0.55];

OMeshRect _slit(double size) {
  const paper = C(0xfffefefd);
  const cols = 13;

  Offset corner(int row, int col) {
    final drop = _drops[row];
    if (col < 2) {
      final x = _tip.dx + (drop.start - _tip.dx) * size;
      final y = _hairline(x);
      return Offset(x, y + (col == 0 ? -drop.hair : drop.hair) / 2);
    }
    if (col > 9) return _tip + drop.close[col - 10] * size;
    final (degrees, out) = _outline[col - 2];
    final a = degrees * math.pi / 180;
    return _tip + Offset(math.cos(a), math.sin(a)) * (out * drop.reach * size);
  }

  return surface(
    cols: cols,
    rows: _drops.length,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (row, u) {
      // A smooth curve through the corners of this drop.
      final s = u * (cols - 1);
      final i = s.floor().clamp(0, cols - 2);
      final t = s - i;
      final a = corner(row, math.max(i - 1, 0));
      final b = corner(row, i);
      final c = corner(row, i + 1);
      final d = corner(row, math.min(i + 2, cols - 1));
      final p = _curve(a, b, c, d, t);
      return Offset(p.dx / _w, p.dy / _h);
    },
    color: (row, col, _) {
      final drop = _drops[row];
      final red = mix(drop.near, drop.far, (col - 1) / 2);
      final color = col == 0 || col == cols - 1
          ? paper
          : col < 9
              ? red
              : mix(red, paper, _pale[col - 9]);
      return row == _drops.length - 1 ? fade(color, 0) : color;
    },
  );
}
