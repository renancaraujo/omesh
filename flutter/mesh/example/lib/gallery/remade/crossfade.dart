import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const crossfadeGrain = OMeshGrain(
  amount: 0.07,
  scatter: 3,
  shadows: 0.65,
  midtones: 1,
  highlights: 0.2,
);

/// Where the columns stand; close together around the crossing.
const _xs = [
  -0.03, 0.18, 0.3, 0.4, 0.455, 0.49, //
  0.53, 0.58, 0.63, 0.68, 0.73, 0.78, //
  0.84, 0.89, 1.03, //
];

/// Where the ribbons cross, along x.
const _crossing = 0.5;

/// The row of [_rows] that runs along the ridge of light.
const _ridge = 8;

/// One row of the mesh: a height and a color for each column of [_xs].
class _Row {
  const _Row(this.ys, this.colors, {this.lean = 0});

  /// How far the columns stand to the left of [_xs] on this row, most in the
  /// middle and not at all at the two ends.
  final double lean;

  final List<double> ys;
  final List<int> colors;
}

const _rows = [
  // The top of the blue field, dark at the right.
  _Row(
    [
      -0.04, -0.04, -0.04, -0.04, -0.04, -0.04, //
      -0.04, -0.04, -0.04, -0.04, -0.04, -0.04, //
      -0.04, -0.04, -0.04, //
    ],
    [
      0x4668c8, 0x4665c6, 0x4162c1, 0x4058ba, 0x3e55b7, 0x3d54b6, //
      0x3b52b2, 0x3b4ead, 0x384ca9, 0x3545a1, 0x333e92, 0x313985, //
      0x302d6f, 0x2c275e, 0x1b1a29, //
    ],
    lean: 0.4,
  ),
  // The darkest blue over the glow.
  _Row(
    [
      0.12, 0.13, 0.14, 0.13, 0.12, 0.12, //
      0.11, 0.11, 0.11, 0.11, 0.11, 0.11, //
      0.11, 0.12, 0.12, //
    ],
    [
      0x495ebc, 0x4660be, 0x435ec1, 0x425abd, 0x3f57ba, 0x3d54b7, //
      0x3c51b1, 0x3a4eac, 0x3647a2, 0x344199, 0x313b8a, 0x2f357b, //
      0x2c2a63, 0x272450, 0x1a1825, //
    ],
    lean: 0.28,
  ),
  // The blue glow over the pink.
  _Row(
    [
      0.2, 0.246, 0.261, 0.273, 0.271, 0.266, //
      0.257, 0.255, 0.26, 0.25, 0.24, 0.24, //
      0.24, 0.24, 0.24, //
    ],
    [
      0x555cb7, 0x6476d0, 0x6480da, 0x5a7cd9, 0x507ad6, 0x5176d1, //
      0x456ecd, 0x4167c7, 0x3f59bc, 0x3a4dab, 0x34439a, 0x323a85, //
      0x302e6e, 0x2a2657, 0x1d1b2a, //
    ],
    lean: 0.12,
  ),
  // The heart of the pink on the left, the dark trough on the right.
  _Row([
    0.335, 0.364, 0.376, 0.365, 0.360, 0.358, //
    0.359, 0.364, 0.374, 0.378, 0.379, 0.38, //
    0.387, 0.40, 0.43, //
  ], [
    0x4c4291, 0xa5649c, 0xda7893, 0xd0728f, 0xb9699c, 0x9860a1, //
    0x6156a5, 0x4957b0, 0x3f56b6, 0x3c53b1, 0x394da9, 0x35459a, //
    0x333a84, 0x303376, 0x231f3d, //
  ]),
  // The blue crease on the left, the blue glow on the right.
  _Row([
    0.373, 0.412, 0.431, 0.458, 0.467, 0.462, //
    0.455, 0.456, 0.452, 0.46, 0.482, 0.508, //
    0.54, 0.565, 0.62, //
  ], [
    0x3f429e, 0x9473bf, 0xd2b0dc, 0xe6ccec, 0xe7d2ef, 0xe0cbee, //
    0xd6c4ee, 0xaeb6f0, 0x6c9bee, 0x5388e1, 0x4872cf, 0x3f62c0, //
    0x3d5aba, 0x3d59b9, 0x324090, //
  ]),
  // The heart of the ribbon on the left, the last of the light over the red.
  _Row([
    0.424, 0.429, 0.441, 0.4685, 0.484, 0.504, //
    0.504, 0.5, 0.503, 0.507, 0.525, 0.56, //
    0.60, 0.625, 0.695, //
  ], [
    0x4a2b57, 0xc75c6c, 0xfca0a4, 0xfed8e2, 0xeddef5, 0xf2d2e9, //
    0xebc6e4, 0xd3b4e1, 0xa897d7, 0x707bce, 0x506bc7, 0x4568c6, //
    0x4a83dd, 0x528be3, 0x4b79cf, //
  ]),
  // The lower half of the ribbon, the top of the red wedge.
  _Row([
    0.455, 0.454, 0.458, 0.48, 0.499, 0.513, //
    0.532, 0.539, 0.544, 0.554, 0.582, 0.62, //
    0.652, 0.67, 0.735, //
  ], [
    0x3a2b5d, 0x7e599c, 0xcd91c2, 0xdcc5ed, 0xddc5eb, 0xefadc1, //
    0xfd7260, 0xf86966, 0xd16378, 0x8c62a0, 0x726fbd, 0x7493e3, //
    0x80a7ee, 0x90a8eb, 0x9a9fdb, //
  ]),
  // The blue under the ribbon, the pale light under the wedge.
  _Row([
    0.48, 0.482, 0.488, 0.497, 0.509, 0.519, //
    0.54, 0.566, 0.6, 0.615, 0.641, 0.688, //
    0.699, 0.704, 0.763, //
  ], [
    0x2e2a5e, 0x5067c0, 0x6498e9, 0x78a0ea, 0x9185ca, 0xe06a66, //
    0xfa625a, 0xfc6760, 0xec7577, 0xd093b0, 0xc6abda, 0xc5c8f3, //
    0xc5c0ec, 0xd2c1e3, 0xe5c2d6, //
  ]),
  // The dark under the crossing, the edge of the light.
  _Row([
    0.515, 0.505, 0.507, 0.512, 0.516, 0.524, //
    0.547, 0.584, 0.64, 0.682, 0.718, 0.744, //
    0.749, 0.746, 0.79, //
  ], [
    0x282861, 0x3f5cb7, 0x4677d2, 0x4a65bf, 0x605196, 0xa94e63, //
    0xea5755, 0xfd6c63, 0xfb948a, 0xfbb8ac, 0xfcd4d2, 0xfdd0c8, //
    0xfdcfc5, 0xfecebc, 0xfecfb2, //
  ]),
  // The orange line.
  _Row([
    0.55, 0.54, 0.533, 0.525, 0.524, 0.531, //
    0.554, 0.593, 0.658, 0.706, 0.742, 0.765, //
    0.78, 0.785, 0.827, //
  ], [
    0x2c2863, 0x34439b, 0x394da8, 0x3b4491, 0x493568, 0x7a374e, //
    0xca484d, 0xf4655f, 0xf0726e, 0xfe8c62, 0xff9e5a, 0xffa160, //
    0xffa266, 0xfea568, 0xfd9166, //
  ]),
  // Red under the orange line.
  _Row([
    0.59, 0.575, 0.56, 0.545, 0.536, 0.54, //
    0.566, 0.606, 0.68, 0.729, 0.77, 0.787, //
    0.802, 0.81, 0.862, //
  ], [
    0x262354, 0x2d2b6e, 0x2e357f, 0x343272, 0x3e2951, 0x562a42, //
    0x893442, 0xd75157, 0xde5959, 0xf86354, 0xfc5a4c, 0xfb5a4c, //
    0xfb5e50, 0xfb6052, 0xf2574c, //
  ]),
  // The red glow, falling off.
  _Row([
    0.645, 0.63, 0.62, 0.60, 0.58, 0.57, //
    0.6, 0.665, 0.735, 0.777, 0.808, 0.822, //
    0.837, 0.85, 0.917, //
  ], [
    0x1d1c39, 0x201e42, 0x221f42, 0x2d2142, 0x35223f, 0x422238, //
    0x5a2a38, 0x903845, 0xb23c3b, 0xb43b39, 0x9c3433, 0x983331, //
    0x7a2d2b, 0x762b2a, 0x662626, //
  ]),
  // The last of the glow, in the grain.
  _Row([
    0.715, 0.715, 0.715, 0.71, 0.70, 0.69, //
    0.70, 0.75, 0.79, 0.82, 0.842, 0.858, //
    0.874, 0.892, 0.95, //
  ], [
    0x171621, 0x161520, 0x181419, 0x21171b, 0x2d191f, 0x391b22, //
    0x492026, 0x5c2528, 0x582224, 0x4d1f20, 0x421c1e, 0x38191a, //
    0x33181a, 0x301a1b, 0x3f1a1c, //
  ]),
  // Where the glow is gone.
  _Row([
    0.82, 0.82, 0.82, 0.82, 0.82, 0.82, //
    0.83, 0.85, 0.87, 0.885, 0.895, 0.905, //
    0.92, 0.938, 1.0, //
  ], [
    0x101014, 0x101012, 0x121213, 0x171314, 0x1a1416, 0x1e1417, //
    0x201517, 0x1f1416, 0x211516, 0x1e1316, 0x1e1316, 0x1e1316, //
    0x1e1316, 0x1e1316, 0x251517, //
  ]),
  // The black at the bottom.
  _Row([
    1.04, 1.04, 1.04, 1.04, 1.04, 1.04, //
    1.04, 1.04, 1.04, 1.04, 1.04, 1.04, //
    1.04, 1.04, 1.07, //
  ], [
    0x0f0f0f, 0x0f0f0f, 0x0f0f0f, 0x101010, 0x101010, 0x101010, //
    0x101010, 0x101010, 0x101010, 0x101010, 0x111010, 0x111011, //
    0x131112, 0x151113, 0x1b1316, //
  ]),
];

