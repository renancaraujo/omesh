import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// The grain every mesh of the example is drawn with.
const bankedTurnGrain = OMeshGrain(
  amount: 0.018,
  scatter: 1,
  shadows: 0.5,
  midtones: 1,
  highlights: 0.6,
);

final GalleryEntry bankedTurnEntry = stillLayers(
  'Banked Turn',
  'Rows of color pinch together at one point and fan out into a sky and a '
      'ribbon of strands that turns back on itself, with two thin meshes for '
      'the lines of light.',
  (k) {
    final [bend, spill, trails] = k;
    return [
      _throat(),
      _ground(spill, bend),
      _far(),
      _ribbon(trails, bend),
      _gleam(trails, bend),
      _sparks(trails),
    ];
  },
  knobs: const [
    Knob('Bend', 0, min: -0.05, max: 0.06),
    Knob('Spill', 1, min: 0.65, max: 1.45),
    Knob('Trails', 1, min: 0.35, max: 1.7),
  ],
  aspect: 1232 / 928,
);

/// One curve, as the points it goes through.
typedef _Path = List<(double, double)>;

/// The point [u] of the way along [path], on a smooth curve through all of
/// its points.
Offset _along(_Path path, double u) {
  final last = path.length - 1;
  Offset p(int i) {
    if (i < 0) return p(0) * 2 - p(1);
    if (i > last) return p(last) * 2 - p(last - 1);
    return Offset(path[i].$1, path[i].$2);
  }

  final s = u * last;
  final i = s.floor().clamp(0, last - 1);
  final t = s - i;
  final a = p(i - 1);
  final b = p(i);
  final c = p(i + 1);
  final d = p(i + 2);
  return (b * 2 +
          (c - a) * t +
          (a * 2 - b * 5 + c * 4 - d) * (t * t) +
          (b * 3 - a - c * 3 + d) * (t * t * t)) *
      0.5;
}

/// The path [t] of the way from [a] to [b].
_Path _between(_Path a, _Path b, double t) => [
      for (var i = 0; i < a.length; i++)
        (lerpD(a[i].$1, b[i].$1, t), lerpD(a[i].$2, b[i].$2, t)),
    ];

/// Slides [p] sideways by [bend], a fraction of the width. The slide grows
/// from nothing left of the bend to all of it at the bend, and dies out
/// again toward the right edge.
Offset _slid(Offset p, double bend) {
  final share = smooth((p.dx - 0.3) / 0.35) * (1 - smooth((p.dx - 0.75) / 0.3));
  return p.translate(bend * share, 0);
}

/// Reads a row of colors written as hex numbers, `rrggbb` or `aarrggbb`.
List<Color> _hues(String row) => [
      for (final hex in row.split(' '))
        C(int.parse(hex.padLeft(8, 'f'), radix: 16)),
    ];

/// A mesh whose rows run along [paths], with a color for every point.
OMeshRect _mesh(List<_Path> paths, List<List<Color>> hues, double bend) =>
    surface(
      cols: paths.first.length,
      rows: paths.length,
      space: OMeshColorSpace.linear,
      at: (row, u) => _slid(_along(paths[row], u), bend),
      color: (row, col, _) => hues[row][col],
    );

/// A [_mesh] from its rows: a path and its colors each.
OMeshRect _sheet(List<(_Path, String)> rows, {double bend = 0}) => _mesh(
      [for (final (path, _) in rows) path],
      [for (final (_, row) in rows) _hues(row)],
      bend,
    );

/// The four paths the ribbon is hung on. Each comes in from the left, turns
/// back at the bend and ends at the throat, where the whole road narrows.
/// This one is the middle of the orange band on the inside.
const _core = [
  (-0.02, 0.578),
  (0.152, 0.572),
  (0.3, 0.565),
  (0.4, 0.557),
  (0.462, 0.55),
  (0.499, 0.5445),
  (0.472, 0.5405),
  (0.4, 0.5395),
];

