import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// The grain of every mesh of the example.
const emberSkyGrain = OMeshGrain(
  amount: 0.045,
  scatter: 2.5,
  shadows: 1.35,
  midtones: 0.65,
  highlights: 0,
);

/// The columns, closer together where the horizon falls.
const _xs = [
  0.0, 0.13, 0.27, 0.38, 0.465, 0.53, 0.6, 0.7, 0.8, 0.9, 1.0, //
];

/// The horizon at each column: a rim on the left that falls into a level
/// line on the right.
const _horizon = [
  0.4685, 0.482, 0.504, 0.5345, 0.568, 0.5895, 0.608, 0.627, 0.6365, 0.6405,
  0.6415, //
];

/// The rows above the horizon, top to bottom: the top of the picture, the
/// end of the navy, then the light.
const List<List<double>> _above = [
  [
    _top, _top, _top, _top, _top, _top, _top, _top, _top, _top, _top, //
  ],
  [
    0.1, 0.12, 0.155, 0.17, 0.182, 0.198, 0.218, 0.246, 0.27, 0.289, 0.305, //
  ],
  [
    0.21, 0.228, 0.265, 0.275, 0.282, 0.29, 0.3, 0.318, 0.34, 0.36, 0.38, //
  ],
  [
    0.305, 0.318, 0.338, 0.345, 0.35, 0.357, 0.365, 0.379, 0.395, 0.41,
    0.425, //
  ],
  [
    0.395, 0.4, 0.413, 0.42, 0.426, 0.4325, 0.438, 0.442, 0.445, 0.4535,
    0.462, //
  ],
  [
    0.437, 0.442, 0.455, 0.467, 0.48, 0.4865, 0.49, 0.49, 0.488, 0.4915,
    0.495, //
  ],
  [
    0.452, 0.458, 0.477, 0.498, 0.522, 0.5385, 0.543, 0.538, 0.532, 0.5335,
    0.535, //
  ],
  [
    0.461, 0.472, 0.493, 0.519, 0.547, 0.5665, 0.579, 0.584, 0.585, 0.5885,
    0.592, //
  ],
];

/// The rows under the horizon, as distances from it. The last one is where
/// the light ends.
const _below = [
  [
    0.0115, 0.012, 0.0125, 0.0155, 0.02, 0.021, 0.023, 0.016, 0.0135, 0.0125,
    0.0145, //
  ],
  [
    0.0225, 0.021, 0.022, 0.0295, 0.038, 0.0445, 0.044, 0.035, 0.0305,
    0.0305, 0.0335, //
  ],
  [
    0.0335, 0.03, 0.033, 0.0405, 0.057, 0.067, 0.067, 0.055, 0.0495, 0.0495,
    0.0525, //
  ],
  [
    0.0475, 0.0415, 0.0555, 0.0605, 0.0725, 0.089, 0.092, 0.081, 0.0725, 0.072,
    0.0745, //
  ],
  [
    0.0685, 0.0555, 0.063, 0.0695, 0.094, 0.113, 0.118, 0.108, 0.0995, 0.0985,
    0.1005, //
  ],
  [
    0.0875, 0.078, 0.0785, 0.0835, 0.117, 0.14, 0.145, 0.137, 0.1295, 0.1285,
    0.1305, //
  ],
  [
    0.098, 0.0875, 0.0865, 0.0945, 0.132, 0.1565, 0.1687, 0.166, 0.166, 0.1655,
    0.1645, //
  ],
  [
    0.1085, 0.097, 0.092, 0.1055, 0.146, 0.1735, 0.1925, 0.193, 0.2015, 0.2015,
    0.2005, //
  ],
  [
    0.142, 0.124, 0.115, 0.146, 0.197, 0.2235, 0.23, 0.235, 0.228, 0.2265,
    0.2255, //
  ],
  [
    0.21, 0.2, 0.205, 0.25, 0.29, 0.31, 0.315, 0.3, 0.3, 0.3, 0.305, //
  ],
  [
    0.31, 0.32, 0.335, 0.355, 0.375, 0.38, 0.385, 0.385, 0.385, 0.385, 0.385, //
  ],
];

