import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const heatwaveGrain = OMeshGrain(
  amount: 0.02,
  scatter: 0,
  shadows: 0.55,
  midtones: 0.35,
  highlights: 0.15,
);

/// A height along x.
typedef _Line = double Function(double x);

/// One row of a sheet: its line and its colors, left to right.
typedef _Row = (_Line, List<int>);

/// A smooth line through nine heights spread evenly from the left edge to the
/// right one, straight past both. [swell] scales how far it strays from the
/// straight line between its ends.
_Line _line(List<double> ys, double swell) {
  final n = ys.length - 1;
  final keys = [
    for (var i = 0; i <= n; i++)
      () {
        final chord = lerpD(ys.first, ys.last, i / n);
        return chord + (ys[i] - chord) * swell;
      }(),
  ];
  double key(int i) => switch (i) {
        < 0 => 2 * keys[0] - keys[1],
        _ when i > n => 2 * keys[n] - keys[n - 1],
        _ => keys[i],
      };
  return (x) {
    if (x < 0) return keys[0] + x * n * (key(1) - key(-1)) / 2;
    if (x > 1) return keys[n] + (x - 1) * n * (key(n + 1) - key(n - 1)) / 2;
    final t = x * n;
    final i = t.floor().clamp(0, n - 1);
    final u = t - i;
    final (a, b, c, d) = (key(i - 1), key(i), key(i + 1), key(i + 2));
    return b +
        0.5 * u * (c - a) +
        u * u * (a - 2.5 * b + 2 * c - 0.5 * d) +
        0.5 * u * u * u * (3 * b - a - 3 * c + d);
  };
}

_Line _off(_Line line, double by) => (x) => line(x) + by;

_Line _between(_Line a, _Line b, double t) => (x) => lerpD(a(x), b(x), t);

/// A mesh of [rows] with a column at each of [xs]. With [melt] on, the first
/// row is see-through.
OMeshRect _sheet(
  List<double> xs,
  List<_Row> rows, {
  bool melt = false,
  Color? bg,
  OMeshColorSpace? space,
}) =>
    surface(
      cols: xs.length,
      rows: rows.length,
      us: [for (final x in xs) (x - xs.first) / (xs.last - xs.first)],
      bg: bg,
      space: space,
      at: (row, u) {
        final x = lerpD(xs.first, xs.last, u);
        return Offset(x, rows[row].$1(x));
      },
      color: (row, col, _) {
        final color = C(0xff000000 | rows[row].$2[col]);
        return melt && row == 0 ? fade(color, 0) : color;
      },
    );

/// One fine line: the line it follows, its color, how far off the line it
/// runs and how strong it is, the last two at each column.
typedef _Hair = (_Line, int, List<double>, List<double>);

/// Fine lines side by side in one see-through mesh with a column at each of
/// [xs]. Each blends straight into the next.
OMeshRect _comb(List<double> xs, List<_Hair> hairs) {
  double drift(List<double> by, double x) {
    var i = 0;
    while (i < xs.length - 2 && x > xs[i + 1]) {
      i++;
    }
    return lerpD(by[i], by[i + 1], (x - xs[i]) / (xs[i + 1] - xs[i]));
  }

  return surface(
    cols: xs.length,
    rows: hairs.length,
    us: [for (final x in xs) (x - xs.first) / (xs.last - xs.first)],
    space: OMeshColorSpace.linear,
    at: (row, u) {
      final x = lerpD(xs.first, xs.last, u);
      final (line, _, by, _) = hairs[row];
      return Offset(x, line(x) + drift(by, x));
    },
    color: (row, col, _) {
      final (_, color, _, strength) = hairs[row];
      return fade(C(0xff000000 | color), strength[col]);
    },
  );
}

