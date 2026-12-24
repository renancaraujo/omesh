import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// Thin film grain in the blues and a light scatter.
const sunriseArcGrain = OMeshGrain(
  amount: 0.03,
  scatter: 2.6,
  shadows: 0.15,
  midtones: 0.7,
  highlights: 0.4,
);

final GalleryEntry sunriseArcEntry = stillLayers(
  'Sunrise Arc',
  'Stacked meshes whose rows follow the arc: planet, stream of light, haze, '
      'flare, and two thin lines of light.',
  (k) {
    final reach = lerpD(-3.2, 3.4, k[0]);
    final haze = lerpD(0.55, 1.45, k[1]);
    final bend = lerpD(-115, 115, k[2]);

    // The haze stretches away from the third row of the flare mesh.
    double stretch(double own, double x) {
      final foot = _flare[2].line.at(x);
      return foot - (foot - own) * haze;
    }

    return [
      _mesh(_planetX, _planet, bend: bend, bg: black),
      _mesh(_crestX, _stream, bend: bend),
      _mesh(
        _hazeX,
        _haze,
        bend: bend,
        space: OMeshColorSpace.linear,
        smoothColors: false,
        y: (row, x) => stretch(_haze[row].line.at(x), x),
      ),
      _mesh(
        _flareX,
        _flare,
        bend: bend,
        space: OMeshColorSpace.linear,
        x: (row, x) => _pull(x, reach * _slack[row]),
        y: (row, x) {
          final own = _flare[row].line.at(x);
          return row < 2 ? stretch(own, x) : own;
        },
      ),
      _spike(bend),
      _glint(bend),
    ];
  },
  knobs: const [
    Knob('Tail', 0.5),
    Knob('Haze', 0.5),
    Knob('Bend', 0.5),
  ],
  aspect: _width / _height,
);

/// Moves [x] along the red tail, to the right for a positive [reach]. The
/// flare and the right edge stay where they are.
double _pull(double x, double reach) {
  const from = 495.0;
  if (x <= from) return x;
  final t = (x - from) / (_width - from);
  return x + reach * t * t * (1 - t) * (1 - t) * (_width - from);
}

// How much of the pull each row of the flare mesh takes.
const _slack = [0.0, 0.5, 1.0, 1.0, 1.0, 0.6, 0.0];

/// How far the picture moves down at [x] for a [bend]: nothing at the flare,
/// more and more to either side.
double _sag(double bend, double x) {
  final d = (x - 470) / 520;
  return bend * d * d;
}

// Everything below is measured on a sheet this wide and this high.
const _width = 992.0;
const _height = 1200.0;

/// A smooth curve through points, read at any x.
class _Line {
  const _Line(this.xs, this.ys, {this.lift = 0});

  final List<double> xs;
  final List<double> ys;

  /// How far above its points the curve runs.
  final double lift;

  double at(double x) {
    final last = xs.length - 1;
    var i = 0;
    while (i < last - 1 && x > xs[i + 1]) {
      i++;
    }
    final w = xs[i + 1] - xs[i];
    final t = (x - xs[i]) / w;
    final u = 1 - t;
    return ys[i] * u * u * (1 + 2 * t) +
        ys[i + 1] * t * t * (3 - 2 * t) +
        w * t * u * (_slope(i) * u - _slope(i + 1) * t) -
        lift;
  }

  double _slope(int i) {
    double chord(int j) => (ys[j + 1] - ys[j]) / (xs[j + 1] - xs[j]);
    if (i == 0) return chord(0);
    if (i == xs.length - 1) return chord(i - 1);
    final before = xs[i] - xs[i - 1];
    final after = xs[i + 1] - xs[i];
    return (chord(i - 1) * after + chord(i) * before) / (before + after);
  }
}

/// One row of a mesh: where it runs and a color for each column.
class _Row {
  /// A row through [points], a height and a color for each column of [xs].
  _Row(List<double> xs, List<(double, int)> points)
      : line = _Line(xs, [for (final (y, _) in points) y]),
        color = [for (final (_, color) in points) color];

  /// A row that runs along [line].
  _Row.along(this.line, this.color);

  final _Line line;
  final List<int> color;
}