/// The crisp edge between the orange band and the ribbon.
const _curb = [
  (-0.02, 0.64),
  (0.152, 0.629),
  (0.303, 0.612),
  (0.417, 0.59),
  (0.5, 0.569),
  (0.541, 0.548),
  (0.508, 0.5355),
  (0.42, 0.5315),
];

/// The brightest line of the ribbon.
const _crest = [
  (-0.02, 0.819),
  (0.152, 0.7735),
  (0.303, 0.731),
  (0.44, 0.682),
  (0.566, 0.626),
  (0.629, 0.57),
  (0.587, 0.541),
  (0.485, 0.5275),
];

/// The outside of the ribbon, where the blue glow starts.
const _rim = [
  (-0.02, 0.94),
  (0.15, 0.876),
  (0.325, 0.802),
  (0.475, 0.7265),
  (0.595, 0.6455),
  (0.652, 0.571),
  (0.612, 0.5285),
  (0.5, 0.5225),
];

/// The point [t] of the way across the ribbon, at point [i] of its paths.
(double, double) _across(int i, double t) {
  final (a, b, u) =
      t < 1 ? (_curb[i], _crest[i], t) : (_crest[i], _rim[i], t - 1);
  return (lerpD(a.$1, b.$1, u), lerpD(a.$2, b.$2, u));
}

/// A path along the ribbon: 0 is the curb, 1 the crest and 2 the rim. It
/// drifts across the ribbon by [drift] from each point to the next.
_Path _lane(double t, [double drift = 0]) => [
      for (var i = 0; i < _crest.length; i++) _across(i, t + drift * i),
    ];

/// A path along the ribbon that stands at its own place across it at each
/// point. [ts] has a number for every point, as in [_lane].
_Path _strand(String ts) => [
      for (final (i, t) in ts.split(' ').indexed) _across(i, double.parse(t)),
    ];

/// [color] moved away from [base]: at a [light] of 0 it is [base], at 1 it
/// is [color].
Color _apart(Color color, Color base, double light) {
  double part(double a, double b) => (b + (a - b) * light).clamp(0, 1);
  return Color.from(
    alpha: color.a,
    red: part(color.r, base.r),
    green: part(color.g, base.g),
    blue: part(color.b, base.b),
  );
}

