import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// The grain every mesh of the example is drawn with.
const arcLightGrain = OMeshGrain(
  amount: 0.026,
  scatter: 0.7,
  shadows: 0.4,
  highlights: 0.4,
);

final GalleryEntry arcLightEntry = still(
  'Arc Light',
  'One mesh whose rows follow the arc: they bunch up along the pale line, '
      'open out into red and dark blue above it, and curl around the lower '
      'left corner below it.',
  (k) {
    final bend = lerpD(-0.11, 0.11, k[0]);
    final glow = lerpD(-1, 1, k[1]);
    final shade = lerpD(-1, 1, k[2]);

    // A wide glow lifts the orange towards the dusk line and a narrow one
    // draws it in to the arc. The pull rises quickly from the left end and
    // fades to nothing at the right end; `reach` is smaller for lines nearer
    // the arc.
    Offset glowing(Offset p, int col, double reach) {
      final u = col / (_arc.length - 1);
      final pull = reach * smooth(2.5 * u + 0.1) * (1 - u * u);
      return glow > 0
          ? Offset.lerp(p, _dusk[col], 0.28 * glow * pull)!
          : Offset.lerp(p, _arc[col], -0.3 * glow * pull)!;
    }

    final ember = [
      for (var i = 0; i < _ember.length; i++) glowing(_ember[i], i, 1),
    ];
    final flare = [
      for (var i = 0; i < _flare.length; i++) glowing(_flare[i], i, 0.75),
    ];
    final crest = [
      for (var i = 0; i < _crest.length; i++) glowing(_crest[i], i, 0.34),
    ];
    // Deep shade moves the rim towards the arc, and shallow shade moves it
    // towards the corner.
    final rim = shade > 0
        ? _slid(_rim, _arc, 0.25 * shade)
        : _slid(_rim, _corner, -0.18 * shade);

    // Every number places a row part of the way from one named line to the
    // next. Rows sit close together where the color turns fast.
    final rows = [
      _top,
      _slid(_top, _dusk, 0.578),
      _dusk,
      for (final f in const [0.2, 0.48, 0.79]) _slid(_dusk, ember, f),
      ember,
      flare,
      crest,
      _arc,
      for (final f in const [0.125, 0.3, 0.593, 0.786]) _slid(_arc, rim, f),
      rim,
      _slid(rim, _haze, 0.5),
      _haze,
      _corner,
    ].map((row) => [for (final p in row) _bent(p, bend)]).toList();

    return surface(
      cols: _arc.length,
      rows: rows.length,
      flow: true,
      // Blends in plain RGB, so blue turns to red through near black.
      space: OMeshColorSpace.linear,
      at: (row, u) => _along(rows[row], u),
      color: (row, col, _) {
        final hex = _colors[row].substring(col * 7, col * 7 + 6);
        return C(0xff000000 | int.parse(hex, radix: 16));
      },
    );
  },
  knobs: const [Knob('Bend', 0.5), Knob('Glow', 0.5), Knob('Shade', 0.5)],
  aspect: 1232 / 928,
);

/// Curve [a] moved [amount] of the way to curve [b].
List<Offset> _slid(List<Offset> a, List<Offset> b, double amount) => [
      for (var i = 0; i < a.length; i++) Offset.lerp(a[i], b[i], amount)!,
    ];

/// Pushes the middle of the picture up and to the right by [amount], and
/// leaves its edges where they are.
Offset _bent(Offset p, double amount) {
  final push = amount *
      math.sin(math.pi * p.dx.clamp(0.0, 1.0)) *
      math.sin(math.pi * p.dy.clamp(0.0, 1.0));
  return p + Offset(0.8 * push, -push);
}

/// The smooth curve through [points], evenly spaced in [u]; it runs straight
/// on past both ends.
Offset _along(List<Offset> points, double u) {
  final last = points.length - 1;
  final x = u * last;
  Offset at(int i) {
    if (i < 0) return points[0] * 2 - points[1];
    if (i > last) return points[last] * 2 - points[last - 1];
    return points[i];
  }

  if (x <= 0) return points[0] + (points[1] - points[0]) * x;
  if (x >= last) {
    return points[last] + (points[last] - points[last - 1]) * (x - last);
  }
  final i = x.floor();
  final t = x - i;
  final a = at(i);
  final b = at(i + 1);
  final out = (b - at(i - 1)) / 2;
  final into = (at(i + 2) - a) / 2;
  final s = t * t * (3 - 2 * t);
  return a * (1 - s) +
      b * s +
      out * (t * (1 - t) * (1 - t)) -
      into * (t * t * (1 - t));
}

/// Just above the picture.
const _top = [
  Offset(-0.03, -0.03),
  Offset(0.115, -0.03),
  Offset(0.239, -0.03),
  Offset(0.376, -0.03),
  Offset(0.493, -0.03),
  Offset(0.64, -0.03),
  Offset(0.77, -0.03),
  Offset(0.905, -0.03),
  Offset(1.03, -0.03),
];

/// The dusk line, where the blue has gone dark and the red begins.
const _dusk = [
  Offset(-0.03, 0.283),
  Offset(0.088, 0.248),
  Offset(0.223, 0.188),
  Offset(0.349, 0.166),
  Offset(0.496, 0.161),
  Offset(0.625, 0.171),
  Offset(0.76, 0.196),
  Offset(0.895, 0.212),
  Offset(1.03, 0.217),
];