// The crest: the bright line from the left edge through the flare, and the
// top of the lower stream to the right of it.
const _crestX = <double>[
  0,
  100,
  200,
  300,
  370,
  445,
  470,
  495,
  550,
  620,
  710,
  810,
  900,
  992,
];
const _crestY = <double>[
  562,
  559,
  572,
  595,
  621,
  656,
  670,
  686,
  721,
  764,
  803,
  845,
  881,
  894,
];
const _crest = _Line(_crestX, _crestY);
const _crestColor = [
  0xff3860e4,
  0xff62a8fb,
  0xff9ce8fd,
  0xffdcfbff,
  0xfffbffff,
  0xfffffff4,
  0xffffd894,
  0xffff9080,
  0xff4a6aea,
  0xff3667f3,
  0xff3968ed,
  0xff3f78f6,
  0xff4186fc,
  0xff3e74f8,
];

// The first row of the stream, tucked under the flare mesh.
const _crestUnder = _Line(_crestX, _crestY, lift: 3);

// The limb: the edge of the planet.
const _limbX = <double>[
  0,
  100,
  200,
  300,
  350,
  400,
  450,
  500,
  545,
  600,
  650,
  720,
  810,
  900,
  992,
];
const _limbY = <double>[
  622,
  624,
  634,
  655,
  671,
  692,
  723,
  764,
  803,
  849,
  883,
  924,
  966,
  1008,
  1050,
];
const _limb = _Line(_limbX, _limbY);

// The first row of the planet, tucked under the stream.
const _limbUnder = _Line(_limbX, _limbY, lift: 3);

// The haze: from black through a long faint tail and indigo to blue. Its last
// row is tucked under the flare mesh.
const _hazeX = <double>[
  0,
  210,
  400,
  550,
  710,
  850,
  992,
];

// The rows of the haze, top to bottom.
final _haze = [
  _Row(
    _hazeX,
    [
      (-40, 0xff000000),
      (60, 0xff000000),
      (160, 0xff000000),
      (240, 0xff000000),
      (316, 0xff000000),
      (370, 0xff000000),
      (415, 0xff000000),
    ],
  ),
  _Row(
    _hazeX,
    [
      (76, 0xff04080e),
      (170, 0xff04090e),
      (270, 0xff03090e),
      (350, 0xff04070f),
      (424, 0xff04070f),
      (476, 0xff05080f),
      (520, 0xff050810),
    ],
  ),
  _Row(
    _hazeX,
    [
      (126, 0xff0c0e22),
      (222, 0xff0c1020),
      (316, 0xff0c1020),
      (394, 0xff0b0f20),
      (476, 0xff0b0e20),
      (530, 0xff0b0d20),
      (572, 0xff0b0d22),
    ],
  ),
  _Row(
    _hazeX,
    [
      (165, 0xff181e54),
      (255, 0xff1a2050),
      (356, 0xff1a2050),
      (433, 0xff1a2150),
      (519, 0xff192152),
      (570, 0xff181d54),
      (607, 0xff181b56),
    ],
  ),
  _Row(
    _hazeX,
    [
      (211, 0xff223189),
      (294, 0xff223388),
      (390, 0xff22348a),
      (466, 0xff22358c),
      (549, 0xff22378c),
      (602, 0xff21348c),
      (631, 0xff242f8c),
    ],
  ),
  _Row(
    _hazeX,
    [
      (276, 0xff2e46c8),
      (350, 0xff2d49be),
      (430, 0xff2c4ac0),
      (494, 0xff2a48c6),
      (566, 0xff2d51d0),
      (616, 0xff2d50d0),
      (650, 0xff2c44c4),
    ],
  ),
  _Row.along(
    const _Line(_flareX, _flareTop, lift: -3),
    [
      0xff3a64f4,
      0xff3b66f0,
      0xff3c67f2,
      0xff3c6df3,
      0xff3d70f0,
      0xff3867ea,
      0xff3051d4,
    ],
  ),
];

// The light above the crest: blue, the white head of the flare with its red
// tail, and the dark wedge under the tail. Its last row is the crest.
const _flareX = <double>[
  0,
  100,
  210,
  310,
  400,
  445,
  470,
  495,
  550,
  620,
  710,
  810,
  900,
  992,
];
const _flareTop = <double>[
  380,
  390,
  420,
  450,
  485,
  504,
  514,
  526,
  549,
  580,
  618,
  652,
  682,
  700,
];