/// The ribbon, from the orange band out to the rim: a crisp curb, then a
/// bundle of strands with a row each, then a slow fall into the dark.
/// [light] scales how far each strand stands out from the two beside it.
OMeshRect _ribbon(double light, double bend) {
  final strands = [
    for (final (ts, hues) in const [
      (
        '0.05 0.05 0.05 0.05 0.05 0.05 0.05 0.05',
        '651f48 652762 803ca4 9c50cc c06ddc d66ad3 e0ee80aa 00ec7096',
      ),
      (
        '0.17 0.165 0.15 0.15 0.16 0.17 0.2 0.2',
        '531d50 5d2464 7243b4 9763e0 ad81f0 df7add e0f27abc 00ec7096',
      ),
      (
        '0.2 0.195 0.19 0.19 0.2 0.22 0.27 0.27',
        '8a3262 702f7d 6b45b8 8c69e5 b08af2 ee7ee2 e0f078c4 00ec7096',
      ),
      (
        '0.24 0.24 0.23 0.24 0.24 0.28 0.34 0.34',
        '4d1e54 4e2578 6042ba 7c67e8 ab8bf0 e286ea e0ee74c6 00ec7096',
      ),
      (
        '0.3 0.305 0.3 0.29 0.28 0.33 0.4 0.4',
        '522060 6c308f 7651d2 9b83f3 c29cf4 f093ea e0ed6fc9 00ec7096',
      ),
      (
        '0.33 0.345 0.33 0.335 0.33 0.38 0.45 0.45',
        '542159 562983 604acc 8874ee b698f6 e898f0 e0ea6bcd 00ed709e',
      ),
      (
        '0.37 0.375 0.38 0.38 0.38 0.42 0.49 0.49',
        '7c2a60 682f93 6c54d6 9180f4 bd9ff6 f0a1ea e0e66bd1 00ed709e',
      ),
      (
        '0.41 0.42 0.42 0.41 0.41 0.46 0.53 0.53',
        '592165 723caa 8867e8 9b8af7 cca8f6 f0a8ea e0e56ed5 00ed709e',
      ),
      (
        '0.44 0.45 0.445 0.44 0.435 0.5 0.57 0.57',
        '602973 6836a2 7e60e4 9c8af6 c9a8f8 efaaee e0e776d9 00ed709e',
      ),
      (
        '0.48 0.5 0.48 0.475 0.465 0.54 0.61 0.61',
        '752e78 8a49b4 ac7af0 c6a3fb dab6f6 f4b2ea e0ea7bdd 00ee74aa',
      ),
      (
        '0.52 0.55 0.54 0.55 0.51 0.58 0.66 0.66',
        '7a3080 803fae 8b66e8 a398fa d3b1f8 f2b4ec e0ec7ddf 00ee74aa',
      ),
      (
        '0.59 0.6 0.6 0.59 0.55 0.63 0.71 0.71',
        '983a88 9550be a680f1 bdb1fc dfbafc f4bcee e0ee80e1 00ee74aa',
      ),
      (
        '0.7 0.7 0.7 0.7 0.67 0.72 0.79 0.79',
        'cc4a8b c156b7 c07ced c3a2f4 e4bff9 f2c2f2 e0f088e0 00ee7ab6',
      ),
      (
        '0.75 0.76 0.77 0.77 0.73 0.77 0.83 0.83',
        'e65986 e96cb2 f098e8 efbdf8 eec8f7 f1c5f3 e0f08de0 00ee7ab6',
      ),
      (
        '0.845 0.84 0.835 0.83 0.8 0.82 0.87 0.87',
        'f0687a f076a6 f1a2e2 f2c8f5 f1caf7 f0c8f3 e0f196e4 00ee7ab6',
      ),
      (
        '0.87 0.872 0.87 0.87 0.87 0.88 0.91 0.91',
        'f08b9a f495b8 f7ace8 f6d4f6 f4cdf8 ebcdf3 e0ef9be3 00ee7ab6',
      ),
      (
        '0.905 0.905 0.91 0.92 0.93 0.93 0.95 0.95',
        'f2706d f17c90 f4a4d6 f2cdf2 f3d0f7 e5cef2 e0ee9fe2 00ee80c2',
      ),
      (
        '0.99 0.985 0.985 0.99 0.99 0.99 1 1',
        'f5937a f89c90 f8a6d0 fbcff6 f8e2f9 decbf0 e0eda5e3 00ee80c2',
      ),
      (
        '1.05 1.05 1.05 1.06 1.07 1.07 1.07 1.07',
        'ee5c55 ee6568 f279ba f8b9f1 f1cff5 dccaf2 e0eaa8e5 00ee80c2',
      ),
    ])
      (_strand(ts), _hues(hues)),
  ];
  final rows = [
    (
      _core,
      _hues(
        '00ee6f5d 00f06e5e 00f18065 00ef9a73 '
        '00f4a081 00f1958c 00ef82a0 00ec7096',
      ),
    ),
    (
      _between(_core, _curb, 0.55),
      _hues('e65a5e eb5c6b f1607e f26b8f f077a2 f17db5 e0ef82a0 00ec7096'),
    ),
    (
      _between(_core, _curb, 0.9),
      _hues('ba4057 be426a c84b96 e463b6 e46ecc ee78c4 e0f07ea8 00ec7096'),
    ),
    for (var r = 0; r < strands.length; r++)
      if (r == 0 || r == strands.length - 1)
        strands[r]
      else
        (
          strands[r].$1,
          [
            for (var c = 0; c < strands[r].$2.length; c++)
              _apart(
                strands[r].$2[c],
                mix(strands[r - 1].$2[c], strands[r + 1].$2[c], 0.5),
                light,
              ),
          ],
        ),
    for (final (t, hues) in const [
      (
        1.3,
        'b43137 b2344a be4497 c678ef cea6ee cfbfee e0d8a8e6 00d8a8e6',
      ),
      (
        1.65,
        '60222a 5b1c37 592875 7f5ce3 aea4f7 c9c5f3 f0cfd2fd 00cfd2fd',
      ),
      (2.0, '340d29 341331 321e72 525eea 9cccfd cedffd a0ccd8fc 00ccd0fc'),
    ])
      (_lane(t), _hues(hues)),
  ];
  return _mesh(
    [for (final (path, _) in rows) path],
    [for (final (_, hues) in rows) hues],
    bend,
  );
}