const _combXs = [-0.02, 0.33, 0.66, 1.02];
const _streakXs = [0.05, 0.6, 1.02];
const _crestXs = [0.4, 0.66, 1.02];
const _skyXs = [-0.02, 0.25, 0.5, 0.75, 1.02];
const _veilXs = [
  -0.02, 0.06, 0.13, 0.2, 0.28, 0.38, 0.5, 0.66, 0.84, 1.02, //
];
const _duneXs = [
  -0.02, 0.18, 0.35, 0.46, 0.54, 0.63, 0.72, 0.8, 0.89, 1.02, //
];
const _ribbonXs = [-0.02, 0.2, 0.4, 0.6, 0.8, 1.02];

final GalleryEntry heatwaveEntry = stillLayers(
  'Heatwave',
  'Stacked meshes whose rows follow the same few flowing lines, crowded at '
      'each ribbon and spread out in the dark.',
  aspect: 816 / 1456,
  knobs: const [
    Knob('Swell', 1, min: 0.5, max: 1.35),
    Knob('Climb', 0, min: -1, max: 1),
  ],
  (k) {
    // Climb lifts the right side of every line.
    _Line wave(List<double> ys) {
      final line = _line(ys, k[0]);
      return (x) => line(x) - 0.09 * k[1] * x * x.abs();
    }

    final crest = wave(
      const [.3455, .3331, .3312, .3487, .3661, .3712, .3674, .3578, .3432],
    );
    final high = wave(
      const [.4485, .4602, .4657, .4588, .4402, .4258, .4093, .3880, .3654],
    );
    final mid = wave(
      const [.4986, .5096, .5215, .5282, .5316, .5268, .5165, .4973, .4718],
    );
    final low = wave(
      const [.6106, .6120, .6115, .6099, .6037, .5893, .5652, .5337, .5027],
    );
    final last = wave(
      const [.6435, .6408, .6390, .6360, .6298, .6161, .5948, .5639, .5302],
    );
    // The crest is a hair of light on the left and a broad band on the right.
    double thick(double x) => lerpD(0.3, 1, smooth((x - 0.28) / 0.45));
    _Line rim(double by) => (x) => crest(x) + by * thick(x);

    // The fold hangs from the crest and the dune from the high ribbon, each
    // by the same distance whatever the swell.
    final hang = _line(
      const [.0040, .0094, .0538, .0543, .0419, .0268, .0196, .0147, .0098],
      1,
    );
    double fold(double x) => crest(x) + hang(x);
    final drop = _line(
      const [.0115, .0113, .0118, .0122, .0046, .0071, .0320, .0622, .0824],
      1,
    );
    double dune(double x) => high(x) + drop(x);
    double shoulder(double x) => high(x) + math.min(0.008, 0.4 * drop(x));

    // The dark between the crest and the fold.
    _Line shade(double t) => _between(rim(0.006), fold, t);

    // The first dark under the fold: right below it on the left, where the
    // fold hides under the crest, further down past that.
    double hollow(double x) =>
        lerpD(fold(x), high(x), lerpD(0.08, 0.25, smooth(x / 0.25)));

    // The dark between the high ribbon and the dune: halfway down where they
    // nearly touch, close under the ribbon where they part.
    double valley(double x) =>
        high(x) + drop(x) * lerpD(0.55, 0.22, smooth((x - 0.55) / 0.4));

    // The glow above the high ribbon, squeezed where the fold comes close.
    _Line above(double by) =>
        (x) => high(x) - by * math.min(1, 20 * (high(x) - fold(x)));

    // Just above the top edge of the dune, then the dark below it.
    double brow(double x) => dune(x) - math.min(0.0015, 0.15 * drop(x));
    double body(double x) => mid(x) - dune(x);
    double slope(double x) => dune(x) + math.min(0.0125, 0.4 * body(x));

    // Where the glow above the middle ribbon starts to darken into the dune,
    // and the edge of that ribbon.
    double belly(double x) => mid(x) - math.min(0.0185, 0.26 * body(x));
    double lip(double x) => mid(x) - math.min(0.007, 0.2 * body(x));

    _Line sky(double t) => (x) => lerpD(-0.02, crest(x) - 0.022, t);

    // The middle and low ribbons are thinner on the right, where they close
    // in on each other.
    double narrow(double x) => lerpD(1, 0.6, smooth((x - 0.5) / 0.5));
    _Line over(double by) => (x) => mid(x) + by * narrow(x);
    _Line under(double by) => (x) => low(x) - by * narrow(x);
    _Line red(double t) => _between(over(0.0215), under(0.0235), t);

    // Below the glow: how far down to the foot of the picture, at the left
    // and at the right edge.
    _Line deep(double left, double right) =>
        (x) => lerpD(last(x) + 0.07, 1.02, lerpD(left, right, x));

    return [
      // The dark above, down to just behind the crest.
      _sheet(
        _skyXs,
        [
          (sky(0), [0x090200, 0x0c0201, 0x0a0200, 0x0d0101, 0x0a0200]),
          (sky(0.52), [0x100000, 0x140000, 0x210103, 0x260101, 0x230104]),
          (sky(0.85), [0x210100, 0x290101, 0x3f010e, 0x470210, 0x450110]),
          (crest, [0x4c0101, 0x4a0003, 0x72020f, 0x86071c, 0x83041e]),
        ],
        bg: black,
      ),
      // The crest, the two dark folds under it and the high ribbon.
      _sheet(
        _veilXs,
        [
          (
            rim(-0.022),
            [
              0x480101, 0x4e0100, 0x4a0000, 0x480001, 0x530108, 0x74060c, //
              0x7b0615, 0x7a0314, 0x7c0519, 0x77061b, //
            ],
          ),
          (
            rim(-0.005),
            [
              0x650100, 0x7d0401, 0x7c0605, 0x860c06, 0x93130f, 0xc93520, //
              0xe24530, 0xdd3c2e, 0xe74538, 0xea443d, //
            ],
          ),
          (
            crest,
            [
              0x7a0604, 0x900b02, 0x810808, 0x891009, 0xa9241c, 0xdd402c, //
              0xf0543c, 0xef543f, 0xf95e4b, 0xfa6750, //
            ],
          ),
          (
            rim(0.006),
            [
              0x6a0705, 0x950c01, 0x760504, 0x690507, 0x7d090e, 0xb22322, //
              0xdd3c2e, 0xdd3732, 0xe63f3d, 0xee4743, //
            ],
          ),
          (
            shade(0.2),
            [
              0x6a0705, 0x950c01, 0x6f0302, 0x400102, 0x350103, 0x4b010a, //
              0x8e0b19, 0xcf2c2e, 0xdf373b, 0xed4342, //
            ],
          ),
          (
            shade(0.62),
            [
              0x6a0705, 0x900901, 0x640301, 0x4b0001, 0x3f0202, 0x3f0106, //
              0x66020f, 0xb21723, 0xce2430, 0xe7393e, //
            ],
          ),
          (
            fold,
            [
              0x6a0705, 0x8b0701, 0x660303, 0x5d0303, 0x620206, 0x6c0307, //
              0x83050e, 0xa91222, 0xcc2330, 0xe4363d, //
            ],
          ),
          (
            hollow,
            [
              0x210200, 0x2a0201, 0x3b0202, 0x490204, 0x630203, 0x820307, //
              0x940a11, 0xba1b25, 0xd72a33, 0xe73b40, //
            ],
          ),
          (
            _between(fold, high, 0.55),
            [
              0x300302, 0x3c0101, 0x410302, 0x560100, 0x7f0605, 0xa9120a, //
              0xbc1b17, 0xd52a26, 0xeb423d, 0xfa584b, //
            ],
          ),
          (
            above(0.018),
            [
              0x800e04, 0xa31604, 0xb41a03, 0xc42009, 0xd12813, 0xcc2513, //
              0xca2417, 0xe03429, 0xf45042, 0xfc664f, //
            ],
          ),
          (
            above(0.01),
            [
              0xd8350c, 0xec4817, 0xef4e1c, 0xf76627, 0xf8682b, 0xfa6c31, //
              0xee4e24, 0xf55b37, 0xfd6b48, 0xfc8054, //
            ],
          ),
          (
            above(0.004),
            [
              0xf8a93f, 0xfbb547, 0xfab647, 0xfcc14c, 0xfcc44a, 0xfcb645, //
              0xfb983c, 0xf88441, 0xfd8d54, 0xfd905a, //
            ],
          ),
          (
            _off(high, 0.001),
            [
              0xfee56e, 0xfee268, 0xfddf62, 0xfed75c, 0xffca55, 0xfdc04f, //
              0xfdbe4f, 0xfba248, 0xfd9b58, 0xfd9257, //
            ],
          ),
        ],
        melt: true,
      ),
      // The dune, crisp along its top, down to the middle ribbon.
      _sheet(
        _duneXs,
        [
          (
            high,
            [
              0xfde66d, 0xfdda61, 0xfec74e, 0xfebe4f, 0xfeb049, 0xfba648, //
              0xff9e52, 0xfe9c58, 0xff9857, 0xff925a, //
            ],
          ),
          (
            shoulder,
            [
              0xfdcc55, 0xf9bd46, 0xfb8e33, 0xfda241, 0xfca742, 0xfea242, //
              0xfd9147, 0xfd884e, 0xf86849, 0xe6403c, //
            ],
          ),
          (
            valley,
            [
              0xfbbe4d, 0xfdbb48, 0xfd8934, 0xfc9338, 0xfca742, 0xfea040, //
              0xfb723a, 0xe74130, 0xcc262c, 0x910a23, //
            ],
          ),
          (
            _between(high, dune, 0.72),
            [
              0xf9a43d, 0xfdab42, 0xfd8533, 0xfc8030, 0xf9943a, 0xfe9f45, //
              0xf4502e, 0xbb1616, 0x87060f, 0x690313, //
            ],
          ),
          (
            brow,
            [
              0xfd8a32, 0xfb9638, 0xfb7a2d, 0xfd7a31, 0xf9943a, 0xfd9442, //
              0xf04d2a, 0xe3341d, 0xa10d11, 0xa00b18, //
            ],
          ),
          (
            _off(dune, 0.0025),
            [
              0xf6772a, 0xfd6b2d, 0xef5020, 0xf65f29, 0xd83718, 0x9c1205, //
              0x690504, 0x840907, 0x84040b, 0xbc1d1e, //
            ],
          ),
          (
            slope,
            [
              0xf66524, 0xf65f22, 0xdc3715, 0x9f1209, 0x660503, 0x3e0302, //
              0x380303, 0x4c0205, 0x770307, 0xd72f22, //
            ],
          ),
          (
            _between(dune, mid, 0.48),
            [
              0xf7762b, 0xf96c2a, 0xe8421a, 0x950f03, 0x4e0203, 0x360201, //
              0x3e0202, 0x570301, 0xa7150c, 0xcc251e, //
            ],
          ),
          (
            _between(dune, mid, 0.7),
            [
              0xf78b2c, 0xfd9534, 0xf9782c, 0xe53e1a, 0xb21a08, 0x7f0801, //
              0x941202, 0xa81707, 0xc31f0f, 0xf5512e, //
            ],
          ),
          (
            belly,
            [
              0xfa8d2b, 0xfa932e, 0xf9822f, 0xf45c21, 0xef531d, 0xdf3f10, //
              0xc62909, 0xaa1705, 0xda3016, 0xf95a32, //
            ],
          ),
          (
            lip,
            [
              0xfba333, 0xfea339, 0xfb8f2f, 0xfb882c, 0xfc802d, 0xfd812c, //
              0xfb7f28, 0xfe722a, 0xfc5b2a, 0xf5512e, //
            ],
          ),
          (
            _off(mid, -0.001),
            [
              0xfed44d, 0xfdd64f, 0xfbcd4a, 0xfec645, 0xfcb43b, 0xfca632, //
              0xfc9a2f, 0xfd9634, 0xfd8d3b, 0xfe9046, //
            ],
          ),
          (
            _off(mid, 0.004),
            [
              0xfed449, 0xfdd14b, 0xfdc644, 0xfdb93e, 0xfcb23b, 0xfda739, //
              0xfe8f30, 0xfe8636, 0xfe813e, 0xfa8743, //
            ],
          ),
        ],
        space: OMeshColorSpace.linear,
      ),
      // The middle ribbon, the red under it, the two lowest lines of light
      // and the glow that dies away below them.
      _sheet(
        _ribbonXs,
        [
          (
            over(0.003),
            [
              0xfcce46, 0xfed047, 0xfeca46, 0xfaa832, 0xfd8f33, 0xfd9444, //
            ],
          ),
          (
            over(0.0085),
            [
              0xf88a21, 0xfd8425, 0xfc9a2f, 0xfd8f30, 0xfc7734, 0xfb7b42, //
            ],
          ),
          (
            over(0.0165),
            [
              0xe94a11, 0xf66116, 0xf96624, 0xf55726, 0xf75130, 0xf95e42, //
            ],
          ),
          (
            over(0.0225),
            [
              0xd93708, 0xdc350b, 0xe53d16, 0xf14a27, 0xf85132, 0xfd6043, //
            ],
          ),
          (
            red(0.5),
            [
              0xa11502, 0xc82408, 0xe33a14, 0xf34a2b, 0xf95335, 0xfc6b4d, //
            ],
          ),
          (
            under(0.0235),
            [
              0xba2205, 0xd42e06, 0xea4117, 0xf4552d, 0xfc643d, 0xf9694b, //
            ],
          ),
          (
            under(0.0155),
            [
              0xe94d07, 0xe94608, 0xee4d19, 0xf65c2d, 0xfb643d, 0xfa674b, //
            ],
          ),
          (
            under(0.0115),
            [
              0xf56807, 0xfb780d, 0xfe8024, 0xfc8438, 0xfc7c45, 0xfd7d4f, //
            ],
          ),
          (
            under(0.0075),
            [
              0xf9680a, 0xfb770f, 0xfe9125, 0xfd9a3b, 0xfd9a46, 0xfb9a52, //
            ],
          ),
          (
            _off(low, -0.002),
            [
              0xfdc436, 0xfdc036, 0xfec34a, 0xfdd165, 0xfeb961, 0xfdbd67, //
            ],
          ),
          (
            _off(low, 0.0015),
            [
              0xfeca3c, 0xfed446, 0xfcda5f, 0xfbde6f, 0xfdda77, 0xfecf77, //
            ],
          ),
          (
            _off(low, 0.0085),
            [
              0xfaa522, 0xfcb133, 0xfcb748, 0xfbb24f, 0xfba656, 0xf98856, //
            ],
          ),
          (
            _off(last, -0.0105),
            [
              0xfbca44, 0xfed04b, 0xfdc550, 0xfec55f, 0xfeb362, 0xfc805a, //
            ],
          ),
          (
            _off(last, -0.006),
            [
              0xfcd64d, 0xfed853, 0xffd45e, 0xfdcf65, 0xfdba66, 0xfe895d, //
            ],
          ),
          (
            _off(last, -0.002),
            [
              0xfefa7d, 0xfef87a, 0xfef17e, 0xfeef86, 0xfedc7b, 0xfda464, //
            ],
          ),
          (
            _off(last, 0.002),
            [
              0xfff77b, 0xfefa7d, 0xfef788, 0xffef89, 0xfdd275, 0xfdac61, //
            ],
          ),
          (
            _off(last, 0.007),
            [
              0xfeb83a, 0xfec041, 0xfec150, 0xfcb858, 0xff9c5a, 0xfd8158, //
            ],
          ),
          (
            _off(last, 0.0125),
            [
              0xf1590f, 0xf96e1c, 0xfb7c32, 0xfc7f45, 0xfc6b4e, 0xf4504f, //
            ],
          ),
          (
            _off(last, 0.0225),
            [
              0xac1903, 0xca2507, 0xe53a19, 0xf04c33, 0xeb4440, 0xdc2f3f, //
            ],
          ),
          (
            _off(last, 0.033),
            [
              0x690404, 0x920903, 0xc21f0d, 0xe0362c, 0xdd3239, 0xce233d, //
            ],
          ),
          (
            _off(last, 0.046),
            [
              0x410302, 0x5c0000, 0x8e0804, 0xc11d1f, 0xd02a37, 0xc41d39, //
            ],
          ),
          (
            _off(last, 0.07),
            [
              0x280201, 0x380000, 0x5b0101, 0x850713, 0xa00e24, 0xa00f30, //
            ],
          ),
          (
            deep(0.12, 0.12),
            [
              0x210100, 0x340100, 0x510104, 0x690311, 0x7a041d, 0x780522, //
            ],
          ),
          (
            deep(0.266, 0.393),
            [
              0x240100, 0x380100, 0x490101, 0x54020e, 0x5b0218, 0x5c031d, //
            ],
          ),
          (
            deep(0.5, 0.63),
            [
              0x1a0102, 0x230100, 0x2a0001, 0x2b0001, 0x2a0001, 0x280002, //
            ],
          ),
          (
            deep(1, 1),
            [
              0x0a0000, 0x0d0101, 0x130101, 0x130101, 0x130101, 0x140200, //
            ],
          ),
        ],
      ),
      // Fine lines that run along the crest.
      _comb(_crestXs, [
        (crest, 0xff7858, const [-0.0025, -0.01, -0.0134], const [0, 0.1, 0.1]),
        (
          crest,
          0x9c0c18,
          const [-0.0015, -0.0055, -0.0064],
          const [0, 0.12, 0.12],
        ),
        (crest, 0x9c0c18, const [0, -0.0014, -0.0014], const [0, 0, 0]),
      ]),
      // Fine lines that run along the middle and low ribbons.
      _comb(_combXs, [
        (
          mid,
          0xffb040,
          const [-0.0175, -0.016, -0.018, -0.012],
          const [0, 0, 0, 0],
        ),
        (
          mid,
          0xffb040,
          const [-0.013, -0.0122, -0.016, -0.01],
          const [0.14, 0.12, 0.08, 0],
        ),
        (
          mid,
          0xc84a08,
          const [-0.0093, -0.0077, -0.0105, -0.008],
          const [0.16, 0.18, 0.1, 0],
        ),
        (
          mid,
          0xffb040,
          const [-0.0038, -0.0028, -0.006, -0.003],
          const [0, 0, 0.08, 0],
        ),
        (mid, 0xd06808, const [0.0016, 0.0014, 0, 0], const [0.14, 0.06, 0, 0]),
        (
          mid,
          0xffe880,
          const [0.0046, 0.0052, 0.0032, 0.0036],
          const [0.2, 0.08, 0.08, 0.08],
        ),
        (
          mid,
          0xc84a08,
          const [0.0112, 0.0104, 0.0076, 0.0062],
          const [0.2, 0.12, 0.06, 0.05],
        ),
        (
          mid,
          0xffb040,
          const [0.0172, 0.0166, 0.0114, 0.0074],
          const [0.16, 0.16, 0.08, 0],
        ),
        (
          mid,
          0x8c1000,
          const [0.0212, 0.0204, 0.015, 0.0084],
          const [0.1, 0.1, 0.1, 0],
        ),
        (
          red(0.2),
          0xff8a3a,
          const [0, 0, 0, -0.0045],
          const [0.04, 0.06, 0.07, 0],
        ),
        (
          red(0.38),
          0x8c1000,
          const [0, 0, -0.0006, -0.0048],
          const [0.04, 0.07, 0.07, 0],
        ),
        (
          red(0.56),
          0xff8a3a,
          const [0, 0, -0.0014, -0.0052],
          const [0.1, 0.1, 0.09, 0],
        ),
        (
          low,
          0x8c1000,
          const [-0.0268, -0.0256, -0.0236, -0.0194],
          const [0.09, 0.08, 0.06, 0.04],
        ),
        (
          low,
          0xff8a3a,
          const [-0.0235, -0.0225, -0.0205, -0.0167],
          const [0.1, 0.14, 0.36, 0.36],
        ),
        (
          low,
          0xff8a3a,
          const [-0.0205, -0.0192, -0.0178, -0.0142],
          const [0, 0, 0, 0],
        ),
        (
          low,
          0x8c1000,
          const [-0.0172, -0.0148, -0.0128, -0.0114],
          const [0.12, 0.12, 0.04, 0.06],
        ),
        (
          low,
          0xffb040,
          const [-0.0128, -0.0119, -0.0098, -0.0077],
          const [0.16, 0.18, 0.2, 0.12],
        ),
        (
          low,
          0xc84a08,
          const [-0.0106, -0.0105, -0.0084, -0.0062],
          const [0.22, 0.26, 0.06, 0.02],
        ),
        (
          low,
          0xffb040,
          const [-0.009, -0.0088, -0.007, -0.0052],
          const [0.04, 0.18, 0.04, 0],
        ),
        (
          low,
          0xc84a08,
          const [-0.0068, -0.0052, -0.0045, -0.0042],
          const [0.16, 0.26, 0.24, 0.16],
        ),
        (
          low,
          0xffe880,
          const [-0.0015, -0.0004, 0.0002, -0.0004],
          const [0, 0.1, 0.18, 0.18],
        ),
        (
          low,
          0xd06808,
          const [0.0035, 0.003, 0.0028, 0.002],
          const [0.22, 0.16, 0.04, 0],
        ),
        (
          low,
          0xffe880,
          const [0.005, 0.0046, 0.0042, 0.004],
          const [0.04, 0.12, 0.04, 0],
        ),
        (
          low,
          0xd06808,
          const [0.0128, 0.0112, 0.01, 0.0092],
          const [0.2, 0.12, 0.08, 0.06],
        ),
        (
          low,
          0xffe880,
          const [0.019, 0.0163, 0.0168, 0.0175],
          const [0.26, 0.08, 0.06, 0.06],
        ),
        (
          low,
          0xd06808,
          const [0.0215, 0.0212, 0.0215, 0.0222],
          const [0.08, 0.04, 0.04, 0.04],
        ),
        (
          low,
          0xffe880,
          const [0.025, 0.024, 0.0245, 0.025],
          const [0, 0, 0, 0],
        ),
      ]),
      // Broad faint streaks in the glow below.
      _comb(_streakXs, [
        (last, 0xe03048, const [0.075, 0.075, 0.075], const [0, 0, 0]),
        (last, 0xe03048, const [0.098, 0.092, 0.1025], const [0, 0.03, 0.04]),
        (last, 0x200004, const [0.121, 0.112, 0.123], const [0, 0.04, 0.04]),
        (last, 0xe03048, const [0.176, 0.166, 0.184], const [0, 0.04, 0.04]),
        (last, 0x200004, const [0.19, 0.179, 0.195], const [0, 0.04, 0.05]),
        (last, 0xe03048, const [0.215, 0.216, 0.235], const [0, 0.04, 0.04]),
        (last, 0xe03048, const [0.25, 0.25, 0.26], const [0, 0, 0]),
      ]),
    ];
  },
);