// The rows of the light above the crest, top to bottom.
final _flare = [
  _Row.along(
    const _Line(_flareX, _flareTop),
    [
      0xff3a64f4,
      0xff3a65f2,
      0xff3b66f0,
      0xff3b66f1,
      0xff3c67f2,
      0xff3c68f2,
      0xff3c69f2,
      0xff3c6af2,
      0xff3c6df3,
      0xff3d6ef2,
      0xff3d70f0,
      0xff3a6aec,
      0xff365ee7,
      0xff3051d4,
    ],
  ),
  _Row(
    _flareX,
    [
      (460, 0xff4782fd),
      (480, 0xff559cfd),
      (500, 0xff579dfc),
      (520, 0xff5597f9),
      (545, 0xff5393f5),
      (563, 0xff5590f4),
      (573, 0xff5a94f2),
      (583, 0xff568ef2),
      (600, 0xff4d82ea),
      (612, 0xff477aeb),
      (634, 0xff4074ed),
      (664, 0xff3d6cee),
      (698, 0xff304fce),
      (715, 0xff2b46c1),
    ],
  ),
  _Row(
    _flareX,
    [
      (540, 0xff3d66f4),
      (540, 0xff5594fe),
      (552, 0xff66b7fc),
      (570, 0xff76cbfb),
      (597, 0xff8dcafa),
      (614, 0xff98bcf4),
      (618, 0xff98b2ec),
      (622, 0xff8ca0e0),
      (631, 0xff7484c4),
      (642, 0xff5c78c4),
      (658, 0xff4b6fcc),
      (685, 0xff3455c4),
      (712, 0xff2a42b0),
      (730, 0xff293aa3),
    ],
  ),
  _Row(
    _flareX,
    [
      (552, 0xff3d64ee),
      (550, 0xff5a98fd),
      (562, 0xff6fbefc),
      (583, 0xff82d9fb),
      (614, 0xffa6dffd),
      (632, 0xffdfc6dd),
      (640, 0xfff8aeb2),
      (647, 0xfffc867e),
      (654, 0xffee5e5a),
      (668, 0xffc05858),
      (684, 0xff6c4c64),
      (705, 0xff2c3c80),
      (728, 0xff21307a),
      (745, 0xff212b74),
    ],
  ),
  _Row(
    _flareX,
    [
      (558, 0xff3b61e7),
      (555, 0xff5c9dfb),
      (567, 0xff78c7fc),
      (588, 0xff8edffb),
      (627, 0xffc6ecfc),
      (650, 0xfffce6dc),
      (663, 0xfffdb48c),
      (674, 0xfffd7472),
      (690, 0xff74466a),
      (704, 0xff36284c),
      (724, 0xff1c1c3c),
      (742, 0xff171a3a),
      (764, 0xff171a48),
      (778, 0xff181b56),
    ],
  ),
  _Row(
    _flareX,
    [
      (560, 0xff3a61e5),
      (557, 0xff5fa0fc),
      (570, 0xff7ccbfb),
      (592, 0xff98e4fb),
      (631, 0xffe4fafe),
      (654, 0xfffffbf0),
      (667, 0xfffcc68c),
      (681, 0xfffd7f74),
      (711, 0xff4450a8),
      (735, 0xff1f2562),
      (768, 0xff1c2464),
      (804, 0xff1f2c80),
      (830, 0xff21348e),
      (848, 0xff242f9c),
    ],
  ),
  _Row.along(_crest, _crestColor),
];

