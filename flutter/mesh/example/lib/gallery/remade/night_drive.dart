import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// The grain every mesh of the example is drawn with.
const nightDriveGrain = OMeshGrain(
  amount: 0.016,
  scatter: 0,
  shadows: 0.5,
  midtones: 1,
  highlights: 0.4,
);

final GalleryEntry nightDriveEntry = stillLayers(
  'Night Drive',
  'Eight stacked meshes: sky, dunes and a river of light, then fans whose '
      'rows are the trails, bunched on the right and spread towards the '
      'viewer.',
  _build,
  knobs: const [
    Knob('Hills', 0.32),
    Knob('Sweep', 0.5),
    Knob('Glow', _trueGlow),
  ],
  tessellation: 16,
  aspect: _w / _h,
);

/// The size of the canvas every point below is written on.
const _w = 816.0;
const _h = 1456.0;

/// One row of a mesh: where it passes at each column, and its colors there.
class _Row {
  const _Row(
    this.points,
    this.colors, {
    this.slopes,
    this.core = 0,
    this.opening = 1,
    this.pull = 1,
  });

  final List<Offset> points;
  final List<Color> colors;

  /// The direction of travel at each column; worked out from the points when
  /// null.
  final List<Offset>? slopes;

  /// How tightly the color of the row is packed around it: 0 for an even
  /// blend into the next row, 1 for a hot thin line with a long falloff.
  final double core;

  /// How much of [core] there is at the first column.
  final double opening;

  /// How far the row swings out between its first two columns: its handles
  /// there are this many times as long.
  final double pull;

  /// How tightly the color is packed around the row at column [c].
  double coreAt(int c) => c == 0 ? core * opening : core;
}

/// How long the handles of a row are between two columns, as shares of the
/// way: where it leaves the first and where it reaches the second.
typedef _Reach = (double, double);

/// How far from a line its color has half faded where the line is thinnest.
const _thinnest = 1.8;

/// A mesh whose rows are smooth curves through their points.
OMeshRect _weave(List<_Row> rows, {List<_Reach>? reach, Color? bg}) {
  final cols = rows.first.points.length;
  OVertex v(Offset o) => OVertex(o.dx / _w, o.dy / _h);

  final vertices = <OVertex>[];
  for (final (r, row) in rows.indexed) {
    final p = row.points;
    final along = row.slopes ?? _tangents(p);
    for (var c = 0; c < cols; c++) {
      final way = along[c] / along[c].distance;

      // Short next to a bright core and long next to the row it fades into,
      // which squeezes the change of color up against the core. Rows that
      // lie close together are squeezed less, so no line gets thinner than
      // [_thinnest]: with the handles drawn all the way in, a color has half
      // faded an eighth of the way across, 0.375 short of the middle.
      Offset toward(_Row to) {
        final gap = to.points[c] - p[c];
        final apart = (gap.dx * way.dy - gap.dy * way.dx).abs();
        final most = apart < 2 * _thinnest
            ? 0.0
            : math.min((0.5 - _thinnest / apart) / 0.375, 1);
        return p[c] +
            gap *
                ((1 + 2 * math.min(to.coreAt(c), most)) /
                    3 *
                    (1 - math.min(row.coreAt(c), most)));
      }

      Offset handle(int to, double share) {
        final pull = c + to == 1 ? row.pull : 1;
        return p[c] + way * ((p[to] - p[c]).distance * share * pull);
      }

      vertices.add(
        BezierOVertex(
          p[c].dx / _w,
          p[c].dy / _h,
          north: r > 0 ? v(toward(rows[r - 1])) : null,
          south: r < rows.length - 1 ? v(toward(rows[r + 1])) : null,
          west: c > 0 ? v(handle(c - 1, -(reach?[c - 1].$2 ?? 0.36))) : null,
          east: c < cols - 1 ? v(handle(c + 1, reach?[c].$1 ?? 0.36)) : null,
        ),
      );
    }
  }
  return OMeshRect(
    width: cols,
    height: rows.length,
    backgroundColor: bg,
    vertices: vertices,
    colors: [for (final row in rows) ...row.colors],
  );
}

/// The direction of a smooth curve at each of the points it passes.
List<Offset> _tangents(List<Offset> p) {
  final n = p.length;
  Offset unit(int i) => (p[i + 1] - p[i]) / (p[i + 1] - p[i]).distance;
  final middle = <Offset>[
    for (var i = 1; i < n - 1; i++)
      () {
        final before = (p[i] - p[i - 1]).distance;
        final after = (p[i + 1] - p[i]).distance;
        return (unit(i - 1) * after + unit(i) * before) / (before + after);
      }(),
  ];
  return [
    unit(0) * 2 - middle.first,
    ...middle,
    unit(n - 2) * 2 - middle.last,
  ];
}

/// Rows that share their columns: the x of each column, then for every row
/// the y and the color at each of them.
List<_Row> _level(List<double> xs, List<(List<double>, List<int>)> rows) => [
      for (final (ys, colors) in rows)
        _Row(
          [for (final (i, x) in xs.indexed) Offset(x, ys[i])],
          [for (final c in colors) C(c)],
        ),
    ];