/// The ember line, in the orange above the arc, from the left edge down to
/// the right edge, where it runs level.
const _ember = [
  Offset(-0.03, 0.423),
  Offset(0.123, 0.377),
  Offset(0.275, 0.381),
  Offset(0.424, 0.429),
  Offset(0.554, 0.535),
  Offset(0.671, 0.673),
  Offset(0.8, 0.785),
  Offset(0.92, 0.838),
  Offset(1.04, 0.852),
];

/// The flare line, below the ember line, spreading to the right edge.
const _flare = [
  Offset(-0.03, 0.435),
  Offset(0.113, 0.395),
  Offset(0.254, 0.402),
  Offset(0.391, 0.442),
  Offset(0.514, 0.539),
  Offset(0.619, 0.668),
  Offset(0.75, 0.825),
  Offset(0.88, 0.885),
  Offset(1.045, 0.945),
];

/// The outer side of the arc, down to the lower right corner.
const _crest = [
  Offset(-0.03, 0.444),
  Offset(0.105, 0.41),
  Offset(0.236, 0.42),
  Offset(0.364, 0.453),
  Offset(0.482, 0.542),
  Offset(0.573, 0.661),
  Offset(0.672, 0.807),
  Offset(0.78, 0.915),
  Offset(1.03, 1.05),
];

/// The arc of light, from the left edge over and down through the bottom
/// edge.
const _arc = [
  Offset(-0.03, 0.452),
  Offset(0.099, 0.422),
  Offset(0.222, 0.434),
  Offset(0.342, 0.462),
  Offset(0.455, 0.544),
  Offset(0.541, 0.661),
  Offset(0.611, 0.8),
  Offset(0.709, 0.916),
  Offset(0.792, 1.03),
];

/// The rim of the shade, where the glow under the arc has gone dark.
const _rim = [
  Offset(-0.03, 0.575),
  Offset(0.055, 0.598),
  Offset(0.142, 0.598),
  Offset(0.23, 0.607),
  Offset(0.307, 0.637),
  Offset(0.369, 0.712),
  Offset(0.396, 0.8),
  Offset(0.398, 0.908),
  Offset(0.405, 1.03),
];

/// The outline of the glow in the lower left corner: a half dome that starts
/// at the left edge and turns down through the bottom edge.
const _haze = [
  Offset(-0.05, 0.7),
  Offset(-0.005, 0.715),
  Offset(0.035, 0.75),
  Offset(0.07, 0.79),
  Offset(0.1, 0.835),
  Offset(0.124, 0.885),
  Offset(0.133, 0.93),
  Offset(0.134, 0.975),
  Offset(0.133, 1.03),
];

/// Just past the left edge, down to the lower left corner.
const _corner = [
  Offset(-0.07, 0.745),
  Offset(-0.07, 0.805),
  Offset(-0.07, 0.85),
  Offset(-0.07, 0.885),
  Offset(-0.07, 0.93),
  Offset(-0.07, 0.957),
  Offset(-0.07, 0.975),
  Offset(-0.07, 1.013),
  Offset(-0.07, 1.03),
];

/// The color of every vertex, a line a row, from the left end of the row to
/// the right, six hex digits a vertex.
const _colors = [
  // Along the top edge.
  '3972b3 12609e 004a85 003971 013266 002e5b 002c4d 00283f 002739',
  '024887 00356b 002d59 00284d 002543 00233b 002131 01212b 002225',
  // Along the dusk line.
  '042e5a 0c2644 0a2034 091d2a 081c23 071a1e 071919 0b1b17 111a14',
  '123051 1e273e 211b25 2b1419 300c0d 350806 390a04 341003 341303',
  '273355 3c2738 4c161c 600811 700408 7e0504 7d0302 740300 730500',
  '34436c 523346 861f1f ac2012 c6280b d42c09 ca2106 c61c02 ca2404',
  // Along the ember line.
  '314c7c 5c445c b73a2d e44622 f35121 fa5120 f64919 fa501c fc5722',
  // Along the flare line.
  '2f5083 595071 c25955 fb693e fe7740 fe7740 fb5f2c fe6333 ff8849',
  '2f5388 545882 a97484 fb9475 fca66c feac6c fe804c fe643e ffb873',
  // Along the arc.
  '2d5487 4d5a8d 897b99 dfa19d f3ccb5 fdd59d fe8c60 fd5b3f fe5546',
  '2a5a93 3f6098 646a94 ac777c db836f fb9b6e fd744f fa4f3d f74a42',
  '225d9a 2b609c 3c577f 6d494c 9e3d2a cd4325 df422a e33a30 d93540',
  '1260a1 0c5997 104a76 253747 3d231d 561b11 7e1914 8b1618 8d1a26',
  '0b60a3 025696 034778 073752 16272e 221b18 341c16 411d1a 4a1a1b',
  // Along the rim of the shade.
  '0661a4 03569a 01467e 02365b 022d40 02222c 03222b 022531 042733',
  '0565ab 0463a8 02599c 014985 003c71 003160 002f5b 002d57 002c54',
  // Along the outline of the corner glow.
  '1b74bd 1f7ac3 2078c2 1973bb 106cb2 0866a7 0561a0 035d9b 035c98',
  // Along the corner.
  '5ca6ed 74b1f6 78b2f8 78b2f8 7bb3fa 80b4fc 84b5fd 80b4fc 80b4fc',
];
