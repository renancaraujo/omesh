import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const mirrorLakeGrain = OMeshGrain(
  amount: 0.155,
  scatter: 1,
  shadows: 0.5,
  midtones: 0.36,
  highlights: 0.1,
);

final GalleryEntry mirrorLakeEntry = stillLayers(
  'Mirror Lake',
  'A sky with a leaning cone of light, a thin ray, a stack of level rows for '
      'the horizon, a loop of light, and water with fans of ripples.',
  (k) {
    final view = _View(loop: k[0], cone: k[1], ripples: k[2]);
    return [
      _sky(view),
      _ray(),
      _horizon(),
      _water(view),
      _loop(view),
      _blueRipples(view),
      _redRipples(view),
    ];
  },
  knobs: const [
    Knob('Loop', _loopOpen),
    Knob('Cone', 0.5),
    Knob('Ripples', 0.5),
  ],
  aspect: _w / _h,
);

/// The opening of the loop that the tables below are drawn for.
const _loopOpen = 0.35;

// Everything below is measured on a sheet of this size.
const _w = 1232.0;
const _h = 928.0;

/// The smooth curve through the points ([xs], [ys]) that never swings past
/// them.
double Function(double) _curve(List<double> xs, List<double> ys) {
  final n = xs.length;
  final d = [
    for (var i = 0; i < n - 1; i++) (ys[i + 1] - ys[i]) / (xs[i + 1] - xs[i]),
  ];
  final m = [
    d.first,
    for (var i = 1; i < n - 1; i++)
      if (d[i - 1] * d[i] <= 0)
        0.0
      else
        2 * d[i - 1] * d[i] / (d[i - 1] + d[i]),
    d.last,
  ];
  return (x) {
    if (x <= xs.first) return ys.first + m.first * (x - xs.first);
    if (x >= xs.last) return ys.last + m.last * (x - xs.last);
    var i = 0;
    while (x > xs[i + 1]) {
      i++;
    }
    final h = xs[i + 1] - xs[i];
    final t = (x - xs[i]) / h;
    final a = d[i] * h;
    final p = m[i] * h;
    final q = m[i + 1] * h;
    return ys[i] + t * (p + t * (3 * a - 2 * p - q + t * (p + q - 2 * a)));
  };
}

/// Numbers written side by side.
List<double> _numbers(String s) =>
    [for (final n in s.split(' ')) double.parse(n)];

/// Hex colors written side by side.
List<Color> _hues(String s) => [
      for (final c in s.split(' ')) Color(0xff000000 | int.parse(c, radix: 16)),
    ];

/// A see-through color that looks like [color] over black: as clear as it can
/// be with [share] at 1, solid at 0. The clearer it is, the less grain it gets.
Color _clean(Color color, [double share = 1]) {
  final most = math.max(color.r, math.max(color.g, color.b));
  final alpha = lerpD(1, most, share);
  return Color.from(
    alpha: alpha,
    red: color.r / alpha,
    green: color.g / alpha,
    blue: color.b / alpha,
  );
}

List<(List<double>, List<Color>)> _parse(List<(String, String)> rows) =>
    [for (final (at, hues) in rows) (_numbers(at), _hues(hues))];

/// What the knobs do to the layout.
class _View {
  const _View({required this.loop, required this.cone, required this.ripples});

  final double loop;
  final double cone;
  final double ripples;

  /// How far the crests and the troughs of the ripples stand apart; 1 is the
  /// distance the tables give.
  double get contrast => lerpD(0.45, 1.55, ripples);

  /// The height of the tip of the loop, where the lower arm stays put.
  static const _tip = 528.0;

  /// How much of its own distance from the tip the arm travels over the
  /// whole knob.
  static const _travel = 2.2;

  /// The depth under the arm at which the water no longer moves.
  static const _still = 250.0;

  /// Moves [y] at [x] with the lower arm of the loop. Nothing moves above
  /// the opening; below the arm the shift dies away with depth.
  double open(double x, double y) {
    final arm = _armY(x);
    final top = _openingY(x);
    final shift = math.max(0, arm - _tip) * (loop - _loopOpen) * _travel;
    final w = y < arm
        ? ((y - top) / (arm - top)).clamp(0.0, 1.0)
        : 1 - smooth((y - arm) / _still);
    return y + shift * w;
  }
}