List<OMeshRect> _build(List<double> k) {
  final [hills, sweep, glow] = k;
  return [
    _sky,
    _dunes(lerpD(0.72, 1.6, hills), smooth((hills - 0.32) / 0.68) * 0.86),
    _weave(_lit(_river, glow)),
    _weave(_lit(_bend, glow), reach: _bendReach),
    _weave(_lit(_nearDune, glow)),
    for (final trails in [_blueTrails, _violetTrails])
      _weave(
        _lit(_fan(_coolGuides, trails, sweep), glow),
        reach: _coolReach,
      ),
    _weave(_lit(_fan(_warmGuides, _warmTrails, sweep, still: 724), glow)),
  ];
}

/// The glow at which the trails have the colors they are written with.
const _trueGlow = 0.6;

/// [color] burnt down: dark, and redder than it was.
Color _ember(Color color) => color.withValues(
      red: color.r * 0.42,
      green: color.g * 0.1,
      blue: color.b * 0.42,
    );

/// [color] turned up, the more the darker it is. Black stays black.
Color _flare(Color color) {
  final top = math.max(color.r, math.max(color.g, color.b));
  final gain = 1 + 1.1 * (1 - top);
  return color.withValues(
    red: color.r * gain,
    green: color.g * gain,
    blue: color.b * gain,
  );
}

/// How dark the light between two lines gets at the lowest glow, where they
/// are as close as they come and where there is room between them.
const _shade = (0.5, 1.0);

/// [rows] with the light between the bright lines burnt down, most of all
/// where they lie apart, or turned up while the lines spill wider into it.
List<_Row> _lit(List<_Row> rows, double glow) {
  final under = math.max<double>(0, 1 - glow / _trueGlow);
  final over = math.max<double>(0, (glow - _trueGlow) / (1 - _trueGlow));

  // The color at column [c] of row [r].
  Color light(int r, int c) {
    final own = rows[r].colors[c];
    if (over > 0) return mix(own, _flare(own), over);
    if (rows[r].core > 0) return own;
    final next = rows[r == 0 ? 1 : r - 1];
    final room = (next.points[c] - rows[r].points[c]).distance / 4;
    final shade = lerpD(_shade.$1, _shade.$2, smooth(room));
    return mix(own, _ember(own), under * shade);
  }

  return [
    for (final (r, row) in rows.indexed)
      _Row(
        row.points,
        [for (var c = 0; c < row.colors.length; c++) light(r, c)],
        slopes: row.slopes,
        core: row.core * (1 - 0.6 * over),
        opening: row.opening,
        pull: row.pull,
      ),
  ];
}

/// Black overhead, with a glow along the horizon: blue on the left, plum on
/// the right.
final OMeshRect _sky = _weave(
  _level(const [
    -12, 330, 610, 828, //
  ], const [
    (
      [
        90,
        80,
        85,
        100,
      ],
      [
        0x00010204,
        0x0002030a,
        0x00020309,
        0x00010203,
      ]
    ),
    (
      [
        255,
        250,
        255,
        270,
      ],
      [
        0xff02050f,
        0xff07081f,
        0xff0c0a26,
        0xff040814,
      ]
    ),
    (
      [
        368,
        368,
        368,
        372,
      ],
      [
        0xff040a28,
        0xff11123e,
        0xff1f0f42,
        0xff100a26,
      ]
    ),
    (
      [
        437,
        437,
        437,
        437,
      ],
      [
        0xff031036,
        0xff1d1d70,
        0xff3e1f72,
        0xff2a0d34,
      ]
    ),
    (
      [
        530,
        530,
        530,
        530,
      ],
      [
        0xff14287c,
        0xff2e50de,
        0xff8046cc,
        0xff7a2468,
      ]
    ),
  ]),
  bg: black,
);

