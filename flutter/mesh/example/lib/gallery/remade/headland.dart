import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const headlandGrain = OMeshGrain(
  amount: 0.021,
  scatter: 1.5,
  shadows: 0.35,
  midtones: 1,
  highlights: 0.12,
);

final GalleryEntry headlandEntry = stillLayers(
  'Headland',
  'Two meshes of curved rows: a sky that lights up towards the ridge, and '
      'the land over it, whose rows sit close together at the ridge and part '
      'at one tip into a headland and a blue beam.',
  (k) => [_sky(k[0], k[2]), _land(k[0], k[1])],
  knobs: const [
    Knob('Rise', 0.5),
    Knob('Beam', 0.5),
    Knob('Afterglow', 0.5),
  ],
  aspect: 1232 / 928,
);

/// One row of a mesh: a height and a color at every column.
typedef _Row = ({List<double> ys, List<Color> colors});

/// The picture is laid out on a sheet of this size.
const _width = 1232.0;
const _height = 928.0;

/// The black the ground and the top of the sky end in.
const _ground = C(0xff020200);

/// The height at [x] of a smooth curve through the points ([xs], [ys]).
double _through(List<double> xs, List<double> ys, double x) {
  final last = xs.length - 1;
  double chord(int i) => (ys[i + 1] - ys[i]) / (xs[i + 1] - xs[i]);
  double slope(int i) {
    if (i == 0) return chord(0);
    if (i == last) return chord(last - 1);
    final before = xs[i] - xs[i - 1];
    final after = xs[i + 1] - xs[i];
    return (chord(i - 1) * after + chord(i) * before) / (before + after);
  }

  if (x <= xs.first) return ys.first + slope(0) * (x - xs.first);
  if (x >= xs[last]) return ys[last] + slope(last) * (x - xs[last]);
  final i = xs.lastIndexWhere((p) => p <= x);
  final w = xs[i + 1] - xs[i];
  final t = (x - xs[i]) / w;
  final s = 1 - t;
  return s * s * (1 + 2 * t) * ys[i] +
      t * t * (3 - 2 * t) * ys[i + 1] +
      s * t * w * (s * slope(i) - t * slope(i + 1));
}

/// A mesh whose rows are smooth curves through the points of [rows], with a
/// column at each of [xs].
OMeshRect _rows(List<double> xs, List<_Row> rows, {Color? bg}) {
  final span = xs.last - xs.first;
  return surface(
    cols: xs.length,
    rows: rows.length,
    us: [for (final x in xs) (x - xs.first) / span],
    bg: bg,
    at: (row, u) {
      final x = xs.first + span * u;
      return Offset(x / _width, _through(xs, rows[row].ys, x) / _height);
    },
    color: (row, col, _) => rows[row].colors[col],
  );
}

/// 0 up to [from], 1 from [to] on, and smooth between them.
double _step(double from, double to, double x) =>
    smooth((x - from) / (to - from));

/// How far the ridge is lifted at [x].
double _lift(double rise, double x) => (rise - 0.5) * 190 * _step(300, 1230, x);

/// The sky, from black at the top to the light along the ridge. Its last
/// row runs on under the land. [glow] pulls the pink up on the left, and the
/// rows bunch up or spread out above the ridge as it is lifted by [rise].
OMeshRect _sky(double rise, double glow) {
  const pull = [0, 0.1, 0.3, 0.6, 0.85, 1, 1, 1, 0.9, 0.65, 0.25, 0];
  double height(int row, int col) {
    final x = _skyXs[col];
    final y = _skyRows[row].ys[col];
    final near = y / _skyRows.last.ys[col];
    return y -
        _lift(rise, x) * near * near -
        (glow - 0.5) * 130 * pull[row] * (1 - _step(250, 900, x));
  }

  return _rows(
    _skyXs,
    [
      for (final (r, row) in _skyRows.indexed)
        (
          ys: [for (var c = 0; c < _skyXs.length; c++) height(r, c)],
          colors: row.colors,
        ),
    ],
    bg: _ground,
  );
}