/// The color of every column on every row, as rgb: the haze and the upper
/// glow, the horizon, then the rim, the lower glow and the black.
///
/// [_isGlass] says which of them are drawn see-through.
const _colors = [
  [
    0x0f1a62, 0x0f1a64, 0x101b67, 0x101b69, 0x111b6b, 0x121b6d, 0x121b70,
    0x131c73, 0x131c75, 0x131d78, 0x131f7b, //
  ],
  [
    0x111961, 0x11195f, 0x0f1a5f, 0x0e1a5d, 0x0f1a5b, 0x10195b, 0x0f1958,
    0x0f1a57, 0x0f1956, 0x101956, 0x0e1754, //
  ],
  [
    0x15268d, 0x162b92, 0x1a319b, 0x1b308a, 0x1b2f85, 0x1b2d7f, 0x182b79,
    0x152a71, 0x142768, 0x13276a, 0x132872, //
  ],
  [
    0x2852e4, 0x2e52df, 0x494ac4, 0x6340a0, 0x67398f, 0x663580, 0x60327c,
    0x4f3178, 0x402e7b, 0x2e3180, 0x223590, //
  ],
  [
    0x4d8ffd, 0x7576f6, 0xb159c8, 0xd05088, 0xd94a65, 0xd74659, 0xcc4051,
    0xa53a61, 0x793673, 0x593988, 0x3f42a8, //
  ],
  [
    0x77acfc, 0xa999fa, 0xde74cd, 0xf87288, 0xfc7162, 0xfa6b5a, 0xf05f58,
    0xd04e68, 0x9e4586, 0x6b4bac, 0x4556cc, //
  ],
  [
    0x9bb1fd, 0xbea6fc, 0xe98bd3, 0xfa939d, 0xf8a595, 0xeda9a4, 0xdb93b7,
    0xba74ca, 0x7e69d6, 0x4d6eeb, 0x356ff6, //
  ],
  [
    0xbca7fa, 0xd7aafd, 0xefa1d5, 0xf8b1b4, 0xebcaba, 0xdad0d8, 0xc3c4f8,
    0x83aefe, 0x5da1fe, 0x4e9cfd, 0x4fa0fe, //
  ],
  [
    0xd0a6dc, 0xe3aee2, 0xf2acc6, 0xf6bdad, 0xe9d4ca, 0xd3ddfb, 0xc6dbfe,
    0xafcffe, 0xa4c9fe, 0x9cc7fe, 0x98c7fe, //
  ],
  [
    0xe79da0, 0xf69a83, 0xfc8f69, 0xfd9266, 0xf5b3b2, 0xe4d0f5, 0xddd1f2,
    0xc6c6f7, 0xa2bdfd, 0x8cbafe, 0x76b3fe, //
  ],
  [
    0xc9729e, 0xe26d81, 0xe55d71, 0xf77085, 0xd992e8, 0xe4a0e8, 0xf3adc0,
    0xe6afb0, 0xbaa0da, 0x8499f2, 0x5e8df6, //
  ],
  [
    0x9259c1, 0xaf53a2, 0xbd5096, 0xdc6bc0, 0x8593fb, 0xcb83e9, 0xf87f9c,
    0xfa8f69, 0xd8838f, 0x9e78c3, 0x736bd2, //
  ],
  [
    0x3556de, 0x5651d1, 0x6061ea, 0x6884fc, 0x4e87fd, 0xaf65dd, 0xec5685,
    0xfe6852, 0xea6759, 0xb95d82, 0x8d5599, //
  ],
  [
    0x2f50df, 0x3a57e6, 0x4266f5, 0x3773f6, 0x2c5eea, 0x844ecc, 0xc74184,
    0xf14751, 0xe94d4a, 0xc0455e, 0x993f6a, //
  ],
  [
    0x2032a6, 0x2943c5, 0x2748c5, 0x2144bc, 0x2346cc, 0x473fbe, 0x843693,
    0xbc3361, 0xcb3754, 0xac355b, 0x8b2f67, //
  ],
  [
    0x17298e, 0x172d97, 0x17329d, 0x17339f, 0x1b38b5, 0x2b36ae, 0x442c91,
    0x742a6d, 0x772a6d, 0x692b71, 0x5d2874, //
  ],
  [
    0x101d70, 0x122178, 0x12237f, 0x122480, 0x142a99, 0x162890, 0x152481,
    0x28277f, 0x262478, 0x222678, 0x202677, //
  ],
  [
    0x0c1448, 0x0b123e, 0x0b1345, 0x0c1450, 0x0b144f, 0x0b1346, 0x0b1243,
    0x0c144d, 0x0d165a, 0x0e1961, 0x0e1c5e, //
  ],
  [
    0x040a14, 0x040914, 0x040816, 0x030814, 0x03070d, 0x03060b, 0x04070b,
    0x03090f, 0x04090f, 0x040a11, 0x040913, //
  ],
  [
    0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, //
  ],
];

/// A smooth curve through the heights [ys] at the columns.
double _through(List<double> ys, double x) {
  final last = _xs.length - 1;
  var i = 0;
  while (i < last - 1 && x > _xs[i + 1]) {
    i++;
  }
  double slope(int j) {
    final a = math.max(j - 1, 0);
    final b = math.min(j + 1, last);
    return (ys[b] - ys[a]) / (_xs[b] - _xs[a]);
  }

  final width = _xs[i + 1] - _xs[i];
  final t = (x - _xs[i]) / width;
  final t2 = t * t;
  final t3 = t2 * t;
  return (2 * t3 - 3 * t2 + 1) * ys[i] +
      (t3 - 2 * t2 + t) * width * slope(i) +
      (3 * t2 - 2 * t3) * ys[i + 1] +
      (t3 - t2) * width * slope(i + 1);
}