/// The dunes. The upper rows are the one on the left: a lit rim, and a broad
/// blue stripe that comes off its shoulder and runs down its flank. The lower
/// rows are the two humps on the horizon, with a slit of light between them.
/// The rows where one ends and the other starts are clear, and the first ones
/// lie on top. [shade] turns the valley between them towards a deep blue.
OMeshRect _dunes(double height, double shade) => _weave([
      for (final row in [
        ..._level(const [
          -12, 70, 145, 225, 310, 395, 460, 530, //
        ], const [
          (
            [489, 473, 461, 470, 500, 528, 541, 546],
            [
              0x004a48a0,
              0x004a58c0,
              0x003c58c0,
              0x004c6ad8,
              0x007090f0,
              0x007a90ec,
              0x006a7ce4,
              0x006a78e8,
            ],
          ),
          (
            [491, 475.5, 463.5, 472.5, 503, 531, 545, 550],
            [
              0xff4a48a0,
              0xff5664cc,
              0xff3c58c0,
              0xff4c6ad8,
              0xff6484ea,
              0xff6c84ea,
              0xff6c80e6,
              0x006a78e8,
            ],
          ),
          (
            [494, 486, 475, 486, 519, 547, 556, 555],
            [
              0xff2c2c78,
              0xff5660cf,
              0xff051044,
              0xff010612,
              0xff040c38,
              0xff1c2c88,
              0xff6a74e4,
              0x006a78e8,
            ],
          ),
          (
            [499, 493, 506, 560, 592, 580, 568, 562],
            [
              0xff0a0922,
              0xff2c3a9c,
              0xff1f3aaa,
              0xff1a36a5,
              0xff2238ac,
              0xff1c2c98,
              0xff6e66dc,
              0x006a78e8,
            ],
          ),
          (
            [542, 540, 556, 592, 608, 592, 576, 568],
            [
              0xff020203,
              0xff020206,
              0xff040a28,
              0xff080a3c,
              0xff3038b0,
              0xff3a3cb8,
              0xff7860d8,
              0x008a60e0,
            ],
          ),
          (
            [608, 616, 626, 626, 620, 604, 588, 574],
            [
              0x002c30a8,
              0x0014146c,
              0x00201c84,
              0x002824a4,
              0x005a50d4,
              0x006a56d6,
              0x008a60e0,
              0x008a60e0,
            ],
          ),
        ]),
        ..._level(const [
          310, 395, 450, 506, 542, 598, 645, 740, //
        ], const [
          (
            [503, 479, 491, 497.5, 490, 471, 485, 500],
            [
              0x004a66d4,
              0x006070d4,
              0x008a5cc8,
              0x007c80dc,
              0x006068d8,
              0x007850b4,
              0x006c2c92,
              0x00b862dc,
            ],
          ),
          (
            [505, 481, 493, 499.5, 492, 473, 487, 501],
            [
              0xff4a66d4,
              0xff7888ec,
              0xff917be8,
              0xff8480e0,
              0xff6a70dc,
              0xff7850b4,
              0xff6c2c92,
              0xffb862dc,
            ],
          ),
          (
            [509, 489, 499, 501.5, 495.5, 480, 494, 503],
            [
              0xff2040a0,
              0xff090f3f,
              0xff50286c,
              0xffd890cc,
              0xff4458c4,
              0xff100412,
              0xff400c44,
              0xff9a3cb0,
            ],
          ),
          (
            [518, 513, 511, 502.8, 499.5, 498, 500, 505],
            [
              0xff0a1048,
              0xff200f38,
              0xffa84068,
              0xfff0b0d0,
              0xff3644b4,
              0xff150405,
              0xff320618,
              0xffb547c0,
            ],
          ),
          (
            [525, 527, 520, 504.3, 505, 507, 506, 507],
            [
              0xff3050c0,
              0xffeeb4c0,
              0xffffd0e0,
              0xffd0b0f0,
              0xff2c34a4,
              0xff2a0820,
              0xff48082e,
              0xffc050c0,
            ],
          ),
          (
            [533, 532, 526, 509, 512, 514, 511, 509],
            [
              0xff2a48c0,
              0xff9498ea,
              0xffc4a8f0,
              0xff8488e8,
              0xff262488,
              0xff3a0e48,
              0xff601262,
              0xffe060c8,
            ],
          ),
          (
            [552, 550, 543, 518, 523, 520, 516, 513],
            [
              0xff0e1c70,
              0xff1c32a2,
              0xff748aea,
              0xff4454c8,
              0xff2e2a98,
              0xff5c1a74,
              0xffa034a4,
              0xfff070b0,
            ],
          ),
          (
            [575, 572, 566, 554, 547, 528, 522, 518],
            [
              0xff122080,
              0xff202898,
              0xff6a58d6,
              0xff5a50c8,
              0xffc070e8,
              0xffc850b4,
              0xffe04cb0,
              0xfff080a0,
            ],
          ),
        ]),
      ])
        _Row(
          [for (final p in row.points) _raise(p, height)],
          [
            for (final (c, p) in row.points.indexed)
              _deepen(row.colors[c], shade * smooth((p.dy - 494) / 16)),
          ],
        ),
    ]);

/// [color] turned towards a deep blue, the less the darker it is.
Color _deepen(Color color, double amount) => mix(
      color,
      fade(const C(0xff101c70), color.a),
      amount *
          smooth((math.max(color.r, math.max(color.g, color.b)) - 0.1) * 3),
    );

/// [p] at [height] times its height over the foot of the dunes. On the right,
/// where the dunes run into the river, it stays where it is.
Offset _raise(Offset p, double height) {
  const foot = 560.0;
  if (p.dy > foot) return p;
  final share = lerpD(height, 1, smooth((p.dx - 540) / 150));
  return Offset(p.dx, foot + (p.dy - foot) * share);
}

/// A row of the river: its y at every column, its core, and its color at every
/// column.
typedef _Current = (List<double> ys, double core, List<int> colors);