/// A mesh of [lines] that run across the sheet through the stops [xs]. Each
/// line has a height and a color at every stop. With [down] on, the lines run
/// down the sheet instead, the stops are heights and each line gives an x.
OMeshRect _sheet(
  List<double> xs,
  List<(List<double>, List<Color>)> lines, {
  double Function(double x, double y)? move,
  bool down = false,
  OMeshColorSpace? space,
  Color? bg,
}) {
  final curves = [
    for (final (ys, _) in lines)
      _curve(xs, [
        for (final (i, y) in ys.indexed) move?.call(xs[i], y) ?? y,
      ]),
  ];
  final from = xs.first;
  final to = xs.last;
  return surface(
    cols: xs.length,
    rows: lines.length,
    us: [for (final x in xs) (x - from) / (to - from)],
    space: space,
    bg: bg,
    at: (row, u) {
      final x = lerpD(from, to, u);
      final y = curves[row](x);
      return down ? Offset(y / _w, x / _h) : Offset(x / _w, y / _h);
    },
    color: (row, col, _) => lines[row].$2[col],
  );
}

const List<double> _skyRows = [
  -8, 90, 180, 270, 340, 390, 420, 441, 464, //
];

/// The columns of the sky, left to right: where each crosses the rows and
/// its color there. From the fourth on they lean with the cone.
const List<(String, String)> _skyColumns = [
  (
    '-8 -8 -8 -8 -8 -8 -8 -8 -8',
    '0b0c3e 0c1650 173094 2654cc 3c75e3 a8c9f4 '
        'e9dde3 f0a0a0 d25370',
  ),
  (
    '300 300 300 300 300 300 300 300 300',
    '0b0a34 10134f 17268a 2b59d6 3672e4 6091ea '
        'c6abda f293a4 86264d',
  ),
  (
    '430 430 450 490 530 560 590 610 620',
    '0b0a31 131450 1e30ac 3870ec 5a9ff1 63a0f0 '
        '8aa0ee c684cc 60286e',
  ),
  (
    '520 530 570 640 700 750 790 810 835',
    '140b2d 261960 3733b6 4060ee 4d84f0 6ca4f2 '
        '9aa8ee aca2f2 8c4f95',
  ),
  (
    '560 585 625 690 750 800 835 850 870',
    '180a26 3a1953 6e32ac 774ce9 8264f4 9a86f4 '
        'b49af4 bcb4f8 9058b8',
  ),
  (
    '610 650 700 760 810 850 880 892 908',
    '160921 4b143c af2a7c ee47b7 ec6ae4 ea85f5 '
        'ec98f4 dcbcf8 9c78ec',
  ),
  (
    '660 730 790 850 890 915 935 945 955',
    '140719 3b102b a5254e f9526a f97290 f89ee7 '
        'f7b0ee f6b8f0 c8b4f8',
  ),
  (
    '720 805 871 941 976 1000 1012 1017 1020',
    '0a0415 280a22 6c213b d2444b f3736e ec9cb8 '
        'efb3e1 f5bdee f8e0f8',
  ),
  (
    '790 888 961 1018 1043 1059 1069 1075 1079',
    '050215 0f031b 2a1130 642440 a43a5e b45c90 '
        'b276c2 bf8ae6 d8b0f4',
  ),
  (
    '900 1000 1064 1096 1107 1115 1123 1130 1136',
    '000008 000018 090623 140f38 2b1a4a 3a2968 '
        '46409c 5558bc 7878da',
  ),
  (
    '1242 1242 1242 1242 1242 1242 1242 1242 1242',
    '010208 000116 08041d 0a0930 111047 171552 '
        '221d66 2e3291 4048c0',
  ),
];

final List<(List<double>, List<Color>)> _skyParts = _parse(_skyColumns);

