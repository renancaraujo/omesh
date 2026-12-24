import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

// The light is smooth: no grain and no scatter.
// ignore: use_named_constants
const glideGrain = OMeshGrain(amount: 0, scatter: 0);

// Everything below is measured in a picture this wide and this high.
const double _width = 992;
const double _height = 1200;

/// A curve given by the points it passes through, one for each column of the
/// mesh that uses it.
typedef _Curve = List<Offset>;

/// The point [u] of the way along [curve], from 0 to 1.
Offset _along(_Curve curve, double u) {
  final last = curve.length - 1;
  final i = (u * last).floor().clamp(0, last - 1);
  final f = u * last - i;
  final b = curve[i];
  final c = curve[i + 1];
  final a = i > 0 ? curve[i - 1] : b * 2 - c;
  final d = i < last - 1 ? curve[i + 2] : c * 2 - b;
  return b +
      (c - a) * (0.5 * f) +
      (a * 2 - b * 5 + c * 4 - d) * (0.5 * f * f) +
      (b * 3 - a - c * 3 + d) * (0.5 * f * f * f);
}

/// A curve between [a] and [b], [f] of the way from one to the other, given the
/// column.
_Curve _between(_Curve a, _Curve b, double Function(int col) f) => [
      for (var i = 0; i < a.length; i++) Offset.lerp(a[i], b[i], f(i))!,
    ];

/// The curve lowered by [by], given the column.
_Curve _lowered(_Curve curve, double Function(int col) by) => [
      for (var i = 0; i < curve.length; i++) curve[i].translate(0, by(i)),
    ];

/// A mesh with a curve for each row. [palette] lists the colors as hex values,
/// row by row. The first row is see-through if [open].
OMeshRect _sheet(
  List<_Curve> rows,
  String palette, {
  bool open = false,
  Color? bg,
}) {
  final cols = rows.first.length;
  final colors = [
    for (final hex in palette.trim().split(RegExp(r'\s+')))
      C(0xff000000 | int.parse(hex, radix: 16)),
  ];
  return surface(
    cols: cols,
    rows: rows.length,
    bg: bg,
    smoothColors: false,
    at: (row, u) {
      final p = _along(rows[row], u);
      return Offset(p.dx / _width, p.dy / _height);
    },
    color: (row, col, _) {
      final color = colors[row * cols + col];
      return open && row == 0 ? fade(color, 0) : color;
    },
  );
}

// The dome lies between its floor and the arc where its light ends.
const _floor = [
  Offset(-20, 622),
  Offset(98, 634),
  Offset(227, 643),
  Offset(351, 646),
  Offset(461, 654),
  Offset(557, 662),
  Offset(650, 668),
];
const _arc = [
  Offset(-20, 20),
  Offset(225, 44),
  Offset(466, 107),
  Offset(675, 206),
  Offset(830, 341),
  Offset(904, 502),
  Offset(898, 650),
];

/// How far from the floor to the arc each row of the dome is, at the left and
/// at the right.
const _domeSteps = [
  (0.0, 0.0),
  (0.04, 0.05),
  (0.085, 0.2),
  (0.15, 0.36),
  (0.3, 0.5),
  (0.48, 0.65),
  (0.68, 0.78),
  (1.0, 1.0),
];

// The colors of each row, left to right.
const _domeColors = '''
5d88fb 82a1fd b9c6fe e6c4fa e9a5ec d895f1 c09bfe
5b86fc 7c9bfe adbcfd dcbdf8 e4a4ef d094f4 c89ffe
4272fc 6086fe 8893fe a697fc bf9afc c89efe c0a6fe
2452fd 3b5efe 6267fc 776dfd 8a7ffd a19cfd 9b9fff
1b32ab 2e3cba 3d3ec0 3943d6 3c5afa 5079ff 5f86ff
111865 191e6e 181f70 0a1860 05206f 1d43c3 2a4cc6
06052d 06052f 050527 04041d 000328 051555 0a1a60
000000 000000 000000 000000 000000 000000 000000
''';

OMeshRect _dome(double height) {
  final last = _arc.length - 1;
  final top = [
    for (var i = 0; i <= last; i++)
      Offset(_arc[i].dx, lerpD(_floor[i].dy, _arc[i].dy, height)),
  ];
  return _sheet(
    [
      for (final (left, right) in _domeSteps)
        _between(
          _floor,
          top,
          (i) => lerpD(left, right, smooth(i / last / 0.7)),
        ),
    ],
    _domeColors,
    bg: black,
  );
}

// Five curves carry the ribbon's sheet from the left edge to the right. The
// first four squeeze together at the bright point and fan out after it; the
// last, where the light ends, stays below them. The first is the edge of the
// blade that cuts the dome off.
const _blade = [
  Offset(-20, 619),
  Offset(92, 626),
  Offset(154, 632),
  Offset(196, 635.8),
  Offset(250, 635),
  Offset(340, 638.3),
  Offset(440, 645.2),
  Offset(540, 654),
  Offset(640, 660),
  Offset(740, 658),
  Offset(835, 631.8),
  Offset(898, 576),
  Offset(945, 490),
  Offset(1020, 360),
];