/// A single patch of pink behind the throat, where the other meshes meet.
OMeshRect _throat() => _sheet(const [
      ([(0.38, 0.50), (0.74, 0.50)], 'ec7090 f0a0c8'),
      ([(0.38, 0.585), (0.74, 0.57)], 'ee78a8 ee90d4'),
    ]);

/// The road outside the ribbon: a blue glow that falls off to black. The glow
/// reaches [spill] times as far out, and its last faint part moves less.
OMeshRect _ground(double spill, double bend) {
  _Path out(_Path path, [double share = 1]) =>
      _between(_lane(2), path, 1 + (spill - 1) * share);
  return _sheet(
    [
      (_lane(2), '330e28 341231 311e71 515eea 74aefc c2d8fc c8d0fc b0a8ec'),
      (
        out(
          const [
            (-0.02, 0.955),
            (0.155, 0.9),
            (0.335, 0.832),
            (0.487, 0.762),
            (0.622, 0.682),
            (0.688, 0.585),
            (0.652, 0.5285),
            (0.56, 0.517),
          ],
        ),
        '250c26 210f36 181868 2b44e0 4676f8 5a8ef5 5a63c4 8c86d8',
      ),
      (
        out(
          const [
            (-0.02, 0.98),
            (0.165, 0.94),
            (0.35, 0.88),
            (0.51, 0.81),
            (0.645, 0.732),
            (0.73, 0.602),
            (0.702, 0.534),
            (0.62, 0.515),
          ],
        ),
        '1e0b28 140b34 13155c 1f2cbd 2838d2 2640b2 2c2f7c 54409c',
      ),
      (
        out(
          const [
            (-0.02, 1.0),
            (0.175, 0.985),
            (0.36, 0.955),
            (0.516, 0.912),
            (0.672, 0.79),
            (0.775, 0.62),
            (0.75, 0.544),
            (0.68, 0.515),
          ],
        ),
        '190825 0d0b32 0d104e 0d1259 0a0e3a 111a55 181a4e 3c2050',
      ),
      (
        out(
          const [
            (-0.02, 1.03),
            (0.2, 1.04),
            (0.41, 1.04),
            (0.585, 0.985),
            (0.77, 0.84),
            (0.86, 0.65),
            (0.83, 0.555),
            (0.76, 0.515),
          ],
          0.4,
        ),
        '190825 0c0a33 0b0e41 010618 02071a 02071a 130c22 361628',
      ),
      (
        const [
          (-0.02, 1.22),
          (0.25, 1.28),
          (0.6, 1.28),
          (0.9, 1.2),
          (1.08, 1.0),
          (1.08, 0.75),
          (1.06, 0.62),
          (1.06, 0.53),
        ],
        '190825 0c0b37 04072a 000308 000408 000308 010511 1a0c28',
      ),
    ],
    bend: bend,
  );
}

/// Where the columns of the far side stand at the horizon.
const _xs = [-0.02, 0.28, 0.4, 0.48, 0.56, 0.66, 0.76, 0.82, 0.88, 1.02];

/// How far each of them leans to the right on its way up.
const _leans = [0.0, 0.08, 0.35, 0.35, 0.25, 0.12, 0.0, 0.0, 0.0, 0.0];