OMeshRect _sky(_View view) {
  // The columns of the cone spread out from its bright middle.
  final spread = lerpD(0.6, 1.4, view.cone);
  // The two on its dark side move less, so that side stays soft.
  final shade = 1 + (spread - 1) * (spread < 1 ? 0.5 : 0.75);
  double place(int col, int row) {
    final (xs, _) = _skyParts[col];
    // The azure one makes room for a wide cone.
    if (col == 2) return xs[row] - 120 * math.max(0, spread - 1);
    if (col < 3 || col == _skyParts.length - 1) return xs[row];
    final (middle, _) = _skyParts[6];
    return middle[row] + (xs[row] - middle[row]) * (col > 7 ? shade : spread);
  }

  return _sheet(
    _skyRows,
    [
      for (final (c, (_, colors)) in _skyParts.indexed)
        ([for (var r = 0; r < _skyRows.length; r++) place(c, r)], colors),
    ],
    down: true,
    bg: black,
  );
}

/// One stop of the ray.
///
/// The core stands at `y`. The glow ends `up` above it and `down` below it.
/// `body` is how full the light still is on the way down, between the core
/// and the end of the glow.
typedef _RayStop = ({
  double x,
  double y,
  double up,
  double down,
  double strength,
  double body,
  Color color,
});

/// How full the light of the ray is at its shoulders where it fades evenly.
const _dim = 0.38;

const _rayStops = <_RayStop>[
  (
    x: -10,
    y: 239,
    up: 60,
    down: 64,
    strength: .12,
    body: _dim,
    color: C(0xff4a80e4)
  ),
  (
    x: 130,
    y: 281,
    up: 82,
    down: 80,
    strength: .45,
    body: _dim,
    color: C(0xff5094ea)
  ),
  (
    x: 290,
    y: 323,
    up: 74,
    down: 70,
    strength: .8,
    body: _dim,
    color: C(0xff72c0f4)
  ),
  (
    x: 450,
    y: 359.5,
    up: 48,
    down: 46,
    strength: 1,
    body: _dim,
    color: C(0xffa8e6fc)
  ),
  (
    x: 620,
    y: 394,
    up: 30,
    down: 27,
    strength: 1,
    body: _dim,
    color: C(0xffcef5fb)
  ),
  (
    x: 800,
    y: 423,
    up: 19,
    down: 20,
    strength: 1,
    body: _dim,
    color: C(0xffe2f8fd)
  ),
  (
    x: 940,
    y: 442,
    up: 12,
    down: 22,
    strength: 1,
    body: .55,
    color: C(0xfffcfeff)
  ),
  (
    x: 1060,
    y: 455,
    up: 10,
    down: 16,
    strength: 1,
    body: 1,
    color: C(0xfffdfeff)
  ),
  (
    x: 1242,
    y: 462.6,
    up: 5,
    down: 6,
    strength: 1,
    body: 1,
    color: C(0xfffaf0fd)
  ),
];

/// How much of the glow the shoulders of the ray reach.
const _shoulder = 0.36;

OMeshRect _ray() => _sheet(
      [for (final s in _rayStops) s.x],
      [
        // The end of the glow, the shoulder and the core of the ray, then
        // the shoulder and the end on the way down.
        (
          [for (final s in _rayStops) s.y - s.up],
          [for (final s in _rayStops) fade(s.color, 0)],
        ),
        (
          [for (final s in _rayStops) s.y - s.up * _shoulder],
          [for (final s in _rayStops) fade(s.color, s.strength * _dim)],
        ),
        (
          [for (final s in _rayStops) s.y],
          [for (final s in _rayStops) fade(s.color, s.strength)],
        ),
        (
          [for (final s in _rayStops) s.y + s.down * _shoulder],
          [for (final s in _rayStops) fade(s.color, s.strength * s.body)],
        ),
        (
          [for (final s in _rayStops) s.y + s.down],
          [for (final s in _rayStops) fade(s.color, 0)],
        ),
      ],
      space: OMeshColorSpace.linear,
    );

/// The columns of the horizon. Two of them stand close together where the
/// light changes from red to blue.
const List<double> _horizonColumns = [
  -8, 220, 560, 780, 885, 930, 1060, 1240, //
];