// The light under the crest: a rose band near it, then blue to the limb.
final _stream = [
  _Row.along(_crestUnder, _crestColor),
  _Row(
    _crestX,
    [
      (572, 0xff2d48ca),
      (575, 0xff4674fb),
      (583, 0xff64abfc),
      (606, 0xff96e4fc),
      (635, 0xffd0f6fe),
      (668, 0xfffffaf6),
      (679, 0xfffbbcc9),
      (691, 0xffda8fc0),
      (729, 0xff4676fa),
      (780, 0xff3e7efc),
      (820, 0xff4487fd),
      (865, 0xff468ffc),
      (905, 0xff468ffc),
      (930, 0xff3e79f6),
    ],
  ),
  _Row(
    _crestX,
    [
      (585, 0xff242fa3),
      (590, 0xff3b5de6),
      (603, 0xff7196fb),
      (628, 0xffbcd0ff),
      (647, 0xffd5e3fe),
      (679, 0xffe6beee),
      (688, 0xffdca6de),
      (698, 0xff9886de),
      (745, 0xff4273fe),
      (795, 0xff4486ff),
      (842, 0xff4a97fd),
      (893, 0xff52a3fe),
      (933, 0xff448cfe),
      (958, 0xff346afd),
    ],
  ),
  _Row(
    _crestX,
    [
      (598, 0xff1c2581),
      (607, 0xff2f40b4),
      (617, 0xff5381fa),
      (641, 0xff79cbfe),
      (661, 0xffa6d1f3),
      (694, 0xff8099e4),
      (703, 0xff728eea),
      (714, 0xff5c7ef0),
      (762, 0xff4678ff),
      (815, 0xff5195fd),
      (868, 0xff5aa9fe),
      (922, 0xff55a2fc),
      (962, 0xff4385ff),
      (988, 0xff3462fd),
    ],
  ),
  _Row.along(
    _limb,
    [
      0xff161c5e,
      0xff3448b0,
      0xff5680e8,
      0xff84ccfc,
      0xff92d7f9,
      0xff8493dc,
      0xff5e84ee,
      0xff547bf3,
      0xff5688fe,
      0xff63a5fe,
      0xff72b7fe,
      0xff619cfe,
      0xff4471fe,
      0xff314ee9,
    ],
  ),
];

// The planet: from the glow at the limb down into black.
const _planetX = <double>[
  0,
  200,
  300,
  400,
  480,
  560,
  650,
  760,
  880,
  992,
];

// The rows of the planet, top to bottom.
final _planet = [
  _Row.along(
    _limbUnder,
    [
      0xff161c5e,
      0xff5078e0,
      0xff80c8fc,
      0xffc5d3f2,
      0xff5f8bf7,
      0xff77b4fd,
      0xff90b6fc,
      0xff72a8fe,
      0xff4c7dfe,
      0xff314ee9,
    ],
  ),
  _Row(
    _planetX,
    [
      (630, 0xff0f1440),
      (641, 0xff2c3492),
      (664, 0xff4058bc),
      (708, 0xff4560d7),
      (767, 0xff3f63ee),
      (839, 0xff5692fc),
      (906, 0xff6ea8fe),
      (962, 0xff679cfd),
      (1024, 0xff3f6afb),
      (1074, 0xff2d48dd),
    ],
  ),
  _Row(
    _planetX,
    [
      (660, 0xff0c0d23),
      (672, 0xff181643),
      (692, 0xff202462),
      (732, 0xff2b3193),
      (790, 0xff2f44d9),
      (864, 0xff3f6cf9),
      (938, 0xff4071f4),
      (1000, 0xff3a68ef),
      (1056, 0xff2e51e2),
      (1104, 0xff263ac8),
    ],
  ),
  _Row(
    _planetX,
    [
      (715, 0xff050811),
      (720, 0xff090d1c),
      (740, 0xff0f1132),
      (780, 0xff181b59),
      (842, 0xff2326a4),
      (922, 0xff242aa5),
      (1000, 0xff2427a8),
      (1060, 0xff2328ae),
      (1106, 0xff232db0),
      (1140, 0xff212ba6),
    ],
  ),
  _Row(
    _planetX,
    [
      (850, 0xff020202),
      (830, 0xff04080b),
      (850, 0xff060814),
      (890, 0xff0d0d24),
      (950, 0xff100f37),
      (1030, 0xff11123f),
      (1100, 0xff121249),
      (1140, 0xff141759),
      (1160, 0xff171b72),
      (1180, 0xff171e71),
    ],
  ),
  _Row(
    _planetX,
    [
      (1340, 0xff000000),
      (1340, 0xff000000),
      (1340, 0xff000000),
      (1340, 0xff000000),
      (1340, 0xff000000),
      (1340, 0xff000000),
      (1340, 0xff000000),
      (1340, 0xff000000),
      (1340, 0xff000000),
      (1340, 0xff000000),
    ],
  ),
];