/// Everything above the horizon, and the orange band at the left. The rows
/// pinch together at the throat and fan out on either side of it; the last
/// one is clear on the right, so the road shows under it.
OMeshRect _far() {
  const rows = [
    (
      '-0.03 -0.03 -0.03 -0.03 -0.03 -0.03 -0.05 -0.12 -0.2 -0.42',
      '08041d 05061b 060725 060b2b 070c32 '
          '0a1241 0d1754 1d2cab 3148e3 3762e2',
    ),
    (
      '0.22 0.21 0.19 0.165 0.13 0.08 0.01 -0.05 -0.11 -0.28',
      '1d0616 11072a 0a0e3b 0d134d 0c1452 '
          '0d1755 0d1755 1d2cab 3148e3 3762e2',
    ),
    (
      '0.32 0.31 0.3 0.28 0.24 0.18 0.095 0.035 -0.02 -0.14',
      '310b18 190930 141a68 172385 1b2891 '
          '1c2a93 17248a 2334c0 3148e3 3762e2',
    ),
    (
      '0.37 0.365 0.345 0.325 0.285 0.235 0.155 0.105 0.06 -0.05',
      '491615 260d34 1c2489 2534b3 2938b5 '
          '303eb9 253bb5 3351e5 395eed 3762e2',
    ),
    (
      '0.41 0.405 0.395 0.375 0.345 0.295 0.215 0.165 0.125 0.035',
      '6b1e18 35112d 3133a2 484fd4 635cde '
          '6b5fdd 485ada 4872eb 4770ec 3661e3',
    ),
    (
      '0.44 0.435 0.425 0.41 0.39 0.345 0.27 0.215 0.175 0.078',
      '8c2621 4e172e 43329c 6b61de 9276e7 '
          'ac7de3 9782eb 737aee 5d6be8 3a5cda',
    ),
    (
      '0.463 0.46 0.45 0.44 0.42 0.382 0.312 0.262 0.222 0.131',
      'ac2f29 681d31 4f338a 8363d2 a875da '
          'c875d1 a874d9 7c63db 524dce 3442bf',
    ),
    (
      '0.481 0.477 0.468 0.46 0.442 0.41 0.352 0.318 0.29 0.218',
      'bf3a33 7e2136 65327d 835fbf ac6bc9 '
          'c06cc4 ac58b0 8845a6 703ca1 4b329a',
    ),
    (
      '0.495 0.49 0.483 0.477 0.459 0.428 0.38 0.35 0.325 0.258',
      'd0433a 8f253b 7a3578 8e5daf b469bb '
          'd774c4 bf5cb9 a74ab4 9b42ac 6a359d',
    ),
    (
      '0.505 0.501 0.494 0.49 0.4725 0.442 0.405 0.378 0.355 0.291',
      'da4a3f a12c3f 8e3a78 bb69b1 d27ab7 '
          'e386bf e273b5 dc5fab d4529c ae3d99',
    ),
    (
      '0.513 0.51 0.503 0.4965 0.484 0.459 0.43 0.404 0.379 0.323',
      'e15242 b03345 a03e7b cf71af e585a0 '
          'ed9299 e7656d e35a6c da4c62 b03248',
    ),
    (
      '0.521 0.518 0.51 0.505 0.4945 0.476 0.465 0.448 0.427 0.37',
      'e6584c bd3947 bf4c83 e583b6 ea91a3 '
          'eb8b75 d84840 b02a27 701b18 42141a',
    ),
    (
      '0.531 0.528 0.518 0.5125 0.504 0.494 0.4915 0.489 0.486 0.475',
      'ea6151 d2454e d35084 f295c2 ef9baa '
          'ed8a73 c7433e a62f29 571516 29080f',
    ),
    (
      '0.546 0.538 0.528 0.523 0.513 0.51 0.511 0.5115 0.512 0.512',
      'ef6e5b e75759 d94c77 f17fc2 ee86b2 '
          'd55671 702448 4a1c41 2b153b 1a133b',
    ),
    (
      '0.568 0.5635 0.555 0.545 0.5215 0.522 0.524 0.527 0.53 0.535',
      'ef715e ee7f63 f19e70 f29c7a e67ecb '
          'a7406e 531d2f 40162a 300e1d 1e091f',
    ),
    (
      '0.65 0.61 0.578 0.558 0.533 0.53 0.537 0.545 0.553 0.575',
      'ee6160 f0627a f2788a f17e93 00e3a0e4 '
          '00a7406e 00531d2f 0040162a 00300e1d 001e091f',
    ),
  ];
  (double, double) at(int c, double y) =>
      (_xs[c] + _leans[c] * (0.5 - y).clamp(0, 0.3), y);
  return _sheet([
    for (final (ys, hues) in rows)
      (
        [for (final (c, y) in ys.split(' ').indexed) at(c, double.parse(y))],
        hues
      ),
  ]);
}