/// The lines of the river, from its far side to its near one.
const List<_Current> _currents = [
  ([550, 559, 495, 463], 0, [0x0004072e, 0x003a40a8, 0x00702090, 0x00a04080]),
  ([571, 568, 497, 464], 0.5, [0xff04072e, 0x003c44b8, 0xb09038a8, 0xffb85080]),
  (
    [581, 573, 500.5, 465.5],
    0,
    [0xff05093c, 0xb03c38b4, 0xff842a9c, 0xffe06a78]
  ),
  (
    [588, 575, 503.5, 467],
    0.9,
    [0xff5c6cfc, 0xff8066e8, 0xffac46bc, 0xfff07c70]
  ),
  ([594, 578.5, 506, 468], 0, [0xff1b1eaa, 0xff5c48c8, 0xffb03cae, 0xfff0846a]),
  (
    [603, 582, 508.5, 469],
    0.6,
    [0xff5248dc, 0xff9068e8, 0xffe062cc, 0xfff69068]
  ),
  (
    [609, 584.8, 511.5, 470.3],
    0.8,
    [0xff5c4ae0, 0xffb47cf6, 0xffec70cc, 0xfff89c68]
  ),
  ([612, 586.5, 513, 471], 0, [0xff5c40d4, 0xffa466e0, 0xffe454b4, 0xfff69a60]),
  (
    [615, 588.5, 514.5, 471.7],
    0.9,
    [0xffa080ff, 0xffd48cf8, 0xfffa88c4, 0xfffa9074]
  ),
  (
    [619, 591, 516.5, 472.4],
    0,
    [0xff7e48d8, 0xffc06ce0, 0xffee6498, 0xfff08868]
  ),
  (
    [622, 593.5, 518, 473],
    0.5,
    [0xff9c5ce6, 0xffdc8cf0, 0xfffa8498, 0xfff69870]
  ),
  (
    [626.5, 595.8, 520.5, 474.2],
    0.8,
    [0xffc070e8, 0xffee9cf0, 0xffff948c, 0xfffca068]
  ),
  (
    [629.5, 597, 522.5, 475],
    0,
    [0xff9c3cc8, 0xffde84dc, 0xfff0746c, 0xfff4985c]
  ),
  (
    [634, 599.5, 524.5, 476],
    0.9,
    [0xffea84f4, 0xfffcaef4, 0xffff9c80, 0xfffcb06c]
  ),
  (
    [638.5, 601.5, 526.5, 477],
    0,
    [0xffb040b8, 0xffee98da, 0xfff0845c, 0xfff6a860]
  ),
  (
    [644, 603.5, 528.5, 478],
    0.5,
    [0xffe070d0, 0xfffca8dc, 0xfffca068, 0xfffcc07c]
  ),
  (
    [658, 609, 532, 479.5],
    0.5,
    [0xffe656a4, 0xffffb4d8, 0xfff89854, 0xffffcc84]
  ),
  ([690, 615, 537, 482], 0, [0xfff05e7c, 0xfff8a88c, 0xfffcc068, 0xfff8b878]),
  ([734, 650, 560, 494], 0, [0xfff87858, 0xfffdc890, 0xfff0906c, 0xffe07080]),
];

/// The light that pours in from the right and runs out to the left: a sheaf
/// of thin lines, blue along its far side, and orange along its near one.
final List<_Row> _river = [
  for (final (i, (ys, core, colors)) in _currents.indexed)
    _Row(
      [for (final (c, y) in ys.indexed) Offset(_riverColumns[c], y)],
      [for (final c in colors) C(c)],
      core: core,
      slopes: [
        Offset(1, lerpD(0.3, 0, i / (_currents.length - 1))),
        Offset(1, -lerpD(0.36, 0.42, i / (_currents.length - 1))),
        Offset(1, -lerpD(0.1, 0.32, i / (_currents.length - 1))),
        Offset(1, -lerpD(0.14, 0.42, i / (_currents.length - 1))),
      ],
    ),
];

const _riverColumns = [-12.0, 420.0, 690.0, 832.0];

/// A row of the bend: the x of its turn, the y at the right edge of its upper
/// and its lower arm, its core, and its color at each of these points.
typedef _Course = (double, double, double, double core, List<int> colors);

/// The bend in the river: each row comes in from the right, turns back on
/// itself and leaves to the right again, lower down. The outermost ones dive
/// behind the near dune. The innermost ones run out along the foot of the dune
/// behind, blend evenly up its flank and close on a point at the edge.
final List<_Row> _bend = [
  for (final (turn, top, bottom, core, colors) in const <_Course>[
    (474, 467, 1070, 0, [0x00e87088, 0x00f09488, 0x007040d0]),
    (488, 470, 1030, 0, [0xffee7478, 0xfff0a08c, 0xc07c44d8]),
    (499, 471.5, 1005, 0.9, [0xfff48470, 0xffffd4b8, 0xff9450e4]),
    (505, 472.5, 985, 0, [0xffee7c64, 0xfff0ac88, 0xff9c54e6]),
    (516, 473.5, 960, 0.9, [0xfffa9c68, 0xffffe4bc, 0xffa45ae8]),
    (525, 474.5, 930, 0, [0xfff89c58, 0xfff4c070, 0xffb05eea]),
    (538, 475.5, 900, 0, [0xfffcb868, 0xfff6dc88, 0xffc062ec]),
    (553, 477, 850, 0.5, [0xffffe8bc, 0xfffffbea, 0xffe468ec]),
    (562, 479, 770, 0, [0xfffcb488, 0xfff6e6b0, 0xfff060ee]),
    (567, 480.5, 722, 0.8, [0xfff69078, 0xfffff4d0, 0xfff878f0]),
    (576, 482.5, 690, 0, [0xffee7484, 0xfff49c94, 0xfff078ee]),
    (580, 483.5, 680, 0.8, [0xffe4609a, 0xffffaab4, 0xfffcb4f6]),
    (587, 485.5, 672.5, 0, [0xffcc4a92, 0xfff47c9c, 0xffe884ee]),
    (591, 487, 670.5, 0.8, [0xffc04898, 0xffffa4cc, 0xfff4b0fc]),
    (594, 488.5, 668.5, 0, [0xffb03e90, 0xffee60a8, 0xffd87cf0]),
    (597, 490, 666, 0.9, [0xffa83a90, 0xffffa8e4, 0xffe4c0ff]),
    (600.5, 492, 663, 0, [0xff9c328a, 0xffec50ae, 0xff8878ec]),
    (603.5, 494, 657.5, 0.8, [0xff8e2e80, 0xffff88dc, 0xff849cff]),
    (606, 496, 654.5, 0, [0xff8c2c84, 0xffe850b4, 0xff3444cc]),
    (609, 498, 651, 0.9, [0xff80287c, 0xfff468c8, 0xff4c60ec]),
    (617, 502, 645, 0, [0xff6e226c, 0xffd848b4, 0xff1c2ca8]),
    (622, 505, 640, 0.9, [0xff622062, 0xffe05cc4, 0xff2a3abc]),
    (636, 511, 633, 0, [0xff481852, 0xffa838a4, 0xff101c70]),
    (662, 526, 621, 0, [0xff2a1038, 0xff702a8c, 0xff141a64]),
    (700, 546, 609, 0, [0xff180e2c, 0xff34185c, 0xff0c1048]),
    (832, 600, 600, 0, [0xff0a0c28, 0xff0a0c28, 0xff0a0c28]),
  ])
    _Row(
      [Offset(832, top), Offset(turn, 592), Offset(832, bottom)],
      [for (final c in colors) C(c)],
      core: core,
      opening: turn < 570 ? 1 : 0,
      slopes: [
        Offset(-1, lerpD(0.32, 0.52, smooth((turn - 480) / 120))),
        Offset(lerpD(-0.5, 0, smooth((turn - 500) / 85)), 1),
        Offset(1, lerpD(0.06, 0.3, (bottom - 592) / 73)),
      ],
    ),
];

