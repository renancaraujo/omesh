import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// The grain of the picture: a trace of it, strongest in the midtones.
const OMeshGrain firstLightGrain = OMeshGrain(
  amount: 0.011,
  scatter: 0.5,
  shadows: 0.5,
  midtones: 1,
  highlights: 0.3,
);

/// Where every mesh starts and ends across, just outside the picture.
const _left = -0.02;
const _right = 1.02;

/// The height of the horizon.
const _horizon = 0.5635;

/// Where along the horizon the sun sits to begin with.
const _sunrise = 0.66;

/// A smooth curve through the points at [xs] and [ys].
double Function(double) _through(List<double> xs, List<double> ys) {
  final last = xs.length - 1;
  double chord(int i) => (ys[i + 1] - ys[i]) / (xs[i + 1] - xs[i]);
  final slopes = [
    for (var i = 0; i <= last; i++)
      if (i == 0)
        chord(0)
      else if (i == last)
        chord(last - 1)
      else
        (ys[i + 1] - ys[i - 1]) / (xs[i + 1] - xs[i - 1]),
  ];
  return (x) {
    var i = 0;
    while (i < last - 1 && x > xs[i + 1]) {
      i++;
    }
    final w = xs[i + 1] - xs[i];
    final t = (x - xs[i]) / w;
    final a = slopes[i] * w;
    final b = slopes[i + 1] * w;
    final rise = ys[i + 1] - ys[i];
    return ys[i] +
        t * (a + t * (3 * rise - 2 * a - b + t * (a + b - 2 * rise)));
  };
}

/// A mesh with a column at each of [xs]. Every row runs through its heights
/// in [ys] and takes its colors from [colors].
OMeshRect _rows(
  List<double> xs,
  List<List<double>> ys,
  List<List<Color>> colors, {
  bool smoothColors = false,
}) {
  final from = xs.first;
  final span = xs.last - from;
  final lines = [for (final row in ys) _through(xs, row)];
  return surface(
    cols: xs.length,
    rows: ys.length,
    us: [for (final x in xs) (x - from) / span],
    smoothColors: smoothColors,
    at: (row, u) => Offset(from + span * u, lines[row](from + span * u)),
    color: (row, col, _) => colors[row][col],
  );
}

List<Color> _solid(List<int> rgb) => [for (final c in rgb) C(0xff000000 | c)];

List<Color> _veil(List<int> rgb, List<double> opacity) => [
      for (var i = 0; i < rgb.length; i++)
        C(0xff000000 | rgb[i]).withValues(alpha: opacity[i]),
    ];

List<double> _down(List<double> top, List<double> depth, double t) =>
    [for (var i = 0; i < top.length; i++) top[i] + depth[i] * t];