/// A thin line: the path above it where it has faded out, its own path,
/// the path below it where it has faded out, and its colors. A line with no
/// path above it fades out where the line before it does.
typedef _Line = (_Path?, _Path, _Path, String);

/// A mesh of [lines], each a lit row between two clear ones. [light] scales
/// how opaque they are.
OMeshRect _lit(double light, List<_Line> lines, {double bend = 0}) {
  final rows = [
    for (final (above, line, below, row) in lines) ...[
      if (above != null) (above, row, 0.0),
      (line, row, light),
      (below, row, 0.0),
    ],
  ];
  return _mesh(
    [for (final row in rows) row.$1],
    [
      for (final (_, row, strength) in rows)
        [
          for (final hue in _hues(row))
            hue.withValues(alpha: (hue.a * strength).clamp(0, 1)),
        ],
    ],
    bend,
  );
}

/// The pale blue line that goes around the bend on the rim.
OMeshRect _gleam(double light, double bend) => _lit(
      light,
      [
        (
          _lane(1.9, -0.045),
          _lane(2),
          _lane(2.08, 0.035),
          '00381040 40401c68 303c289c 26606cf0 '
              '90b4e8ff 74d4ecff b0e0ecff 00f4c8f0',
        ),
      ],
      bend: bend,
    );

/// [path] moved down [by] a fraction of the height.
_Path _drop(_Path path, double by) => [for (final (x, y) in path) (x, y + by)];

/// Two dark rays between the colors of the sky, then the bright lines that run
/// on to the right above the horizon.
OMeshRect _sparks(double light) {
  const vale = [(0.64, 0.424), (0.77, 0.352), (0.89, 0.292), (1.02, 0.232)];
  const seam = [(0.72, 0.428), (0.82, 0.396), (0.92, 0.358), (1.02, 0.312)];
  const pale = [(0.50, 0.500), (0.58, 0.488), (0.68, 0.463), (0.80, 0.430)];
  const thin = [(0.50, 0.504), (0.58, 0.495), (0.68, 0.480), (0.80, 0.463)];
  const dim = [(0.70, 0.482), (0.82, 0.4715), (0.92, 0.4555), (1.02, 0.434)];
  const main = [(0.53, 0.505), (0.70, 0.4885), (0.86, 0.4815), (1.02, 0.4605)];
  const level = [(0.42, 0.516), (0.53, 0.5110), (0.67, 0.5045), (0.84, 0.5005)];
  return _lit(light, [
    (
      _drop(vale, -0.022),
      vale,
      _drop(vale, 0.014),
      '00904890 44803484 54702a84 486c2c84',
    ),
    (
      _drop(seam, -0.016),
      seam,
      _drop(seam, 0.012),
      '00c83860 38b82c50 48a82444 34902444',
    ),
    (
      _drop(pale, -0.01),
      pale,
      _drop(pale, 0.0035),
      '00f8b8c0 70f8b8c0 38f8b4a0 00e86858',
    ),
    (
      null,
      thin,
      _drop(thin, 0.004),
      '00f8b8c0 90fac0c4 60f8a888 00e05848',
    ),
    (
      _drop(dim, -0.018),
      dim,
      _drop(dim, 0.004),
      '00d83828 a0d83c2c a0701a14 50401210',
    ),
    (
      _drop(main, -0.009),
      main,
      _drop(main, 0.005),
      '00f8b8a0 c8f4946c b0cc3c28 78602016'
    ),
    (
      _drop(level, -0.005),
      level,
      _drop(level, 0.004),
      '00f080b0 a0fab4c8 b0ec6f62 00b03838',
    ),
  ]);
}
