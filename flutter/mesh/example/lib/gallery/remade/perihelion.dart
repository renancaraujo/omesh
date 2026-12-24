import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const perihelionGrain = OMeshGrain(
  amount: 0.055,
  scatter: 2,
  shadows: 0.35,
  highlights: 0.2,
);

const double _aspect = 992 / 1200;

// Points and lengths below are for a picture 992 wide and 1200 high.
Offset _w(Offset p) => Offset(p.dx / 992, p.dy / 1200);

/// One column of the light: where it crosses the bright edge, the way it
/// leaves on the lit side and how far it runs, where it ends in the dark, and
/// how far the edge blurs to either side.
class _Ray {
  const _Ray(this.edge, this.way, this.reach, this.core, this.blur);

  final Offset edge;
  final Offset way;
  final double reach;
  final Offset core;
  final double blur;
}

// From the left side of the picture, over the arc, around the hook and back
// down to the lower left.
const _rays = [
  _Ray(Offset(-8, 512), Offset(0, -1), 510, Offset(-8, 900), 13),
  _Ray(Offset(100, 519), Offset(0, -1), 440, Offset(70, 880), 12),
  _Ray(Offset(235, 541), Offset(0.1, -1), 345, Offset(125, 868), 8.5),
  _Ray(Offset(305, 557), Offset(0.19, -1), 325, Offset(165, 872), 7.5),
  _Ray(Offset(371, 576), Offset(0.28, -1), 355, Offset(196, 872), 6.5),
  _Ray(Offset(455, 600.5), Offset(0.39, -1), 430, Offset(222, 872), 6),
  _Ray(Offset(526, 628), Offset(0.51, -1), 510, Offset(236, 873), 6),
  _Ray(Offset(570, 646), Offset(0.6, -1), 550, Offset(247, 874), 6),
  _Ray(Offset(645, 691), Offset(0.85, -1), 650, Offset(256, 876), 6),
  _Ray(Offset(700, 738), Offset(1, -0.72), 640, Offset(262, 878), 6),
  _Ray(Offset(735, 788), Offset(1, -0.22), 510, Offset(265, 881), 6),
  _Ray(Offset(749.5, 844), Offset(1, 0.03), 380, Offset(265, 884), 6),
  _Ray(Offset(741, 887), Offset(1, 0.24), 285, Offset(263, 888), 6),
  _Ray(Offset(720, 930), Offset(1, 0.52), 212, Offset(258, 893), 7),
  _Ray(Offset(680, 967), Offset(0.7, 0.75), 190, Offset(248, 897), 9),
  _Ray(Offset(607, 1007), Offset(0.53, 0.85), 190, Offset(232, 906), 12),
  _Ray(Offset(490, 1053), Offset(0.38, 0.92), 200, Offset(208, 920), 16),
  _Ray(Offset(330, 1100), Offset(0.24, 0.97), 180, Offset(162, 938), 14),
  _Ray(Offset(170, 1130), Offset(0.2, 1), 140, Offset(85, 955), 10),
];

// How far each row sits along its ray: first the dark side, from the core to
// just inside the edge, then from just outside it to the end of the haze.
const _inner = <double>[
  1,
  0.56,
  0.28,
  0.13,
  0.045,
  0,
];
const _outer = <double>[
  0,
  0.018,
  0.085,
  0.185,
  0.28,
  0.37,
  0.46,
  0.57,
  0.72,
  1,
];
final int _rows = _inner.length + _outer.length;

// Rows on one side of the edge stay at least this many blurs apart.
const double _clear = 0.6;

// The hook turns about this point. The turn grows from nothing at the first
// of these columns to all of it at the second.
const Offset _pivot = Offset(560, 760);
const int _turnFrom = 4;
const int _turnTo = 14;