/// The sky. Its rows follow lines of equal brightness, which sink to the
/// right, so the light fans out of the left edge.
OMeshRect _sky() => _rows(
      const [_left, 0.1, 0.25, 0.33, 0.42, 0.6, 0.78, _right],
      const [
        [-0.02, -0.02, -0.02, -0.02, -0.02, -0.02, -0.02, -0.02],
        [0.13, 0.13, 0.13, 0.132, 0.135, 0.14, 0.15, 0.16],
        [0.195, 0.2, 0.212, 0.22, 0.23, 0.255, 0.285, 0.33],
        [0.248, 0.252, 0.272, 0.284, 0.298, 0.325, 0.35, 0.368],
        [0.299, 0.302, 0.325, 0.337, 0.349, 0.395, 0.415, 0.425],
        [0.338, 0.345, 0.367, 0.392, 0.426, 0.458, 0.47, 0.475],
        [0.37, 0.38, 0.401, 0.424, 0.465, 0.495, 0.505, 0.51],
        [0.41, 0.425, 0.455, 0.49, 0.5, 0.53, 0.535, 0.54],
        [0.446, 0.469, 0.508, 0.534, 0.555, 0.565, 0.565, 0.565],
        [0.585, 0.585, 0.585, 0.585, 0.585, 0.585, 0.585, 0.585],
      ],
      [
        _solid(const [
          0x0c0c0a, 0x0c0c0a, 0x0c0c0a, 0x0c0c0a, 0x0c0c0a, 0x0b0b09, //
          0x0b0b09, 0x0b0b09,
        ]),
        _solid(const [
          0x121212, 0x111111, 0x111110, 0x111110, 0x10100f, 0x0f0f0e, //
          0x0e0e0d, 0x0e0e0d,
        ]),
        _solid(const [
          0x191922, 0x1a1a24, 0x1a1b25, 0x191b24, 0x181b24, 0x1a1c27, //
          0x191c26, 0x1c2030,
        ]),
        _solid(const [
          0x252a42, 0x252b43, 0x252d47, 0x262d48, 0x272e4a, 0x282f4b, //
          0x252b44, 0x262d49,
        ]),
        _solid(const [
          0x404b77, 0x414b7a, 0x414b7d, 0x414b7c, 0x3f497a, 0x3d4775, //
          0x404b7a, 0x3d4a7a,
        ]),
        _solid(const [
          0x6673b3, 0x6574b5, 0x6572b6, 0x6b7ac1, 0x6776bf, 0x626bac, //
          0x6572b2, 0x5867aa,
        ]),
        _solid(const [
          0x8d9be5, 0x8c9ee8, 0x8294de, 0x8191df, 0x7a88d5, 0x858dd2, //
          0x828dd2, 0x7681c8,
        ]),
        _solid(const [
          0xc0ccfc, 0xbac8fd, 0xabbcfd, 0xa2b5fa, 0x9eacf8, 0xaaaff0, //
          0xa8aee8, 0x9ea3e2,
        ]),
        _solid(const [
          0xfafaff, 0xd8e1ff, 0xb8c6ff, 0xb6baf9, 0xc2c9ff, 0xc2c4f8, //
          0xb2b6ee, 0xa9a8e4,
        ]),
        _solid(const [
          0xf6f8ff, 0xd8e1ff, 0xb0bcfc, 0xbabff9, 0xc4caff, 0xc2c4f8, //
          0xb2b6ee, 0xa9a8e4,
        ]),
      ],
    );

/// The hill on the left: a ridge that is crisp at the edge of the picture and
/// melts into the sky further in. [soft] stretches that ridge downwards.
OMeshRect _hill(double soft) {
  const top = [0.4465, 0.4615, 0.4857, 0.4985, 0.52];
  const bottom = 0.59;
  const seen = [1.0, 1.0, 1.0, 1.0, 0.0];
  List<double> under(List<double> depth) => _down(top, depth, soft);
  final body = under(const [0.034, 0.035, 0.0385, 0.038, 0.03]);
  return _rows(
    const [_left, 0.05, 0.16, 0.23, 0.32],
    [
      top,
      under(const [0.006, 0.0085, 0.013, 0.014, 0.01]),
      under(const [0.0125, 0.0165, 0.024, 0.024, 0.019]),
      body,
      [for (final y in body) lerpD(y, bottom, 0.5)],
      List.filled(5, bottom),
    ],
    [
      _veil(
        const [0xc4ccff, 0xc4d0ff, 0xb8c6ff, 0xb0beff, 0xaebcfc],
        List.filled(5, 0),
      ),
      _veil(
        const [0x8690e6, 0x8794e8, 0x8d9bea, 0xa0b0fa, 0xa8b6fb],
        seen,
      ),
      _veil(
        const [0x5a62a6, 0x5c66a9, 0x6f7cc4, 0x909fe9, 0xa4b0f6],
        seen,
      ),
      _veil(
        const [0x2f3858, 0x363e63, 0x5f6bac, 0x8691d6, 0xa0a8f0],
        seen,
      ),
      _veil(
        const [0x3b4473, 0x444e84, 0x6a74b4, 0x828ad0, 0x9aa2ea],
        seen,
      ),
      _veil(
        const [0x616eb3, 0x6771bb, 0x7c8ad4, 0x8796dc, 0x98a2ea],
        seen,
      ),
    ],
  );
}