/// Everything below the ridge: the headland, the blue beam and the ground.
/// Its first row has the colors of the sky it lies on. [rise] lifts the rows
/// of the headland, the last one a little less than the rest, and [beam]
/// opens or closes the rows of the beam like a fan, away from its tip.
OMeshRect _land(double rise, double beam) {
  // The rows of the ridge and the headland; the rest draw the beam and
  // the ground.
  const lifted = 6;
  double height(int row, int col) {
    final x = _landXs[col];
    final y = _landRows[row].ys[col];
    if (row < lifted) {
      return y - _lift(rise, x) * (row == lifted - 1 ? 0.8 : 1);
    }
    final top = _landRows[lifted].ys[col];
    return top + (y - top) * (1 + (beam - 0.5) * 0.8 * _step(300, 900, x));
  }

  return _rows(_landXs, [
    for (final (r, row) in _landRows.indexed)
      (
        ys: [for (var c = 0; c < _landXs.length; c++) height(r, c)],
        colors: row.colors,
      ),
  ]);
}

const _skyXs = <double>[-12, 230, 500, 640, 740, 900, 1070, 1244];

const _skyRows = <_Row>[
  // Black at the top.
  (
    ys: [-10, -10, -10, -10, -10, -10, -10, -10],
    colors: [
      C(0xff04080b),
      C(0xff020503),
      _ground,
      _ground,
      _ground,
      _ground,
      C(0xff010100),
      C(0xff040603),
    ],
  ),
  (
    ys: [18, 95, 148, 166, 172, 180, 178, 155],
    colors: [
      C(0xff050a11),
      C(0xff040910),
      C(0xff050a10),
      C(0xff040a10),
      C(0xff040a0f),
      C(0xff040a0e),
      C(0xff040a0f),
      C(0xff050b13),
    ],
  ),
  // Dark blue.
  (
    ys: [145, 198, 240, 250, 254, 258, 252, 232],
    colors: [
      C(0xff061439),
      C(0xff061437),
      C(0xff061540),
      C(0xff06143b),
      C(0xff06143a),
      C(0xff061337),
      C(0xff071538),
      C(0xff07163c),
    ],
  ),
  (
    ys: [245, 310, 336, 340, 344, 348, 337, 305],
    colors: [
      C(0xff142a78),
      C(0xff182f86),
      C(0xff1a338e),
      C(0xff18318b),
      C(0xff19328d),
      C(0xff183591),
      C(0xff17348d),
      C(0xff163081),
    ],
  ),
  // Blue.
  (
    ys: [328, 374, 388, 392, 389, 385, 372, 342],
    colors: [
      C(0xff2e48ad),
      C(0xff3247ae),
      C(0xff334ab2),
      C(0xff2e4bb3),
      C(0xff2c4cb5),
      C(0xff2d4eb7),
      C(0xff2c4db4),
      C(0xff2749ad),
    ],
  ),
  (
    ys: [376, 414, 425, 425, 420, 406, 388, 363],
    colors: [
      C(0xff4b5ac3),
      C(0xff4b55bf),
      C(0xff465cc4),
      C(0xff435fc8),
      C(0xff4060c9),
      C(0xff3d60c8),
      C(0xff385cc4),
      C(0xff385cc0),
    ],
  ),
  // Violet on the left, pale blue on the right.
  (
    ys: [424, 451, 460, 462, 451, 424, 400, 380],
    colors: [
      C(0xff775fc4),
      C(0xff6e57b8),
      C(0xff6164c9),
      C(0xff5e70d4),
      C(0xff5873d8),
      C(0xff4c6fd4),
      C(0xff4368ce),
      C(0xff466ccf),
    ],
  ),
  (
    ys: [468, 488, 500, 500, 481, 440, 408, 389],
    colors: [
      C(0xffb55ba1),
      C(0xffa8569b),
      C(0xff9666b7),
      C(0xff8c76cf),
      C(0xff717edd),
      C(0xff587cdc),
      C(0xff496fd3),
      C(0xff4c72d3),
    ],
  ),
  // Pink.
  (
    ys: [508, 524, 540, 534, 505, 453, 413, 395],
    colors: [
      C(0xffe65783),
      C(0xffe15483),
      C(0xffdb6398),
      C(0xffc274b9),
      C(0xff8c81d9),
      C(0xff6186e1),
      C(0xff4d73d6),
      C(0xff4f77d5),
    ],
  ),
  (
    ys: [555, 561, 574, 560, 522, 461, 418, 400],
    colors: [
      C(0xfff06778),
      C(0xffee617a),
      C(0xfff37592),
      C(0xffeb79af),
      C(0xffa083d6),
      C(0xff6388e3),
      C(0xff4e74d7),
      C(0xff5077d5),
    ],
  ),
  // Orange.
  (
    ys: [600, 603, 609, 573, 531, 465, 420, 402],
    colors: [
      C(0xfff99476),
      C(0xfff78e7b),
      C(0xfff7a09d),
      C(0xfff384b1),
      C(0xffab83d4),
      C(0xff6488e4),
      C(0xff4e74d7),
      C(0xff5078d4),
    ],
  ),
  // The light behind the ridge.
  (
    ys: [642, 647, 632, 594, 551, 481, 435, 417],
    colors: [
      C(0xfffda277),
      C(0xfffba087),
      C(0xfffaa4bf),
      C(0xfff78ab6),
      C(0xffaf84d3),
      C(0xff6588e4),
      C(0xff4d73d6),
      C(0xff5078d5),
    ],
  ),
];