/// A mesh with columns at [xs] and one row for each of [rows].
///
/// [x] moves a column of a row along the row, [y] places a row in place of
/// its own line, and [bend] arches the whole mesh.
OMeshRect _mesh(
  List<double> xs,
  List<_Row> rows, {
  required double bend,
  double Function(int row, double x)? x,
  double Function(int row, double x)? y,
  bool smoothColors = true,
  Color? bg,
  OMeshColorSpace? space,
}) =>
    surface(
      cols: xs.length,
      rows: rows.length,
      us: [for (final x in xs) x / _width],
      bg: bg,
      space: space,
      smoothColors: smoothColors,
      at: (row, u) {
        final at = x?.call(row, u * _width) ?? u * _width;
        final own = y?.call(row, at) ?? rows[row].line.at(at);
        return Offset(at / _width, (own + _sag(bend, at)) / _height);
      },
      color: (row, col, _) => C(rows[row].color[col]),
    );

/// A thin line of light along [line]: [colors] has a row of colors for each
/// of [off], the distances from the line; [alpha] fades them across the line
/// and [strength] along it. [wide] scales the distances along the line.
OMeshRect _ray(
  _Line line, {
  required double bend,
  required List<double> off,
  required List<double> wide,
  required List<List<int>> colors,
  required List<double> alpha,
  required List<double> strength,
}) {
  final width = _Line(line.xs, wide);
  return surface(
    cols: line.xs.length,
    rows: off.length,
    space: OMeshColorSpace.linear,
    us: [for (final x in line.xs) x / _width],
    at: (row, u) {
      final x = u * _width;
      return Offset(
        u,
        (line.at(x) + off[row] * width.at(x) + _sag(bend, x)) / _height,
      );
    },
    color: (row, col, _) => fade(
      C(colors[row][col]),
      strength[col] * alpha[row],
    ),
  );
}

/// The lower edge of the flare: white, gold, then a red point that runs down
/// along the dark wedge.
OMeshRect _spike(double bend) {
  const heat = [
    0xfffffff0,
    0xfffff4b4,
    0xffff9c70,
    0xffff7468,
    0xfff86c80,
    0xffc468a8,
    0xff5a6ae0,
  ];
  return _ray(
    const _Line(
      [435, 458, 478, 500, 520, 538, 558],
      [651, 663, 674, 687, 701, 714, 727],
    ),
    bend: bend,
    off: const [-9, -1, 1.5, 9],
    wide: const [1.0, 1.0, 1.0, 0.9, 0.7, 0.5, 0.3],
    colors: const [heat, heat, heat, heat],
    alpha: const [0, 1, 1, 0],
    strength: const [0, 0.65, 0.75, 0.85, 0.9, 0.8, 0],
  );
}

const _glintX = <double>[
  100,
  215,
  340,
  385,
  415,
  450,
  500,
  560,
  640,
  740,
  860,
];

/// The line of light along the limb: a red upper side that starts green and
/// a white lower side. It widens and fades to the right.
OMeshRect _glint(double bend) {
  const upper = [
    0xff4a68d8,
    0xff6a9cf4,
    0xff94dcf8,
    0xffb8dcc8,
    0xffe4bcb4,
    0xfff69098,
    0xfff090aa,
    0xffe498c8,
    0xffbaaaf4,
    0xff98b0fc,
    0xff50a0fc,
  ];
  const lower = [
    0xff5a80e8,
    0xff90c0fc,
    0xffc0f0ff,
    0xffe8f2f6,
    0xfffaf0ea,
    0xfffcf0ee,
    0xffecdcf4,
    0xffd2c0f4,
    0xffb4b8fa,
    0xff90b8fc,
    0xff50a0fc,
  ];
  const under = [
    0xff3448b0,
    0xff5a86ec,
    0xff80b8fc,
    0xff90bcfc,
    0xff98c0fc,
    0xff90b8fc,
    0xff80b4fc,
    0xff7cb2fc,
    0xff78acfc,
    0xff70a8fc,
    0xff50a0fc,
  ];
  return _ray(
    _Line(_glintX, [for (final x in _glintX) _limb.at(x)]),
    bend: bend,
    off: const [-16, -6, -0.5, 4, 12],
    wide: const [0.4, 0.45, 0.7, 0.8, 0.9, 1.0, 1.05, 1.3, 1.9, 2.6, 3.4],
    colors: const [upper, upper, lower, under, under],
    alpha: const [0, 0.95, 1, 0.65, 0],
    strength: const [0, 0.6, 0.85, 1, 1, 1, 1, 1, 0.72, 0.38, 0],
  );
}