/// The bright plain under the horizon. The light gathers in a white streak
/// just above the ridge of the far dune, and its rows close up on that streak.
OMeshRect _plain() => _rows(
      const [_left, 0.12, 0.24, 0.34, 0.43, 0.52, 0.61, 0.82, _right],
      smoothColors: true,
      [
        List.filled(9, _horizon),
        const [0.6, 0.6, 0.6, 0.6, 0.6, 0.595, 0.588, 0.58, 0.58],
        const [0.655, 0.65, 0.65, 0.642, 0.635, 0.622, 0.602, 0.595, 0.6],
        const [0.705, 0.705, 0.7, 0.672, 0.6545, 0.64, 0.613, 0.61, 0.625],
        const [0.735, 0.735, 0.725, 0.702, 0.677, 0.657, 0.63, 0.635, 0.66],
        const [0.9, 0.88, 0.86, 0.83, 0.78, 0.74, 0.7, 0.7, 0.76],
      ],
      [
        _solid(const [
          0x4f5997, 0x626cb0, 0x868fd4, 0xaab4f2, 0xbcc6fc, 0xc4cafa, //
          0xd4cdfa, 0xbcb4ec, 0xa2a0e0,
        ]),
        _solid(const [
          0x6975c0, 0x7786d3, 0x8896df, 0x9bacf1, 0xb9c5fe, 0xc7cffd, //
          0xd2d2fb, 0xbab4ec, 0x9c9edd,
        ]),
        _solid(const [
          0x90a3f2, 0x9caefb, 0xb0c0fd, 0xbfccfd, 0xd4dcfd, 0xe0e4fe, //
          0xd2d6fd, 0xaab3f1, 0x9099e4,
        ]),
        _solid(const [
          0xadbcfc, 0xbbc6fe, 0xcfd4fd, 0xe6e8ff, 0xfaf9ff, 0xffffff, //
          0xd6dcfc, 0xa6aaec, 0x8c97e2,
        ]),
        _solid(const [
          0xb0bbfb, 0xb9c3fd, 0xc4caff, 0xc4cffe, 0xd6dffe, 0xdce4ff, //
          0xb8c4fc, 0x9aa0e6, 0x7a88d3,
        ]),
        _solid(const [
          0x7c8bd8, 0x8490e4, 0x8a98ee, 0x9aa8f4, 0xa4b4fa, 0xa0b0f8, //
          0x98a8f4, 0x8c98dc, 0x6474be,
        ]),
      ],
    );

/// The horizon and the sun in one mesh: a thread of rose that feathers out
/// above and below and swells into a flat white lens, under a low dome of
/// haze. [sun] is where the lens sits, [glow] how high the haze stands.
OMeshRect _light(double sun, double glow) {
  const near = 0.09;
  const at = [
    _left, 0.2, 0.32, 0.45, _sunrise - near, _sunrise, _sunrise + near, 0.86,
    _right, //
  ];
  final wide = near * lerpD(0.75, 1, glow);
  // The lens keeps its shape as it moves; the other columns share what is
  // left on either side.
  final xs = [
    for (final x in at)
      if (x <= _sunrise - near)
        lerpD(_left, sun - wide, (x - _left) / (_sunrise - near - _left))
      else if (x >= _sunrise + near)
        lerpD(
          sun + wide,
          _right,
          (x - _sunrise - near) / (_right - _sunrise - near),
        )
      else
        sun,
  ];
  // Left of the sun the thread fades out towards the edge of the picture.
  final seen = [
    for (final x in xs)
      if (x < sun) smooth((x - 0.06) / 0.46) else 1.0,
  ];
  List<Color> thread(List<int> rgb, List<double> opacity) => _veil(
        rgb,
        [for (var i = 0; i < xs.length; i++) opacity[i] * seen[i]],
      );
  List<double> above(List<double> hs) =>
      [for (final h in hs) _horizon - h * lerpD(0.55, 1, glow)];
  List<double> line(List<double> hs) => [for (final h in hs) _horizon + h];
  return _rows(
    xs,
    smoothColors: true,
    [
      above(const [
        0.014, 0.021, 0.032, 0.05, 0.1, 0.12, 0.098, 0.05, 0.04, //
      ]),
      above(const [
        0.009, 0.015, 0.02, 0.028, 0.042, 0.0625, 0.04, 0.027, 0.022, //
      ]),
      above(const [
        0.005, 0.009, 0.011, 0.0125, 0.0108, 0.0225, 0.0108, 0.012, 0.011, //
      ]),
      line(const [
        0, 0, 0, -0.0005, -0.001, -0.004, -0.001, -0.0005, -0.0005, //
      ]),
      line(const [
        0.005, 0.0075, 0.0085, 0.009, 0.0082, 0.0112, 0.0082, 0.008, 0.008, //
      ]),
      line(const [
        0.01, 0.015, 0.018, 0.02, 0.022, 0.028, 0.024, 0.018, 0.016, //
      ]),
    ],
    [
      _veil(List.filled(9, 0xe8b0d4), List.filled(9, 0)),
      thread(
        const [
          0xe8a8c8, 0xe8a8c8, 0xe8b0d8, 0xe4c0ec, 0xeac2ea, 0xf8b4cc, //
          0xe8bce6, 0xe0b8e4, 0xe0b0dc,
        ],
        const [0, 0.1, 0.12, 0.14, 0.24, 0.45, 0.22, 0.12, 0.08],
      ),
      thread(
        const [
          0xe8a0b8, 0xe8a0b8, 0xe0b0d8, 0xe4c4f4, 0xfdd2ea, 0xfdd8e2, //
          0xfdd0e6, 0xf0bcdc, 0xdcacda,
        ],
        const [0, 0.45, 0.5, 0.66, 0.96, 1, 0.93, 0.65, 0.45],
      ),
      thread(
        const [
          0xecb0d8, 0xecb0d8, 0xf0b8dc, 0xfbd0f0, 0xffecf2, 0xfffffc, //
          0xffecec, 0xfccadc, 0xf0b8d4,
        ],
        List.filled(9, 1),
      ),
      thread(
        const [
          0xe0a0c8, 0xe0a0c8, 0xd4b0e4, 0xdec8fa, 0xf2d4f8, 0xfcdcf2, //
          0xf4ccee, 0xe0b8e6, 0xc8b0e0,
        ],
        const [0, 0.4, 0.48, 0.62, 0.85, 0.95, 0.85, 0.7, 0.6],
      ),
      _veil(List.filled(9, 0xe0ccfc), List.filled(9, 0)),
    ],
  );
}