/// The rows of the horizon, top to bottom: the thin lines under the sky, the
/// dark bar and the line that ends it.
const List<(String, String)> _horizonRows = [
  (
    '453.8 453.8 453.8 453.8 453.8 453.8 453.8 453.8',
    'd45f76 ba4664 7e316e 9358bc 9f80f2 '
        'b4abf4 fefdfe 414dc3',
  ),
  (
    '458.3 458.3 458.3 458.3 458.3 458.3 458.3 458.3',
    'c04c6a 8c2c56 4a1c5e 74388c 8c66e6 '
        '9189f7 fbfeff 8183da',
  ),
  (
    '462.6 462.6 462.6 462.6 462.6 462.6 462.6 462.6',
    'e2758d e05d7e 853368 e27992 de88d3 '
        'e3abfb fcfffe fdebfd',
  ),
  (
    '464.6 464.6 464.6 464.6 464.6 464.6 464.6 464.6',
    'c8708b b8547f d677a0 fa95a2 faa2e6 '
        'f7b9fd e7f3fa fbd9fa',
  ),
  (
    '466.8 466.8 466.8 466.8 466.8 467 467.5 467.5',
    'a66088 683269 723062 aa5070 a85dac '
        'a17ae8 c4eafe deb9f4',
  ),
  (
    '475 475 475 475 475 475 476 476',
    '392353 28173c 231e5d 371c4f 312269 '
        '384fc6 6bbcf3 829efd',
  ),
  (
    '488.5 488.5 486.5 485.5 485.5 485.5 485.5 485.5',
    '5e2b62 3f1c4f 2e3ea4 3d2972 34236d '
        '3248cb 58a8ec 6289f3',
  ),
  (
    '495 495 493 490 490 490 491 491',
    'df7f95 d8789b a07dee e87fc3 ea89d1 '
        'ee9ffc f7d8fd f8c6f9',
  ),
];

/// The first rows lie over the sky at the left and are clear where the ray
/// comes down.
OMeshRect _horizon() {
  final rows = _parse(_horizonRows);
  const cover = [1.0, 1.0, 1.0, 0.9, 0.0, 0.0, 0.0, 0.0];
  return _sheet(
    _horizonColumns,
    [
      (
        [for (final _ in _horizonColumns) 448],
        [for (final c in rows.first.$2) fade(c, 0)],
      ),
      for (final (ys, colors) in rows.take(2))
        (ys, [for (final (i, c) in colors.indexed) fade(c, cover[i])]),
      rows[2],
      for (final (ys, colors) in rows.skip(3))
        (
          ys,
          [
            for (final (i, c) in colors.indexed)
              if (i < 5) _clean(c) else c,
          ],
        ),
    ],
    space: OMeshColorSpace.linear,
  );
}

/// The columns of the loop.
const List<double> _loopColumns = [
  -8, 250, 380, 450, 530, 680, 780, 885, 930, 1060, 1240, //
];