const List<_Reach> _bendReach = [(0.62, 0.05), (0.07, 0.4)];

/// The black dune in front of the river. On the left its flank takes the
/// light, down to the crisp edge of the dark slope in the corner.
final List<_Row> _nearDune = _level(const [
  -12, 130, 215, 300, 400, 500, 650, 800, //
], const [
  (
    [690, 688, 666, 644, 613, 594, 634, 668],
    [
      0x00f8686a,
      0x00fca055,
      0x00ffb45c,
      0x00fcc488,
      0x00e090c8,
      0x00c078b8,
      0x00d060c0,
      0x00c868dc,
    ],
  ),
  (
    [700, 706, 684, 653, 616, 596, 636, 671],
    [
      0xfff8686a,
      0xfffca055,
      0xfffcb868,
      0xffffa070,
      0xffb458a8,
      0xff8440a0,
      0xffc45cd2,
      0x00c868dc,
    ],
  ),
  (
    [707, 722, 707, 674, 635, 608, 651, 686],
    [
      0xfff97068,
      0xfffb8f55,
      0xffe05c64,
      0xffb84480,
      0xff301650,
      0xff0c0612,
      0xff4e2078,
      0x008038c4,
    ],
  ),
  (
    [713, 740, 740, 738, 732, 712, 690, 702],
    [
      0xffec6c78,
      0xfff77560,
      0xffb03868,
      0xff381438,
      0xff06060a,
      0xff020308,
      0xff0e0a3c,
      0x005430b0,
    ],
  ),
  (
    [719, 751, 767, 773, 777, 768, 731, 714],
    [
      0xffd85cac,
      0xffe5689c,
      0xffbc50a8,
      0xff9044b4,
      0xff44309c,
      0xff1c2690,
      0xff14289c,
      0x004030b0,
    ],
  ),
  (
    [729, 762, 783, 790, 796, 796, 762, 726],
    [
      0xff6a2268,
      0xff78307c,
      0xff5e2a80,
      0xff6e38a0,
      0xff4430a4,
      0xff1c30a0,
      0xff1c38a8,
      0x002c44b8,
    ],
  ),
  (
    [762, 810, 854, 876, 880, 856, 795, 742],
    [
      0x00020203,
      0x00060410,
      0x00181060,
      0x00201c80,
      0x00182a90,
      0x001a2c90,
      0x001a2c90,
      0x001a2c90,
    ],
  ),
]);

/// A path that trails follow, [key] along the edge the fan runs out over.
class _Guide {
  const _Guide(this.key, this.points, this.slopes, [this.pull = 1]);

  final double key;
  final List<(double, double)> points;

  /// The direction of travel at every column.
  final List<(double, double)> slopes;

  /// How far the path swings out on its way to the second column.
  final double pull;
}

/// One row of a fan: its key, its core, and its color at every column.
typedef _Trail = (double key, double core, List<int> colors);

/// The rows of a fan of [trails]. A trail between two guides runs between
/// them all the way, so the trails bunch up and spread out with the guides.
///
/// [sweep] swings the middle of the road, away from the near dune or towards
/// it. With [still] the swing dies out evenly from the first trail to that
/// key.
List<_Row> _fan(
  List<_Guide> guides,
  List<_Trail> trails,
  double sweep, {
  double? still,
}) {
  final swing = const Offset(60, 41) * (sweep - 0.5);
  final first = trails.first.$1;

  _Row row(_Trail trail) {
    final (key, core, colors) = trail;
    var i = 0;
    while (i < guides.length - 2 && guides[i + 1].key < key) {
      i++;
    }
    final a = guides[i];
    final b = guides[i + 1];
    final t = (key - a.key) / (b.key - a.key);
    Offset between((double, double) from, (double, double) to) =>
        Offset(lerpD(from.$1, to.$1, t), lerpD(from.$2, to.$2, t));

    final points = [
      for (final (c, p) in a.points.indexed) between(p, b.points[c]),
    ];
    final before = _tangents(points);
    points[1] += swing *
        (still == null ? 1 : math.max(0, (still - key) / (still - first)));
    final after = _tangents(points);
    final near = (points[1] - points[0]).distance;
    final far = (points[2] - points[1]).distance;
    // The slopes turn with the points, all but the first, and less in a fan
    // whose first two columns lie close together.
    Offset slope(int c) {
      final own = between(a.slopes[c], b.slopes[c]);
      return c == 0
          ? own
          : own / own.distance +
              (after[c] - before[c]) * math.min(near / far, 1);
    }

    return _Row(
      points,
      [for (final c in colors) C(c)],
      core: core,
      pull: lerpD(a.pull, b.pull, t),
      slopes: [for (var c = 0; c < points.length; c++) slope(c)],
    );
  }

  return [for (final trail in trails) row(trail)];
}