/// Two faint lines on the plain to the right of the dune. The lower one closes
/// off the lighter strip under the horizon.
OMeshRect _streaks() => _rows(
      const [0.79, _right],
      [
        for (final y in const [
          0.594, 0.5975, 0.6185, 0.6225, 0.6245, 0.627, 0.645, //
        ])
          [y, y],
      ],
      [
        _veil(const [0xa8b4f4, 0xa8b4f4], const [0, 0]),
        _veil(const [0xa8b4f4, 0xa8b8f8], const [0, 0.4]),
        _veil(const [0x9ca0e8, 0x969ae4], const [0.2, 0.5]),
        _veil(const [0xaea6f6, 0xa49ef2], const [0.6, 0.75]),
        _veil(const [0xa8a2f4, 0xa09af0], const [0.6, 0.75]),
        _veil(const [0x8490dc, 0x7e8bd6], const [0.7, 0.75]),
        _veil(const [0x7e8bd6, 0x7a88d2], const [0, 0]),
      ],
    );

/// Where the crest of the far dune is.
const _crest = Offset(0.73, 0.575);

/// The far dune: crisp from the crest down its right side, dissolving to the
/// left, darkest just under the ridge and lifting into mist further down.
/// [soft] stretches the ridge downwards. The crest takes on some rose when
/// [sun] is just left of it, less of it the softer the ridge.
OMeshRect _farDune(double soft, double sun) {
  const xs = [
    _left, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.68, 0.73, 0.78, 0.84, 0.91, //
    _right,
  ];
  const top = [
    0.726, 0.732, 0.722, 0.71, 0.6885, 0.6562, 0.618, 0.5865, 0.575, 0.5936, //
    0.626, 0.655, 0.685,
  ];
  List<double> under(List<double> depth) => _down(top, depth, soft);
  // It ends where the near dune starts to cover it, and runs on a little
  // under the see-through part of that ridge.
  final near = _through(_nearXs, _nearTop);
  final cover = _through(_nearXs, _nearDepth);
  const edge = [
    0.032, 0.0185, 0.0165, 0.0155, 0.0145, 0.0138, 0.009, 0.005, 0.0035, //
    0.0028, 0.0035, 0.009, 0.015,
  ];
  const darkest = [
    0.115, 0.079, 0.076, 0.07, 0.064, 0.066, 0.058, 0.06, 0.06, 0.045, //
    0.027, 0.036, 0.048,
  ];
  final tight = math.min(soft, 1.25);
  final dark = _down(top, darkest, tight);
  final foot = [
    for (var i = 0; i < xs.length; i++) math.max(near(xs[i]), dark[i] + 0.012),
  ];
  final blush = 1 - 0.8 * smooth((soft - 1) / 0.6);
  // The rose fades with distance from the sun and with depth below the crest.
  List<Color> warm(List<int> rgb, int rose) => [
        for (var i = 0; i < rgb.length; i++)
          mix(
            C(0xff000000 | rgb[i]),
            C(0xff000000 | rose),
            blush *
                bell(xs[i] - sun - (_crest.dx - _sunrise), 0.026) *
                (1 - smooth((top[i] - _crest.dy) / 0.04)),
          ),
      ];
  return _rows(
    xs,
    [
      top,
      _down(top, edge, tight),
      under(const [
        0.061, 0.0355, 0.0315, 0.029, 0.0265, 0.025, 0.021, 0.0185, 0.0185, //
        0.0085, 0.0075, 0.016, 0.025,
      ]),
      under(const [
        0.087, 0.056, 0.0505, 0.049, 0.0405, 0.0415, 0.036, 0.0325, 0.0315, //
        0.02, 0.0145, 0.025, 0.035,
      ]),
      dark,
      foot,
      [
        for (var i = 0; i < xs.length; i++)
          foot[i] + math.max(0.01, 0.4 * cover(xs[i]) * soft),
      ],
    ],
    [
      _veil(
        const [
          0xb1bafb, 0xb7c1fd, 0xbfc7fd, 0xb8c4ff, 0xb8c6ff, 0xb0c0ff, //
          0xa4b6ff, 0xb8a4e4, 0xb084a8, 0x8a84b8, 0x7c84d0, 0x7a88d4, //
          0x7886d3,
        ],
        List.filled(13, 0),
      ),
      warm(
        const [
          0x9dadf8, 0xa9b6fe, 0xa8b4fa, 0x9aaaf6, 0x8a9cea, 0x929fe9, //
          0x8c9ee6, 0x8c8ac8, 0x7c80b8, 0x605c88, 0x5c64a4, 0x6472ba, //
          0x6c7cc8,
        ],
        0xb0728f,
      ),
      warm(
        const [
          0x91a3ef, 0x9dacf7, 0x8a99f0, 0x7080d0, 0x5764a8, 0x535e99, //
          0x434b78, 0x3f3d5c, 0x3a3a55, 0x3c3850, 0x3e487a, 0x505e9e, //
          0x6474be,
        ],
        0x443343,
      ),
      _solid(const [
        0x7c8bd8, 0x8490e4, 0x6674c8, 0x515da4, 0x38426d, 0x2c3353, //
        0x272c45, 0x1e2337, 0x1f2230, 0x23263a, 0x323b61, 0x47548e, //
        0x606cb6,
      ]),
      _solid(const [
        0x8090e0, 0x7e8ade, 0x606eba, 0x455090, 0x2f375b, 0x282d4b, //
        0x1f253b, 0x1f253c, 0x1f263b, 0x222940, 0x2e365a, 0x47538e, //
        0x5c69b2,
      ]),
      _solid(const [
        0x8494e2, 0x808ce0, 0x5e6cb7, 0x404a82, 0x323c65, 0x2a3051, //
        0x303760, 0x3b447b, 0x3d487f, 0x3b4676, 0x3c477d, 0x485490, //
        0x626eb8,
      ]),
      _solid(const [
        0x7884d0, 0x707cc8, 0x5662a6, 0x3e477e, 0x313b63, 0x292f4f, //
        0x2e365b, 0x384270, 0x3b4679, 0x3a4577, 0x3a4577, 0x47538f, //
        0x606cb6,
      ]),
    ],
  );
}