// The bright rim along the top of the ribbon.
const _rim = [
  Offset(-20, 621),
  Offset(92, 639.5),
  Offset(154, 648),
  Offset(196, 654.6),
  Offset(250, 663.6),
  Offset(340, 675),
  Offset(440, 688),
  Offset(540, 704.6),
  Offset(640, 725.2),
  Offset(740, 753.7),
  Offset(835, 789.3),
  Offset(925, 835),
  Offset(1015, 898.5),
  Offset(1270, 1107),
];

// The deepest blue of the ribbon. On the left it runs just over the thin line.
const _deep = [
  Offset(-20, 622.5),
  Offset(92, 642.5),
  Offset(154, 651),
  Offset(196, 657.9),
  Offset(250, 665.7),
  Offset(340, 677.8),
  Offset(440, 696.2),
  Offset(540, 719.8),
  Offset(638, 751.5),
  Offset(727, 796),
  Offset(773, 862),
  Offset(806, 935),
  Offset(841, 1045),
  Offset(885, 1300),
];

// The thin line under the ribbon.
const _line = [
  Offset(-20, 624.5),
  Offset(92, 645.7),
  Offset(154, 654),
  Offset(196, 660.4),
  Offset(250, 667.3),
  Offset(340, 679.6),
  Offset(440, 698.1),
  Offset(540, 722.4),
  Offset(634, 757),
  Offset(711, 814),
  Offset(735, 868),
  Offset(740, 930),
  Offset(730, 1040),
  Offset(735, 1300),
];

// Where the light under the line ends.
const _dark = [
  Offset(-20, 800),
  Offset(88, 806),
  Offset(146, 810),
  Offset(182, 815),
  Offset(226, 823),
  Offset(295, 842),
  Offset(345, 876),
  Offset(385, 922),
  Offset(405, 980),
  Offset(415, 1050),
  Offset(415, 1120),
  Offset(415, 1190),
  Offset(415, 1260),
  Offset(410, 1330),
];

// How far the blade's edge fades over it and under it, for each column.
const _over = <double>[
  2, 5, 4.5, 7, 4.5, 2.8, 2.8, //
  4.2, 4.6, 4, 7, 14, 14, 14,
];
const _under = <double>[
  1, 2.5, 5, 4.5, 4.5, 3.6, 4, //
  5, 7, 8, 9.5, 16, 18, 18,
];

// Where the rows in the gap are, as parts of the way from the blade to the rim.
const _upper = <double>[
  0.4, 0.42, 0.55, 0.5, 0.36, 0.3, 0.25, //
  0.3, 0.42, 0.31, 0.38, 0.55, 0.65, 0.65,
];
const _lower = <double>[
  0.55, 0.62, 0.66, 0.65, 0.65, 0.65, 0.62, //
  0.62, 0.63, 0.66, 0.68, 0.76, 0.83, 0.83,
];

// How far the glow over the rim reaches.
const _halo = <double>[
  1.6, 4.5, 4.5, 5.5, 6, 7, 8, //
  9, 12, 19, 27, 33, 36, 38,
];

// How far under the line its light drops, as a part of the way to the dark.
const _fall = <double>[
  0.048, 0.045, 0.038, 0.032, 0.024, 0.018, 0.016, //
  0.026, 0.036, 0.065, 0.085, 0.09, 0.09, 0.09,
];

// How much of the ribbon's opening goes to the left, for each column.
const _aside = <double>[
  1, 1, 1, 1, 1, 1, 1, //
  1, 0.9, 0.7, 0.45, 0.25, 0.1, 0,
];