/// The rows of the loop, from the line that ends the dark bar down to the
/// lower arm.
const List<(String, String)> _loopRows = [
  (
    '494 494 494 493.5 492.5 490 489 489 489 490 490',
    'df7f95 d875a0 c668bb bb84f7 a585f8 ef89db '
        'e87fc3 ea89d1 ee9ffc f7d8fd f8c6f9',
  ),
  (
    '498 498 497.7 497.5 497 496 495.3 495 495 494 493.8',
    'e56a7b d2628a c465b4 b878f2 a886fa d898f8 '
        'e697eb db97ea a4a2f6 b4a0f4 f8c8fb',
  ),
  (
    '502 501.8 501 500.5 500 499 498 498 497.5 497 496',
    'e04a5d 7a2c5c 703788 7b65df 7a76f2 7f74eb '
        '8a61d3 674ec0 7284e4 7874d4 bf88e4',
  ),
  (
    '505 504.8 504.3 504 504 503.5 502.3 501.5 500.7 499.7 498.5',
    'e84f61 8f3a74 bc64c0 dca0f4 e8caf2 f7f2fe '
        'f2dbfd febff9 f2cbfd f6aefd ee9dfb',
  ),
  (
    '509 508.7 508 508 508 508 507.3 506.5 505.5 503.5 503',
    'ed5e6c d36289 c875d0 e8b3fc fcf4fb d9d7f9 '
        'd86cac d93d6c d660d0 ee6cd8 f175db',
  ),
  (
    '512.5 512.2 512 511 512.5 513 512.5 511 510.3 508.5 506.5',
    'ec7279 f67d9e e897e4 ecd6fd f3fafd a8a9fa '
        'c7629f ec6d89 faaef9 f076e8 f48ff4',
  ),
  (
    '516 515.7 515 514 517 518 517 515.5 514.5 513 511',
    'e88080 f986a6 efbaf3 fbf8fe d2e6fa a7b3f9 '
        'b785d9 6d203b 4234a5 5b64dc 5666df',
  ),
  (
    '520 519.5 519 518.5 521 522.5 523 523 523 522 522',
    'f19b9b f58cae f0caf9 fefffd cfe0f9 afeafd '
        '543b74 2c1638 263598 1d44b5 4265d7',
  ),
  (
    '524 523.3 522 522 524.5 527.5 529 532 536 540 543.5',
    'ee9fa5 f194b5 ecccfb fdfefe e6effb 85d9f9 '
        '3e60be 271435 1e247d 2a3c9c 2c3a9c',
  ),
  (
    '528 527 525 525 527.5 531.5 534.5 538 539 542 545.5',
    'ecabb2 e897b6 e2cffa f2f5fe fafcfe 93d5f9 '
        '70b6fc 6252a5 84409a b04c9c 8a3888',
  ),
  (
    '531 529.8 528 527.5 529 534 539 542.5 543.5 545.5 549',
    'ecb4bd e698b9 d9cbf8 e0e7fe fafdfe c4e4f9 '
        'a4bdf0 878ce1 857ee7 7871dd 926dd4',
  ),
  (
    '534 532.3 531 530.4 531 537.5 542.5 546.5 547.5 551 555.5',
    'f0c5cf e4a1c6 d5c8f0 d5dffd ebf6fd fcfefe '
        'fbfdfd fdfafc f8fafc f0e4fc fcd5fc',
  ),
];

final List<(List<double>, List<Color>)> _loopParts = _parse(_loopRows);

/// The row of the loop where its opening starts.
const _openingRow = 5;

final double Function(double) _openingY =
    _curve(_loopColumns, _loopParts[_openingRow].$1);
final double Function(double) _armY = _curve(_loopColumns, _loopParts.last.$1);

/// The color of the lower arm at [x].
Color _armColor(double x) {
  final hues = _loopParts.last.$2;
  var i = 0;
  while (x > _loopColumns[i + 1]) {
    i++;
  }
  final from = _loopColumns[i];
  return mix(hues[i], hues[i + 1], (x - from) / (_loopColumns[i + 1] - from));
}

OMeshRect _loop(_View view) => _sheet(
      _loopColumns,
      [
        for (final (row, (ys, colors)) in _loopParts.indexed)
          (
            ys,
            [
              for (final (i, c) in colors.indexed)
                if (i < 3 && row > 0 && row < 8) _clean(c) else c,
            ],
          ),
      ],
      move: view.open,
      space: OMeshColorSpace.linear,
    );

/// The columns of the water.
const List<double> _waterColumns = [
  -8, 250, 450, 530, 680, 820, 888, 932, 1030, 1240, //
];

/// The rows of the water under the lower arm: how far below it they are at
/// each column, and their colors.
const List<(String, String)> _waterRows = [
  (
    '7 7 7 7 7 7 7 7 7 7',
    'edccdb dc9fca bcd0fa c4e3fd e6daf9 faa8f2 '
        'f9a1ea f9aff4 fba2ec fb8deb',
  ),
  (
    '16 16 16 16 16 16 16 16 16 16',
    'e2d0de c79ac9 9ab8f8 98c5fb 9e94f4 f968d8 '
        'fb66b8 fb70ca fd7ed0 f967bf',
  ),
  (
    '30 30 30 30 30 30 30 30 30 30',
    'c9c0dc 9a89c4 668ff0 5999f6 6167eb c83caa '
        'f6356a fe4494 fd4490 e13c88',
  ),
  (
    '50 50 50 50 50 50 50 50 54 50',
    '88a0ce 5b68b0 3b5cc0 3361d3 3838a8 742264 '
        '9a1c3e c82a62 f42e62 8a2454',
  ),
  (
    '90 80 80 80 85 85 85 85 80 95',
    '314d95 243a7c 182c70 1b2e81 1f164d 3d1136 '
        '3c0c1e 541332 7e1838 340f24',
  ),
  (
    '150 130 130 130 125 144 150 150 135 150',
    '07154c 0a1641 080c2e 090c2c 140822 250411 '
        '2a030b 300310 32070f 1a0207',
  ),
];