/// Threads of light and shade combed along the shore of the plain and down
/// the flank of the far dune. They fade out before the middle of the picture.
/// The flank follows the ridge as [soft] stretches it, and is gone when the
/// ridge is tightest.
OMeshRect _threads(double soft) {
  const shore = [0.739, 0.722, 0.672, 0.65];
  final flank = _down(shore, const [0.101, 0.077, 0.042, 0.036], soft);
  final seen = smooth((soft - 0.4) / 0.6);
  List<double> by(List<double> line, double d) => [for (final y in line) y + d];
  return _rows(
    const [_left, 0.2, 0.4, 0.48],
    [
      by(shore, -0.013),
      shore,
      by(shore, 0.003),
      by(flank, -0.02 * soft),
      by(flank, -0.007 * soft),
      flank,
      by(flank, 0.007 * soft),
    ],
    [
      _veil(List.filled(4, 0xf4ecff), List.filled(4, 0)),
      _veil(List.filled(4, 0xf4ecff), const [0.03, 0.17, 0.06, 0]),
      _veil(List.filled(4, 0xd0d4ff), List.filled(4, 0)),
      _veil(List.filled(4, 0x4850a0), List.filled(4, 0)),
      _veil(List.filled(4, 0x4048a0), [0, 0.14 * seen, 0.14 * seen, 0]),
      _veil(List.filled(4, 0x7880d0), [0, 0.12 * seen, 0.12 * seen, 0]),
      _veil(List.filled(4, 0x7078c8), List.filled(4, 0)),
    ],
  );
}