const _landXs = <double>[
  -12,
  185,
  248,
  294,
  334,
  385,
  450,
  530,
  620,
  735,
  860,
  1070,
  1244,
];

const _landRows = <_Row>[
  // The light along the ridge.
  (
    ys: [632, 638, 641, 643, 640, 640, 631, 617, 593, 549, 485, 420, 403],
    colors: [
      C(0xfffca076),
      C(0xfffa9f80),
      C(0xfffb9f89),
      C(0xfffb9f93),
      C(0xfffba19d),
      C(0xfffba2ac),
      C(0xfff9a4b3),
      C(0xfffaa2b5),
      C(0xfff88ab1),
      C(0xffb284d3),
      C(0xff7489e2),
      C(0xff4f75d8),
      C(0xff5178d6),
    ],
  ),
  (
    ys: [653, 655, 655, 656, 653, 650, 638, 623, 600, 558, 500, 434, 418],
    colors: [
      C(0xfff9876a),
      C(0xfff98374),
      C(0xfffa868b),
      C(0xfff58ca9),
      C(0xfff394be),
      C(0xffe28ac6),
      C(0xffe385b8),
      C(0xffc76faf),
      C(0xffad60ac),
      C(0xff8769c9),
      C(0xff596fd6),
      C(0xff4267cf),
      C(0xff476dd2),
    ],
  ),
  // The edge of the ridge.
  (
    ys: [667, 667, 665, 664, 660, 658, 646, 629, 605, 565, 511, 446, 431],
    colors: [
      C(0xfff76757),
      C(0xfff36562),
      C(0xfff1687a),
      C(0xffe372a7),
      C(0xffd884c7),
      C(0xffb57dcd),
      C(0xffa66cbe),
      C(0xff8953a7),
      C(0xff6d449c),
      C(0xff4c4ab5),
      C(0xff304ebb),
      C(0xff284bb6),
      C(0xff2b52bc),
    ],
  ),
  (
    ys: [679, 678, 674, 671, 667, 665, 656, 638, 612, 574, 524, 460, 446],
    colors: [
      C(0xffee4a43),
      C(0xffe54447),
      C(0xffd94a5e),
      C(0xffc4609b),
      C(0xffb67ccb),
      C(0xff9e79d1),
      C(0xff7f5cb6),
      C(0xff673b86),
      C(0xff4f2f71),
      C(0xff23297d),
      C(0xff142b83),
      C(0xff0f2a7e),
      C(0xff122c7f),
    ],
  ),
  (
    ys: [688, 686, 681, 677, 672, 672, 668, 652, 632, 590, 545, 477, 463],
    colors: [
      C(0xffd03730),
      C(0xffbf3233),
      C(0xffb83947),
      C(0xffab5088),
      C(0xffa476ca),
      C(0xff8b77d4),
      C(0xff6253b3),
      C(0xff4a2a64),
      C(0xff2b1629),
      C(0xff131433),
      C(0xff051231),
      C(0xff04163f),
      C(0xff05143c),
    ],
  ),
  // The black of the headland.
  (
    ys: [695, 693, 687, 682, 677, 679, 680, 673, 664, 627, 576, 506, 494],
    colors: [
      C(0xffaf2b28),
      C(0xff9b2526),
      C(0xff9f2b36),
      C(0xff9b4375),
      C(0xff8f6fcb),
      C(0xff7d75d8),
      C(0xff5352b7),
      C(0xff2d2565),
      C(0xff140d13),
      C(0xff050402),
      C(0xff020301),
      C(0xff020301),
      C(0xff020301),
    ],
  ),
  // The top of the beam.
  (
    ys: [702, 700, 693, 686, 681, 685, 690, 690, 692, 699, 699, 692, 686],
    colors: [
      C(0xff90211e),
      C(0xff791a1a),
      C(0xff852028),
      C(0xff903963),
      C(0xff8c65c2),
      C(0xff7173d7),
      C(0xff4c54bf),
      C(0xff242b7c),
      C(0xff0a1439),
      C(0xff040e1a),
      C(0xff040808),
      C(0xff040603),
      C(0xff050704),
    ],
  ),
  (
    ys: [709, 707, 699, 690, 685, 690, 701, 707, 716, 730, 743, 752, 750],
    colors: [
      C(0xff711814),
      C(0xff5c1112),
      C(0xff6c171b),
      C(0xff832f50),
      C(0xff825bb8),
      C(0xff6c71d5),
      C(0xff475ec8),
      C(0xff26379f),
      C(0xff0e2372),
      C(0xff071c55),
      C(0xff061648),
      C(0xff051337),
      C(0xff06133d),
    ],
  ),
  (
    ys: [717, 715, 707, 694, 689, 696, 711, 729, 742, 764, 781, 795, 798],
    colors: [
      C(0xff53120e),
      C(0xff400c0b),
      C(0xff4d0f0f),
      C(0xff75273d),
      C(0xff764fa8),
      C(0xff6168d0),
      C(0xff475fcb),
      C(0xff3151be),
      C(0xff2142b2),
      C(0xff1b3ba8),
      C(0xff16359b),
      C(0xff112d8a),
      C(0xff153699),
    ],
  ),
  // The middle of the beam.
  (
    ys: [727, 724, 715, 699, 693, 703, 721, 744, 768, 800, 825, 845, 850],
    colors: [
      C(0xff330b08),
      C(0xff270905),
      C(0xff2f0c08),
      C(0xff641d2b),
      C(0xff694291),
      C(0xff5057c1),
      C(0xff3d57c5),
      C(0xff3355c1),
      C(0xff3258c7),
      C(0xff355bca),
      C(0xff355ecb),
      C(0xff335dc9),
      C(0xff3e69ce),
    ],
  ),
  (
    ys: [738, 734, 726, 707, 701, 711, 731, 756, 788, 825, 858, 886, 900],
    colors: [
      C(0xff1b0804),
      C(0xff170704),
      C(0xff1e0805),
      C(0xff441217),
      C(0xff4f2a5b),
      C(0xff3b3b9b),
      C(0xff2a3da3),
      C(0xff1e3ea5),
      C(0xff1b3ca5),
      C(0xff2044b2),
      C(0xff274fbd),
      C(0xff3b65ce),
      C(0xff4c76d8),
    ],
  ),
  // The lower edge of the beam.
  (
    ys: [750, 745, 738, 717, 711, 721, 743, 771, 803, 843, 887, 930, 965],
    colors: [
      C(0xff0f0502),
      C(0xff0f0502),
      C(0xff110503),
      C(0xff250a09),
      C(0xff331423),
      C(0xff271e4d),
      C(0xff121a49),
      C(0xff061944),
      C(0xff081e59),
      C(0xff0c2673),
      C(0xff0f2c83),
      C(0xff254bba),
      C(0xff3560c8),
    ],
  ),
  (
    ys: [765, 760, 754, 738, 730, 735, 752, 781, 820, 865, 921, 985, 1015],
    colors: [
      C(0xff090401),
      C(0xff090401),
      C(0xff090401),
      C(0xff0e0503),
      C(0xff120706),
      C(0xff120b0c),
      C(0xff0b0e17),
      C(0xff060d15),
      C(0xff050d14),
      C(0xff031227),
      C(0xff051536),
      C(0xff0a2060),
      C(0xff15349a),
    ],
  ),
  // The black of the ground.
  (
    ys: [812, 806, 798, 790, 774, 768, 775, 801, 846, 906, 965, 1060, 1100],
    colors: [
      _ground,
      _ground,
      _ground,
      _ground,
      _ground,
      _ground,
      _ground,
      _ground,
      _ground,
      _ground,
      _ground,
      _ground,
      _ground,
    ],
  ),
];