/// The paths of the cool trails: out of the bend, round, and off the left edge
/// or round the corner of the picture.
const _coolGuides = [
  _Guide(
    815,
    [(638, 654), (600, 684), (-12, 818)],
    [(1, 0.3), (-1, 0.42), (-1, 0.1)],
    1.9,
  ),
  _Guide(
    870,
    [(655, 652), (600, 709), (-12, 874)],
    [(1, 0.35), (-1, 0.34), (-1, 0.22)],
    1.96,
  ),
  _Guide(
    955,
    [(680, 650), (600, 741), (-12, 960)],
    [(1, 0.36), (-1, 0.34), (-1, 0.37)],
    2.05,
  ),
  _Guide(
    1021,
    [(700, 645), (600, 770), (-12, 1027)],
    [(1, 0.37), (-1, 0.36), (-1, 0.48)],
    1.74,
  ),
  _Guide(
    1092,
    [(717, 642), (600, 799), (-12, 1099)],
    [(1, 0.4), (-1, 0.41), (-1, 0.57)],
    1.5,
  ),
  _Guide(
    1193,
    [(736, 645), (600, 817), (-12, 1200)],
    [(1, 0.33), (-1, 0.49), (-1, 0.71)],
    1.65,
  ),
  _Guide(
    1243,
    [(750, 650), (600, 832), (-12, 1251)],
    [(1, 0.34), (-1, 0.535), (-1, 0.73)],
    1.55,
  ),
  _Guide(
    1280,
    [(764, 653), (600, 840), (-12, 1289)],
    [(1, 0.36), (-1, 0.55), (-1, 0.77)],
    1.48,
  ),
  _Guide(
    1391,
    [(796, 659), (600, 875), (-12, 1401)],
    [(1, 0.45), (-1, 0.68), (-1, 0.85)],
    1.3,
  ),
  _Guide(
    1441,
    [(811, 665), (600, 903), (-12, 1452)],
    [(1, 0.5), (-1, 0.76), (-1, 0.91)],
    1.25,
  ),
  _Guide(
    1520,
    [(828, 674), (600, 925), (55, 1475)],
    [(1, 0.58), (-1, 0.83), (-1, 1)],
    1.22,
  ),
  _Guide(
    1620,
    [(850, 684), (600, 955), (130, 1475)],
    [(1, 0.62), (-1, 0.98), (-1, 1.08)],
    1.19,
  ),
];

/// How the handles of the way round the bend share its pull.
const List<_Reach> _coolReach = [(0.14, 0.86), (0.36, 0.36)];

/// The blue trails, from the faint ones along the near dune.
const List<_Trail> _blueTrails = [
  (806, 0, [0x005a2890, 0x00202060, 0x00101838]),
  (815, 1, [0x005a2890, 0x286458c8, 0xa0584eb0]),
  (825, 0, [0x005a2890, 0x00202070, 0x00101438]),
  (863, 0, [0x00401878, 0x20060a34, 0x00080a20]),
  (870, 1, [0x006050d0, 0xd03c48b8, 0xd03a46b8]),
  (877, 0, [0x00502090, 0x28101458, 0x18000410]),
  (896, 0, [0x007a38c8, 0x500e1460, 0x70000410]),
  (903, 1, [0x18a060f0, 0xff4454dc, 0xff2430a0]),
  (910, 0, [0x308c48e4, 0x70141c78, 0xa0010210]),
  (918, 0, [0x408c48e4, 0xb0141c78, 0xff010210]),
  (925, 1, [0x68a870f4, 0xff303cb4, 0xff3858d0]),
  (941, 0, [0x74a050ec, 0xff16208a, 0xff01041a]),
  (955, 0.7, [0x58b468ec, 0xff5070e8, 0xff5890f0]),
  (966, 0, [0x50bc70ea, 0xff182cb0, 0xff021034]),
  (976, 1, [0x50c87cec, 0xff5074f4, 0xff1440ac]),
  (981, 0, [0x50c87cec, 0xff224cc9, 0xff001b84]),
  (989, 0.8, [0x50d484ec, 0xff6ca0ff, 0xff1c60e8]),
  (997, 0, [0x50d888ec, 0xff3a6ce0, 0xff0135b6]),
  (1009, 0, [0x58e08cee, 0xff5c9cfa, 0xff0074ff]),
  (1018, 0.5, [0x60e898f2, 0xffecffff, 0xffc0ffff]),
  (1023.5, 0.5, [0x60e898f2, 0xffecffff, 0xffc0ffff]),
  (1034, 0, [0x60e48cee, 0xff74acf6, 0xff0080ff]),
  (1044, 0, [0x68e48cee, 0xff4c84ec, 0xff0146d0]),
  (1049, 0.8, [0x70e68cee, 0xff90b0ff, 0xff2c80ff]),
  (1057, 0, [0x78e688ee, 0xff5460e4, 0xff0129a8]),
  (1065, 0.5, [0x80e888ee, 0xff9494fc, 0xff1850d8]),
  (1089, 0, [0x88e884ee, 0xff5a38c4, 0xff021458]),
  (1093, 1, [0x88e884ee, 0xff7c68e8, 0xff2040d0]),
  (1111, 0, [0x90ea84ec, 0xff7038c8, 0xff000a2c]),
  (1132, 1, [0xa0ea80ec, 0xff9450d8, 0xff241f78]),
  (1160, 0, [0xa0ee84ec, 0xff983ed4, 0xff0a0a52]),
];