/// How far the water reaches up under the loop at each column.
const List<double> _waterTuck = [3, 5, 5, 5, 3, 3, 3, 3, 3, 3];

/// The depths at which the water is black.
const _waterEnds = '285 235 218 215 220 248 265 272 280 290';

OMeshRect _water(_View view) {
  final arm = [for (final x in _waterColumns) _armY(x)];
  List<double> under(List<double> depths) =>
      [for (final (i, d) in depths.indexed) arm[i] + d];
  return _sheet(
    _waterColumns,
    [
      // Tucked under the loop.
      (
        [for (final (i, y) in arm.indexed) y - _waterTuck[i]],
        [for (final x in _waterColumns) _armColor(x)],
      ),
      for (final (depths, colors) in _parse(_waterRows))
        (
          under(depths),
          [
            for (final (i, c) in colors.indexed) _clean(c, i < 4 ? 1 : 0.5),
          ],
        ),
      (under(_numbers(_waterEnds)), [for (final _ in arm) fade(black, 0)]),
    ],
    move: view.open,
    space: OMeshColorSpace.linear,
  );
}

/// Bright threads side by side over dark troughs, clear at the left end.
///
/// Thread `n` starts at `starts[n]` and passes the stops [xs] at the heights
/// `threads[n]`. The colors of the threads and of the troughs under them are
/// given at [halfway] and at the right edge, and so is how full each thread
/// is there, [near] and [far]; a trough is as full as the threads beside it.
/// The troughs from thread `flat.$1` to thread `flat.$2` have a flat floor,
/// which keeps those threads thin.
OMeshRect _ripples(
  _View view, {
  required List<double> xs,
  required List<List<double>> threads,
  required List<double> starts,
  required List<Color> crestsHalfway,
  required List<Color> troughsHalfway,
  required List<Color> crests,
  required List<Color> troughs,
  required double halfway,
  required List<double> near,
  required List<double> far,
  required (int, int) flat,
}) {
  final last = crests.length - 1;

  /// The value [t] of the way from one item of [list] to the next.
  double between(List<double> list, double t) {
    final i = t.floor().clamp(0, last - 1);
    return lerpD(list[i], list[i + 1], t - i);
  }

  // Each row: where it stands among the threads, its color halfway and its
  // color at the right edge.
  final rows = <(double, Color, Color)>[(-0.5, crestsHalfway[0], crests[0])];
  for (var n = 0; n <= last; n++) {
    final (nearHue, nearDark) =
        _apart(crestsHalfway[n], troughsHalfway[n], view.contrast);
    final (farHue, farDark) = _apart(crests[n], troughs[n], view.contrast);
    rows.add((n.toDouble(), nearHue, farHue));
    if (n >= flat.$1 && n <= flat.$2) {
      rows
        ..add((n + 0.24, nearDark, farDark))
        ..add((n + 0.76, nearDark, farDark));
    } else {
      rows.add((n + 0.5, nearDark, farDark));
    }
  }
  final curves = [
    for (final (n, _, _) in rows)
      _curve(xs, [
        for (var i = 0; i < xs.length; i++)
          between([for (final ys in threads) ys[i]], n),
      ]),
  ];
  return surface(
    cols: 3,
    rows: rows.length,
    us: [0, halfway, 1],
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (row, u) {
      final n = rows[row].$1.clamp(0.0, last.toDouble());
      final x = lerpD(between(starts, n), 1244, u);
      return Offset(x / _w, view.open(x, curves[row](x)) / _h);
    },
    color: (row, col, _) {
      final (n, nearHue, farHue) = rows[row];
      // The outermost rows are clear, so the fan has no edge.
      if (col == 0 || row == 0 || row == rows.length - 1) {
        return fade(col == 2 ? farHue : nearHue, 0);
      }
      final at = n.clamp(0.0, last.toDouble());
      return col == 1
          ? fade(nearHue, between(near, at))
          : fade(farHue, between(far, at));
    },
  );
}