// The colors of each row, left to right, on two lines. The rows, from the top:
//  1-3   the blade's edge: over it, on it and under it
//  4-5   the gap between the blade and the rim
//  6-7   the glow over the rim
//  8     the rim
//  9-11  the ribbon, from the rim to its deepest blue
//  12    the deepest blue
//  13    the thin line
//  14-17 the light under the line
//  18    the black where it ends
const _ribbonColors = '''
5a85fe 83a2fe 9ab1fd b4cbfd e4dcfe ecc4f6 d79cf0
    c08ef2 b293fe 8892fd 0a1c6c 000002 000000 000000
5a85fe 8ea8fe adc3fe dcd8fe cfd0fe 8790fd 8b80f4
    7b77ee 6f78f6 3464f0 02105c 000002 000000 000000
5a85fe 96acfe dcdffe d8d4fd 86a0fd 4a60ea 3942b3
    3744b3 2540b3 0b2388 01052e 000002 000000 000000
5a85fe 9fb1fe f2ebfd dbd6fd 7f8dfe 4248d0 2b2d86
    1f2373 14113d 04010f 020105 02020a 03030f 040416
5a85fe a6b7fe f6eefc dcd6fd 8d93fb 4b53dd 2b3191
    212571 1e1c4f 28173a 120c2a 0d0a2d 0f1048 1a1e60
5a85fe a7b9fe f1e8fc dcd8fd a6a7fe 606af6 3a48bf
    303eab 353898 46307c 3d316d 383884 4750ac 5c60d0
5a85fe a9bbfd f2eaff e9dffb c8c3fc 8e90fa 646bf4
    6766f1 685beb 7f60e4 7f64e2 806aec 9f83f6 d1a4f6
5a85fe a9bbfd f1ebfd f4e7fd e1dbfd cecafd c5b7fe
    c7b2fe c9a3fd dea0fd ea9afd eb9ff7 f8b9e9 f8b9e9
5a85fe a9bafd f1ebfd f5e8fd e2dcfd cdcafd c3b8fe
    bfb5fd c6b7fe cfbcfd d0bffc d0cbfe d8d2fd d4cffe
5a85fe a8b9fd f1ecfd f6e9fd e3dbfd c7c5fe adadfd
    9ba4fd 9ba9fe 9ea7fd 8a94fd 8c99fd 969ffe 9aa4fe
5a85fe a7b6fe eeeafe f4eafd e1d8fe b5b6fd 8f9dfd
    6f86fe 788cfc 7283fc 5a69fd 4e5afd 4c58fe 4a5cff
5a85fe a3b2fe e5e4fd eae7fc ded8fd a6a8f9 949bf4
    8090fa 7384fe 5e70fd 5148f8 3339fb 2039ff 1a36ff
587dfe 899afc afb6fe afb6fd bcc2fe cdd0ff d6dcff
    d8caff cdaaff 9f67c4 744690 442f77 181b7c 0a168b
4b69fe 4a59fd 5e65fd 5f66fa 6268fa 5a65ef 6270f1
    7276ef 7e74e9 67489f 4e2c70 302061 151769 081176
2c40ff 3040da 3743ca 3a42c0 3942b5 313eae 2f3ba4
    343a93 3c3e9a 4d388a 472a6e 2d1f5f 151667 081172
141d8c 161e7b 1a207a 1b2073 1b216d 181f65 171751
    1a1345 1b154a 221855 261750 1c124c 0c0e4f 070b59
020137 020229 040429 06062a 050423 06051e 050419
    040316 070319 0a0522 0a0323 070427 04022a 02042b
000000 000000 000000 000000 000000 000000 000000
    000000 000000 000000 000000 000000 000000 000000
''';

OMeshRect _ribbon(double fan) {
  // The ribbon opens from its rim: its curves stand [by] times as far from the
  // rim. Past 1, their lower ends mostly move down and little to the left.
  _Curve spread(_Curve curve, double by) => [
        for (var i = 0; i < curve.length; i++)
          _rim[i] +
              (curve[i] - _rim[i])
                  .scale(by > 1 ? 1 + (by - 1) * _aside[i] : by, by),
      ];
  final line = spread(_line, fan);
  // In a thin ribbon the blue stays clear of the line, so the glow at the end
  // of the line keeps a soft border.
  final deep = spread(_deep, fan < 1 ? fan - 0.35 * (1 - fan) : fan);
  // The dark under the line moves with it.
  final dark = [
    for (var i = 0; i < line.length; i++) _dark[i] + line[i] - _line[i],
  ];
  return _sheet(
    [
      // The blade's edge and the gap between it and the rim.
      _lowered(_blade, (i) => -_over[i]),
      _blade,
      _lowered(_blade, (i) => _under[i]),
      _between(_blade, _rim, (i) => _upper[i]),
      _between(_blade, _rim, (i) => _lower[i]),
      _lowered(_rim, (i) => -_halo[i]),
      _lowered(_rim, (i) => -_halo[i] / 2.4),
      // The ribbon.
      _rim,
      for (final f in const [0.1, 0.3, 0.62]) _between(_rim, deep, (_) => f),
      deep,
      line,
      // The light under the line.
      _between(line, dark, (i) => _fall[i]),
      for (final f in const [0.1, 0.21, 0.45, 1.0])
        _between(line, dark, (_) => f),
    ],
    _ribbonColors,
    open: true,
  );
}

final GalleryEntry glideEntry = stillLayers(
  'Glide',
  'A dome of nested arcs under one sheet whose rows squeeze together at the '
      'bright point and fan out into the ribbon.',
  (k) => [
    _dome(lerpD(0.55, 1.45, k[0])),
    _ribbon(k[1]),
  ],
  knobs: const [Knob('Dome', 0.5), Knob('Ribbon', 1, min: 0.6, max: 1.45)],
  aspect: _width / _height,
);