/// A smooth curve through [ys] at the columns.
double _curve(List<double> ys, double x) {
  var i = 0;
  while (i < _xs.length - 2 && x > _xs[i + 1]) {
    i++;
  }
  double slope(int j) {
    final a = j > 0 ? j - 1 : j;
    final b = j < _xs.length - 1 ? j + 1 : j;
    return (ys[b] - ys[a]) / (_xs[b] - _xs[a]);
  }

  final h = _xs[i + 1] - _xs[i];
  final t = (x - _xs[i]) / h;
  final t2 = t * t;
  final t3 = t2 * t;
  return (2 * t3 - 3 * t2 + 1) * ys[i] +
      (t3 - 2 * t2 + t) * h * slope(i) +
      (3 * t2 - 2 * t3) * ys[i + 1] +
      (t3 - t2) * h * slope(i + 1);
}

final GalleryEntry crossfadeEntry = still(
  'Crossfade',
  'One mesh whose rows follow the ridge of light, bunched where the ribbons '
      'cross and spread out to both sides.',
  (k) {
    final drop = (k[0] - 0.5) * 0.24;
    final arch = (0.5 - k[1]) * 0.24;

    // How far the rows stand from the ridge, as a multiple of [_rows]. The
    // red wedge, around x 0.62, widens the least.
    double spread(double x) => k[2] < 0.5
        ? lerpD(0.4, 1, k[2] * 2)
        : 1 + (k[2] * 2 - 1) * (0.5 - 0.35 * bell(x - 0.62, 0.09));

    double place(List<double> ys, double x) {
      final ridge = _curve(_rows[_ridge].ys, x);
      final d = _curve(ys, x) - ridge;
      final y = ridge + d * lerpD(spread(x), 1, smooth(d.abs() / 0.3));
      // The left ribbon tilts around the crossing. On the right only what is
      // past the red wedge moves.
      final shift = drop * smooth((x - 0.57) / 0.36) -
          arch * smooth((_crossing - x) / 0.45);
      // The first factor fades the shift out towards the top of the picture,
      // the second towards the bottom.
      return y + shift * smooth(y / 0.45) * (1 - smooth((y - 0.72) / 0.32));
    }

    final from = _xs.first;
    final to = _xs.last;
    return surface(
      cols: _xs.length,
      rows: _rows.length,
      us: [for (final x in _xs) (x - from) / (to - from)],
      at: (row, u) {
        final x = lerpD(from, to, u);
        final lean = _rows[row].lean * (x - from) * (to - x);
        return Offset(x - lean, place(_rows[row].ys, x));
      },
      color: (row, col, _) => C(0xff000000 | _rows[row].colors[col]),
      smoothColors: false,
      space: OMeshColorSpace.linear,
    );
  },
  aspect: 1232 / 928,
  knobs: const [Knob('Drop', 0.5), Knob('Arch', 0.5), Knob('Softness', 0.5)],
);