/// Moves two colors away from their middle, or towards it, by [amount]. Past
/// 1 the second one moves half as far, so it keeps some of its hue.
(Color, Color) _apart(Color a, Color b, double amount) {
  final middle = mix(a, b, 0.5);
  Color move(Color c, double amount) {
    double channel(double from, double to) =>
        (from + (to - from) * amount).clamp(0.0, 1.0);
    return Color.from(
      alpha: 1,
      red: channel(middle.r, c.r),
      green: channel(middle.g, c.g),
      blue: channel(middle.b, c.b),
    );
  }

  return (move(a, amount), move(b, amount < 1 ? amount : (1 + amount) / 2));
}

/// The number of red threads.
const _redThreads = 13;

/// How full the red threads are halfway, uneven and fading downwards.
const List<double> _redNear = [
  1, 1, 1, 0.95, 1, 0.85, 0.95, 0.7, 0.85, 0.55, 0.7, 0.45, 0.35, //
];

/// How full the red threads are at the right edge.
const List<double> _redFar = [
  1, 1, 1, 1, 1, 1, 0.95, 1, 0.9, 1, 0.85, 0.75, 0.45, //
];

/// How much red thread [n] bends down to stay clear of the arm above it.
double _nearArm(int n) => math.max(0, 1 - n / 4);

OMeshRect _redRipples(_View view) => _ripples(
      view,
      xs: const [950, 1040, 1120, 1244],
      threads: [
        for (var n = 0; n < _redThreads; n++)
          [
            527 + 9.1 * n + 14 * _nearArm(n),
            544 + 10.8 * n + 11 * _nearArm(n),
            556.5 + 13 * n + 3.5 * _nearArm(n),
            572.5 + 15.7 * n,
          ],
      ],
      starts: const [
        1030, 1000, 1012, 978, 996, 954, 974, 926, 960, 938, 984, 956, //
        1010,
      ],
      crestsHalfway: _hues(
        'fd9ce2 fd6cc4 ff50ac ff4690 f23e7c da3468 b42c56 962a4c 802640 '
        '6a2034 58192a 4a141f 401220',
      ),
      troughsHalfway: _hues(
        'fb5cb0 f43c80 ea2e60 cc2652 9a1e40 6e1230 5a1126 480c1f 380b1b 2c0914 '
        '2a0710 24050c 1f040a',
      ),
      crests: _hues(
        'fc70d0 f2489e d4327a 8a2650 5e2040 461830 401525 340f1b 32111b 1f080e '
        '20080e 1c070d 1c070c',
      ),
      troughs: _hues(
        'cc2e76 8c1a4e 4a1432 2e0b1c 200715 1b0612 18060e 150409 130207 110104 '
        '0f0102 0e0001 0c0001',
      ),
      halfway: 0.4,
      near: _redNear,
      far: _redFar,
      flat: (0, 9),
    );

OMeshRect _blueRipples(_View view) {
  // They grow fainter as the loop opens wider.
  final dim = 1 - 0.5 * math.max(0, view.loop - _loopOpen);
  return _ripples(
    view,
    xs: const [905, 990, 1244],
    threads: const [
      [509, 510.5, 512.5],
      [510, 512.2, 518],
      [511, 515.5, 523.2],
      [512, 518.8, 528.6],
      [514.5, 526.5, 535.4],
      [518, 533, 540],
    ],
    starts: const [915, 905, 945, 918, 960, 908],
    crestsHalfway: _hues('6c80f0 86a6ff 3854cc 7a9aff 6888f4 5470dc'),
    troughsHalfway: _hues('1a2ea0 162a9a 162a9a 12268e 122488 162480'),
    crests: _hues('5a80ee 527cea 6696fc 5688f0 6a9cf8 4460c8'),
    troughs: _hues('2a50c0 2a50c0 2046b4 2248b8 2442b0 2a3a9c'),
    halfway: 0.27,
    near: [
      for (final s in const [0, 0.5, 0.8, 0.45, 0.7, 0.5]) s * dim,
    ],
    far: [
      for (final s in const [1, 0.65, 1, 0.75, 0.95, 0]) s * dim,
    ],
    flat: (3, 4),
  );
}