/// The violet, magenta and red trails of the middle of the road. The first row
/// is the last one of the blue trails, so the two meshes meet without a gap.
const List<_Trail> _violetTrails = [
  (1160, 0, [0xa0ee84ec, 0xff983ed4, 0xff0a0a52]),
  (1189, 1, [0xa0f69cf2, 0xffffc8ff, 0xffecb8ff]),
  (1195, 0.6, [0xa0f69cf2, 0xffffc8ff, 0xffecb8ff]),
  (1203, 0, [0xa0f48eee, 0xffdc78ea, 0xff2014a0]),
  (1232, 0, [0xa0f48eee, 0xffde80ea, 0xff2c24c0]),
  (1243, 0.7, [0xa0f69cf0, 0xfff4b0f8, 0xffd0bcff]),
  (1254, 0, [0xa0f6a4f0, 0xffeca0f0, 0xff6240f0]),
  (1272, 0.4, [0xa8f8b4f4, 0xfffff0ff, 0xfff4e8ff]),
  (1287, 0.4, [0xa8f8b4f4, 0xffffdcfc, 0xffd4b0ff]),
  (1296, 0, [0xa0f8acf2, 0xfff29cec, 0xff9448f4]),
  (1310, 1, [0xa0f89ce8, 0xffff9cf4, 0xffa078ff]),
  (1321, 0, [0xa0f89ce8, 0xfff070dc, 0xff7828dc]),
  (1332, 1, [0xa0f89ce8, 0xffffa8f8, 0xffd098ff]),
  (1338, 0, [0xa0f89ce8, 0xfff058cc, 0xff7c18c4]),
  (1360, 1, [0xa0f89ce8, 0xfffc70c8, 0xffa83cc4]),
  (1375, 0, [0xa0f89ce8, 0xfff250b4, 0xff6c1494]),
  (1383, 0.6, [0xa0f89ce8, 0xffffd4f8, 0xffe090ff]),
  (1389, 0.6, [0xa0f89ce8, 0xffffd4f8, 0xffe49cff]),
  (1396, 0, [0xa0f89ce8, 0xffff6cc8, 0xff8828ac]),
  (1402, 1, [0xa0f89ce8, 0xffffa8e8, 0xffb858dc]),
  (1408, 0, [0xa0f89ce8, 0xffff50b8, 0xff7c1494]),
  (1414, 1, [0xa0f89ce8, 0xffff78cc, 0xffc83cc4]),
  (1422, 0, [0xa0f88cd0, 0xfff83c9c, 0xff780864]),
  (1438, 1, [0xa0f88cd0, 0xffff5498, 0xffd82878]),
  (1446, 0, [0xa0f88cd0, 0xfff83080, 0xff600638]),
  (1464, 1, [0xa0f88cd0, 0xffff5c98, 0xffd02080]),
  (1470, 0, [0xa0f88cd0, 0xfff42858, 0xff5a0620]),
  (1516, 0, [0xa0f88cd0, 0xfff02c48, 0xff480410]),
  (1522, 1, [0xa0f88cd0, 0xffff5c68, 0xffd83430]),
  (1530, 0, [0xa0f88cd0, 0xfff23444, 0xff480510]),
  (1620, 0, [0xa0f88cd0, 0xfff86444, 0xffb02010]),
];