/// The columns of the near dune.
const List<double> _nearXs = [
  _left, 0.1, 0.2, 0.3, 0.4, 0.5, 0.7, 0.78, 0.86, _right, //
];

/// The ridge of the near dune at each of its columns.
const _nearTop = [
  0.8, 0.79, 0.785, 0.785, 0.776, 0.7475, 0.698, 0.688, 0.6985, 0.7285, //
];

/// How far under that ridge the near dune turns black.
const _nearDepth = [
  0.13, 0.116, 0.102, 0.081, 0.065, 0.057, 0.036, 0.0335, 0.0335, 0.036, //
];

/// The near dune: nearly black, with a long blue haze at its left end. [soft]
/// stretches its ridge downwards.
OMeshRect _nearDune(double soft) {
  const top = _nearTop;
  List<double> under(List<double> part) => [
        for (var i = 0; i < top.length; i++)
          top[i] + _nearDepth[i] * part[i] * soft,
      ];
  return _rows(
    _nearXs,
    [
      top,
      under(const [
        0.33, 0.33, 0.33, 0.33, 0.31, 0.3, 0.24, 0.24, 0.25, 0.3, //
      ]),
      under(const [
        0.66, 0.66, 0.66, 0.66, 0.6, 0.58, 0.52, 0.52, 0.52, 0.56, //
      ]),
      _down(top, _nearDepth, soft),
      [
        for (var i = 0; i < top.length; i++)
          math.max(
            top[i] + _nearDepth[i] * soft + 0.02,
            0.9 - 0.04 * _nearXs[i],
          ),
      ],
      List.filled(10, 1.05),
    ],
    [
      _veil(
        const [
          0x8d9eeb, 0x8490e4, 0x5e6cb7, 0x424c86, 0x313b63, 0x292f4f, //
          0x3b447b, 0x3b4676, 0x3d477b, 0x626eb8,
        ],
        List.filled(10, 0),
      ),
      _solid(const [
        0x717fca, 0x6574b9, 0x525d9f, 0x3f4881, 0x2b3356, 0x242a44, //
        0x272e49, 0x272d46, 0x2a304a, 0x4a5792,
      ]),
      _solid(const [
        0x4e5d9d, 0x505b9e, 0x414c83, 0x2c3558, 0x202739, 0x1d1f2d, //
        0x1b1d28, 0x1b1d28, 0x191b27, 0x282d47,
      ]),
      _solid(const [
        0x343f69, 0x323a62, 0x252d48, 0x1e2538, 0x1a1b28, 0x16181d, //
        0x141517, 0x121313, 0x131516, 0x15181f,
      ]),
      _solid(const [
        0x2f375b, 0x2c3454, 0x232a44, 0x1d2032, 0x1a1b27, 0x151619, //
        0x111211, 0x10100f, 0x111110, 0x151617,
      ]),
      _solid(const [
        0x262f4e, 0x222842, 0x1f233b, 0x1c2036, 0x1c1f32, 0x1c1e31, //
        0x1e2030, 0x1e2030, 0x1e2030, 0x1e2030,
      ]),
    ],
  );
}

final GalleryEntry firstLightEntry = stillLayers(
  'First Light',
  'Eight stacked meshes whose rows follow the light, close together at a '
      'crisp edge and far apart in haze.',
  (k) {
    final sun = k[0];
    final glow = k[1];
    final soft = k[2];
    return [
      _sky(),
      _hill(soft),
      _plain(),
      _light(sun, glow),
      _streaks(),
      _farDune(soft, sun),
      _threads(soft),
      _nearDune(soft),
    ];
  },
  knobs: const [
    Knob('Sun', _sunrise, min: 0.34, max: 0.8),
    Knob('Glow', 1, max: 2),
    Knob('Haze', 1, min: 0.4, max: 1.6),
  ],
  aspect: 1232 / 928,
);