// The colors, a row at a time, a column a ray. The first and the last row of
// the mesh are black and are not listed.
const _light = [
  [
    C(0xff000000),
    C(0xff000000),
    C(0xff000000),
    C(0xff020001),
    C(0xff060104),
    C(0xff0b0206),
    C(0xff0e0207),
    C(0xff11040c),
    C(0xff140712),
    C(0xff140819),
    C(0xff140a1c),
    C(0xff140b23),
    C(0xff130c25),
    C(0xff100c24),
    C(0xff0e0b20),
    C(0xff0b0617),
    C(0xff010009),
    C(0xff000002),
    C(0xff000000),
  ],
  [
    C(0xff010005),
    C(0xff01010a),
    C(0xff070311),
    C(0xff0d0515),
    C(0xff16081b),
    C(0xff210c1b),
    C(0xff2d0f1b),
    C(0xff33131f),
    C(0xff361d42),
    C(0xff352678),
    C(0xff362a9d),
    C(0xff3329ab),
    C(0xff3026a4),
    C(0xff2b1f8f),
    C(0xff251a77),
    C(0xff1b1249),
    C(0xff0d0828),
    C(0xff010008),
    C(0xff000000),
  ],
  [
    C(0xff100d32),
    C(0xff100c29),
    C(0xff0d0728),
    C(0xff11092f),
    C(0xff1a0f35),
    C(0xff2f1533),
    C(0xff571c2b),
    C(0xff6c2537),
    C(0xff5c3284),
    C(0xff513dc6),
    C(0xff5144df),
    C(0xff4f49ec),
    C(0xff4a4aef),
    C(0xff4341de),
    C(0xff352cb8),
    C(0xff221772),
    C(0xff140c3c),
    C(0xff00010c),
    C(0xff000000),
  ],
  [
    C(0xff2c2da5),
    C(0xff34339a),
    C(0xff4b3378),
    C(0xff42234e),
    C(0xff281641),
    C(0xff4c1e44),
    C(0xff9d313e),
    C(0xffae3f70),
    C(0xff8957da),
    C(0xff836ef7),
    C(0xff887df9),
    C(0xff8585fb),
    C(0xff7278f9),
    C(0xff5b61f8),
    C(0xff4140d9),
    C(0xff281b86),
    C(0xff150f41),
    C(0xff02010f),
    C(0xff000000),
  ],
  [
    C(0xff3c45f4),
    C(0xff4851f4),
    C(0xff7569f5),
    C(0xff935fdf),
    C(0xffab52af),
    C(0xffb34d99),
    C(0xffc354a0),
    C(0xffb87fe9),
    C(0xffb5acfc),
    C(0xffb2b1fd),
    C(0xffb9bafc),
    C(0xffb4bbfe),
    C(0xff9aa3fd),
    C(0xff727cfa),
    C(0xff4849e1),
    C(0xff2a1e8d),
    C(0xff161044),
    C(0xff030111),
    C(0xff000000),
  ],
  [
    C(0xff87b8fd),
    C(0xff9fc5fd),
    C(0xffc0d6fe),
    C(0xffcfdafe),
    C(0xffd2d5fd),
    C(0xffe0dcfd),
    C(0xffe4defd),
    C(0xfff0e8fe),
    C(0xfff7f8fd),
    C(0xfff0f8fd),
    C(0xffdce3fd),
    C(0xffd0d9fd),
    C(0xffadb8fd),
    C(0xff7f8afb),
    C(0xff4948d9),
    C(0xff2b1f87),
    C(0xff151042),
    C(0xff050213),
    C(0xff000000),
  ],
  [
    C(0xff8dbdfe),
    C(0xffa2c6fd),
    C(0xffc4d8fe),
    C(0xffd4dcfd),
    C(0xffdfe3fd),
    C(0xffe8e2fe),
    C(0xffecdbfd),
    C(0xffedd6fd),
    C(0xffe7d3fd),
    C(0xffeae3fe),
    C(0xfff0f3fd),
    C(0xffdbe2fd),
    C(0xffb2bffc),
    C(0xff828cfb),
    C(0xff4848d2),
    C(0xff2b1f82),
    C(0xff150f40),
    C(0xff050213),
    C(0xff000000),
  ],
  [
    C(0xff86a7fd),
    C(0xff90a3fc),
    C(0xffb8c3fd),
    C(0xffcdcbfd),
    C(0xffdacbfd),
    C(0xffd6b8fd),
    C(0xffc4affd),
    C(0xffb5acfc),
    C(0xffa8aefc),
    C(0xffb3b7fd),
    C(0xffdfd6fd),
    C(0xffe7e6fe),
    C(0xffc0c6fd),
    C(0xff7f84f3),
    C(0xff4342c0),
    C(0xff291e7a),
    C(0xff150d3d),
    C(0xff050213),
    C(0xff000000),
  ],
  [
    C(0xff5d64fc),
    C(0xff6a61fc),
    C(0xff896ff9),
    C(0xff9c7ffa),
    C(0xffa576f6),
    C(0xff8164f7),
    C(0xff676cfc),
    C(0xff6873fb),
    C(0xff737ffc),
    C(0xff8391fc),
    C(0xffafa9fc),
    C(0xffdcc5fd),
    C(0xffc2aefb),
    C(0xff7a6cd3),
    C(0xff3b3490),
    C(0xff231a61),
    C(0xff120c36),
    C(0xff040213),
    C(0xff000000),
  ],
  [
    C(0xff3d41f3),
    C(0xff433eec),
    C(0xff5c3bbf),
    C(0xff6e3fb6),
    C(0xff5d3bbd),
    C(0xff4134d0),
    C(0xff423ce1),
    C(0xff4743e8),
    C(0xff4748f3),
    C(0xff545dfb),
    C(0xff7e80fc),
    C(0xffc68fef),
    C(0xffbc7ed0),
    C(0xff6c4e92),
    C(0xff312555),
    C(0xff1c1442),
    C(0xff0f092c),
    C(0xff050213),
    C(0xff000000),
  ],
  [
    C(0xff312bcd),
    C(0xff3328ba),
    C(0xff352574),
    C(0xff412559),
    C(0xff32237a),
    C(0xff271d8e),
    C(0xff2c229d),
    C(0xff2f27ad),
    C(0xff352bbe),
    C(0xff3b3add),
    C(0xff5255f1),
    C(0xffa754a4),
    C(0xff9c4669),
    C(0xff542e4e),
    C(0xff26182f),
    C(0xff130d2c),
    C(0xff0c0821),
    C(0xff050312),
    C(0xff000000),
  ],
  [
    C(0xff1f157e),
    C(0xff1d1469),
    C(0xff1d1131),
    C(0xff1e0f20),
    C(0xff19123d),
    C(0xff191150),
    C(0xff1c1457),
    C(0xff1e1564),
    C(0xff221874),
    C(0xff2c239e),
    C(0xff342eae),
    C(0xff5b2b4a),
    C(0xff53212a),
    C(0xff351724),
    C(0xff1a0c1c),
    C(0xff0d091c),
    C(0xff070417),
    C(0xff04020f),
    C(0xff000000),
  ],
  [
    C(0xff100937),
    C(0xff0e082b),
    C(0xff09040e),
    C(0xff0b0510),
    C(0xff0a071c),
    C(0xff0b0625),
    C(0xff0e082a),
    C(0xff110930),
    C(0xff110b35),
    C(0xff1b1353),
    C(0xff211c70),
    C(0xff110917),
    C(0xff180911),
    C(0xff170911),
    C(0xff0e0710),
    C(0xff060311),
    C(0xff040212),
    C(0xff03010b),
    C(0xff000000),
  ],
  [
    C(0xff01010a),
    C(0xff020107),
    C(0xff010103),
    C(0xff020105),
    C(0xff02020a),
    C(0xff03030e),
    C(0xff02020d),
    C(0xff040311),
    C(0xff060314),
    C(0xff0c0720),
    C(0xff15134b),
    C(0xff05030c),
    C(0xff020007),
    C(0xff05020a),
    C(0xff020007),
    C(0xff020108),
    C(0xff02010a),
    C(0xff020108),
    C(0xff000000),
  ],
];