/// The paths of the warm fan: in from the right edge, across the middle and
/// off the bottom.
const _warmGuides = [
  _Guide(
    60,
    [(835, 694), (600, 906), (30, 1475)],
    [(-1, 0.75), (-1, 0.9), (-1, 1.02)],
  ),
  _Guide(
    144,
    [(835, 738), (600, 958), (120, 1475)],
    [(-1, 0.85), (-1, 1.04), (-1, 1.08)],
  ),
  _Guide(
    205,
    [(835, 746), (600, 985), (181, 1475)],
    [(-1, 0.92), (-1, 1.15), (-1, 1.18)],
  ),
  _Guide(
    280,
    [(835, 762), (600, 1029), (260, 1475)],
    [(-1, 1.05), (-1, 1.26), (-1, 1.3)],
  ),
  _Guide(
    324,
    [(835, 769), (600, 1058), (306, 1475)],
    [(-1, 1.1), (-1, 1.4), (-1, 1.4)],
  ),
  _Guide(
    357,
    [(835, 775), (600, 1083), (339, 1475)],
    [(-1, 1.15), (-1, 1.5), (-1, 1.49)],
  ),
  _Guide(
    405,
    [(835, 783), (600, 1124), (390, 1475)],
    [(-1, 1.2), (-1, 1.7), (-1, 1.72)],
  ),
  _Guide(
    429,
    [(835, 796), (600, 1164), (414, 1475)],
    [(-1, 1.3), (-1, 1.7), (-1, 1.67)],
  ),
  _Guide(
    496,
    [(835, 818), (600, 1248), (483, 1475)],
    [(-1, 1.4), (-1, 1.98), (-1, 1.95)],
  ),
  _Guide(
    527,
    [(835, 830), (600, 1296), (515, 1475)],
    [(-1, 1.5), (-1, 2.08), (-1, 2.1)],
  ),
  _Guide(
    561,
    [(835, 842), (660, 1212), (549, 1475)],
    [(-1, 1.6), (-1, 2.3), (-1, 2.3)],
  ),
  _Guide(
    599,
    [(835, 858), (690, 1205), (589, 1475)],
    [(-1, 1.75), (-1, 2.5), (-1, 2.55)],
  ),
  _Guide(
    660,
    [(835, 900), (735, 1190), (653, 1475)],
    [(-1, 2.3), (-1, 3.2), (-1, 3.4)],
  ),
  _Guide(
    701,
    [(835, 975), (757, 1240), (694, 1475)],
    [(-1, 3), (-1, 3.6), (-1, 3.7)],
  ),
  _Guide(
    724,
    [(835, 1005), (776, 1235), (718, 1475)],
    [(-1, 3.6), (-1, 4), (-1, 4.1)],
  ),
  _Guide(
    782,
    [(835, 1185), (806, 1330), (777, 1475)],
    [(-1, 5), (-1, 5), (-1, 5)],
  ),
  _Guide(
    830,
    [(835, 1400), (838, 1440), (832, 1475)],
    [(-0.1, 1), (0, 1), (-0.1, 1)],
  ),
];

/// The warm trails, from the yellow pair to the blue ones in the corner.
const List<_Trail> _warmTrails = [
  (60, 0, [0x00f58cb0, 0x00f54058, 0x00480806]),
  (98, 0, [0xfff87098, 0xfffa4848, 0xff7c1208]),
  (130, 0, [0xfff8907c, 0xfffc6428, 0xffb82410]),
  (138, 0.5, [0xfffff6cc, 0xffffb838, 0xffff8410]),
  (144, 0.5, [0xfffff6cc, 0xfffff07c, 0xffff8410]),
  (152, 0, [0xfff8cc80, 0xffff9428, 0xfff44c18]),
  (172, 0, [0xfff8c880, 0xffff7c20, 0xffe43416]),
  (192, 0, [0xfff8d088, 0xffff9424, 0xfff04a16]),
  (200, 0.5, [0xfffffce0, 0xffffee50, 0xffff9010]),
  (206, 0.5, [0xfffffce0, 0xffffee50, 0xffff9010]),
  (213, 0, [0xfff8d480, 0xffffa028, 0xffd83412]),
  (258, 0, [0xfff8bc60, 0xfff65c16, 0xff681205]),
  (277, 1, [0xfffcc068, 0xffff5c1c, 0xffdc2c14]),
  (296, 0, [0xfff6a850, 0xffe84810, 0xff4e0d03]),
  (322, 0.6, [0xfffabc68, 0xffff6420, 0xffe03416]),
  (331, 0, [0xfff6a44c, 0xffe04010, 0xff540e04]),
  (356, 1, [0xfff6a050, 0xfff44818, 0xffc0260f]),
  (362, 0, [0xfff69848, 0xffd4380e, 0xff5e0f05]),
  (400, 1, [0xffffd880, 0xffff9c44, 0xfff86034]),
  (404.5, 0, [0xfff8b868, 0xfff27430, 0xffdc4024]),
  (409, 1, [0xffffe898, 0xffffc868, 0xfff87444]),
  (418, 0, [0xfff08058, 0xfff45424, 0xffe43c28]),
  (427.5, 0.8, [0xffffd8c4, 0xffffffff, 0xfffff4f0]),
  (430.5, 0.8, [0xffffd8c4, 0xffffffff, 0xfffff4f0]),
  (437, 0, [0xfff47860, 0xfff86844, 0xfff0503c]),
  (490, 0, [0xffe84a58, 0xff9c2006, 0xff5e0f04]),
  (496, 1, [0xffff6a48, 0xffe8401c, 0xffc42c18]),
  (510, 0, [0xffc83c38, 0xff701208, 0xff3a0802]),
  (527, 0.9, [0xffff7c48, 0xffff5420, 0xffc83018]),
  (545, 0, [0xff902828, 0xff3c0a05, 0xff1e0602]),
  (561, 1, [0xffc03448, 0xffa02c1c, 0xff4c1812]),
  (567, 0, [0xff842040, 0xff1c0602, 0xff100301]),
  (652, 0, [0xff180a14, 0xff050201, 0xff000100]),
  (700, 1, [0xff38206c, 0xff181c60, 0xff0a1c50]),
  (714, 0, [0xff201c68, 0xff030c30, 0xff00060c]),
  (721.5, 0.4, [0xff4850d8, 0xff3050f0, 0xff1c44d8]),
  (726.5, 0.4, [0xff4850d8, 0xff3050f0, 0xff1c44d8]),
  (735, 0, [0xff181c70, 0xff02123f, 0xff00122c]),
  (782, 1, [0xff2850d0, 0xff50a0ff, 0xff2c80f8]),
  (830, 0, [0xff001851, 0xff011340, 0xff04133c]),
];