/// How the horizon and the light around it are shaped.
class _Shape {
  const _Shape({required this.fall, required this.glow});

  /// How far the horizon drops from left to right; 1 is the drop of
  /// [_horizon].
  final double fall;

  /// How far the light reaches from the horizon; 1 is the reach of [_above]
  /// and [_below].
  final double glow;

  double horizon(double x) {
    const middle = 0.57;
    return middle + (_through(_horizon, x) - middle) * fall;
  }

  /// The height, at [x], of a point that lies at [y] around [_horizon].
  ///
  /// [_top] and [_bottom] stay where they are.
  double place(double x, double y) {
    final line = _through(_horizon, x);
    final edge = y < line ? _top : _bottom;
    final far = (y - line) / (edge - line);
    final reach = far * (1 + (glow - 1) * (1 - far));
    return lerpD(horizon(x), edge, reach);
  }
}

/// Where [_Shape.place] pins the top and the bottom.
const _top = -0.01;
const _bottom = 1.05;

/// The brightest shade of [color], see-through enough to look like [color]
/// over black.
Color _glass(Color color) {
  final most = math.max(color.r, math.max(color.g, color.b));
  if (most == 0) return color.withValues(alpha: 0);
  return Color.from(
    alpha: most,
    red: color.r / most,
    green: color.g / most,
    blue: color.b / most,
  );
}

/// Whether the sheet is see-through at [row] and [col]: the navy at the top,
/// the dark rows at the bottom, and the shade right under the rim.
bool _isGlass(int row, int col) {
  const navyEnds = 2;
  const shadeStarts = 15;
  const darkStarts = 16;
  const rimEnds = 5;
  return row < navyEnds ||
      row >= darkStarts ||
      (row >= shadeStarts && col < rimEnds);
}

/// The black behind everything.
OMeshRect _night() => grid(
      2,
      2,
      at: (c, r) => (c.toDouble(), r.toDouble()),
      color: (c, r) => black,
    );

/// The light, in rows that follow the horizon, between the navy at the top
/// and the black at the bottom.
///
/// Where it is see-through it shows only a part of the grain; the bright rows
/// are solid.
OMeshRect _sheet(_Shape shape) {
  final line = _above.length;
  return surface(
    cols: _xs.length,
    rows: line + 1 + _below.length,
    us: _xs,
    at: (row, x) {
      if (row == line) return Offset(x, shape.horizon(x));
      final y = row < line
          ? _through(_above[row], x)
          : _through(_horizon, x) + _through(_below[row - line - 1], x);
      return Offset(x, shape.place(x, y));
    },
    color: (row, col, _) {
      final color = C(0xff000000 | _colors[row][col]);
      return _isGlass(row, col) ? _glass(color) : color;
    },
  );
}

/// The hair of white light that lies on the horizon and runs to the right
/// edge, inside a thin halo.
///
/// [glint] sets how far it reaches to the left, how bright it is and how wide
/// its halo is.
OMeshRect _line(_Shape shape, double glint) {
  // From a short stub at the right edge to a line that starts in the flare.
  final from = lerpD(0.92, 0.46, glint);
  final along = [0.0, 1.2 * glint * glint, 0.6 + 0.8 * glint];
  const across = [0.0, 0.55, 1.0, 0.4, 0.0];
  const reach = [-0.018, -0.004, 0.0, 0.0025, 0.009];
  // The halo is as wide as [reach] at a glint of 0.5.
  final halo = 0.45 + 0.55 * math.pow(2 * glint, 2.3);
  return surface(
    cols: along.length,
    rows: across.length,
    smoothColors: false,
    at: (row, u) {
      final x = lerpD(from, 1.02, u);
      return Offset(x, shape.horizon(x) + 0.0005 + reach[row] * halo);
    },
    color: (row, col, _) => fade(const C(0xfff2f6ff), across[row] * along[col]),
  );
}

final GalleryEntry emberSkyEntry = stillLayers(
  'Ember Sky',
  'One sheet over black, whose rows bunch up along a falling horizon, with '
      'a hair of white light laid on its right end.',
  (k) {
    final shape = _Shape(
      fall: lerpD(0.1, 1.9, k[0]),
      glow: lerpD(0.4, 1.6, k[1]),
    );
    return [_night(), _sheet(shape), _line(shape, k[2])];
  },
  knobs: const [Knob('Fall', 0.5), Knob('Glow', 0.5), Knob('Glint', 0.5)],
  aspect: 1232 / 928,
);