/// A smooth curve through [points], [u] from 0 to 1.
Offset _through(List<Offset> points, double u) {
  final last = points.length - 1;
  final s = u * last;
  final i = s.floor().clamp(0, last - 1);
  final t = s - i;
  final b = points[i];
  final c = points[i + 1];
  final a = i > 0 ? points[i - 1] : b * 2 - c;
  final d = i < last - 1 ? points[i + 2] : c * 2 - b;
  return (b * 2 +
          (c - a) * t +
          (a * 2 - b * 5 + c * 4 - d) * (t * t) +
          (b * 3 - a - c * 3 + d) * (t * t * t)) *
      0.5;
}

OMeshRect _field(double haze, double hook) {
  Offset place(_Ray ray, int row) {
    final way = ray.way / ray.way.distance;
    if (row < _inner.length) {
      final run = ray.core - ray.edge;
      final blur = ray.blur / run.distance;
      final steps = _inner.length - 1 - row;
      final t = math.max(
        lerpD(blur, 1, _inner[row]),
        blur * (1 + _clear * steps),
      );
      // Leaves the edge halfway between straight on and towards the core.
      final lean = (run - way * run.distance) / 4;
      return ray.edge + lean * (2 * t * (1 - t)) + run * (t * t);
    }
    final steps = row - _inner.length;
    final far = _outer[steps];
    // A low haze draws in the rows near the edge and leaves the last in place.
    final scale = lerpD(haze, math.max(haze, 1), far);
    final d = math.max(
      lerpD(ray.blur, ray.reach, far * scale),
      ray.blur * (1 + _clear * steps),
    );
    return ray.edge + way * d;
  }

  // Turns the hook, less towards the core, which stays in place.
  Offset bend(Offset p, int row, int col) {
    final hold = row < _inner.length ? _inner[row] : 0.0;
    final a = hook *
        (1 - hold * hold) *
        smooth((col - _turnFrom) / (_turnTo - _turnFrom));
    final d = p - _pivot;
    return _pivot +
        Offset(
          d.dx * math.cos(a) - d.dy * math.sin(a),
          d.dx * math.sin(a) + d.dy * math.cos(a),
        );
  }

  final lines = [
    for (var row = 0; row < _rows; row++)
      [
        for (var col = 0; col < _rays.length; col++)
          bend(place(_rays[col], row), row, col),
      ],
  ];
  return surface(
    cols: _rays.length,
    rows: _rows,
    flow: true,
    bg: black,
    at: (row, u) => _w(_through(lines[row], u)),
    color: (row, col, _) =>
        row == 0 || row == _rows - 1 ? black : _light[row - 1][col],
  );
}

final GalleryEntry perihelionEntry = still(
  'Perihelion',
  'One mesh wrapped around the arc: its columns cross the bright edge like '
      'rays, and two rows close together on the edge keep it crisp while the '
      'others spread into the haze.',
  (k) => _field(0.65 + 0.7 * k[0], 0.4 * (k[1] - 0.5)),
  knobs: const [Knob('Haze', 0.5), Knob('Hook', 0.5)],
  aspect: _aspect,
);
