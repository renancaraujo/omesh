import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// Fine film grain, even from the blue up to the pink.
const pillarsGrain = OMeshGrain(
  amount: 0.022,
  scatter: 1,
  shadows: 0.3,
  midtones: 1,
  highlights: 0.9,
);

final GalleryEntry pillarsEntry = still(
  'Pillars',
  'One mesh of upright strands, each with its own heights for where its '
      'light starts, peaks and dies.',
  _build,
  knobs: const [Knob('Reach', 0.5), Knob('Ember', 0.5)],
  aspect: 1232 / 928,
);

/// A point of a strand and its color.
typedef _Knot = (double x, double y, Color color);

/// The knot that stays in place while Reach moves the ones above it.
const _anchor = 4;

/// The strands, left to right, each from the top of the picture down.
const List<List<_Knot>> _strands = [
  [
    (-0.01, -0.01, C(0xff010206)),
    (-0.01, 0.22, C(0xff00040d)),
    (-0.01, 0.42, C(0xff030a1e)),
    (-0.01, 0.53, C(0xff04173b)),
    (-0.01, 0.62, C(0xff042155)),
    (-0.01, 0.69, C(0xff04255c)),
    (-0.01, 0.75, C(0xff032154)),
    (-0.01, 0.81, C(0xff041b3f)),
    (-0.01, 0.89, C(0xff031023)),
    (-0.01, 1.01, C(0xff020612)),
  ],
  [
    (0.08, -0.01, C(0xff010206)),
    (0.08, 0.2, C(0xff010511)),
    (0.08, 0.38, C(0xff040c26)),
    (0.08, 0.5, C(0xff031d4b)),
    (0.08, 0.6, C(0xff072f75)),
    (0.08, 0.67, C(0xff12388a)),
    (0.08, 0.74, C(0xff193680)),
    (0.08, 0.8, C(0xff112c64)),
    (0.08, 0.88, C(0xff042046)),
    (0.08, 1.01, C(0xff020f24)),
  ],
  [
    (0.155, -0.01, C(0xff00030a)),
    (0.155, 0.16, C(0xff020512)),
    (0.155, 0.335, C(0xff030e2a)),
    (0.155, 0.47, C(0xff052156)),
    (0.155, 0.575, C(0xff0d3483)),
    (0.155, 0.65, C(0xff1f419a)),
    (0.155, 0.72, C(0xff2a3f93)),
    (0.155, 0.79, C(0xff28326d)),
    (0.155, 0.87, C(0xff12224e)),
    (0.155, 1.01, C(0xff03132d)),
  ],
  [
    (0.205, -0.01, C(0xff00040e)),
    (0.205, 0.125, C(0xff040517)),
    (0.205, 0.295, C(0xff04173e)),
    (0.205, 0.44, C(0xff092f7a)),
    (0.205, 0.56, C(0xff2346aa)),
    (0.205, 0.64, C(0xff424eb5)),
    (0.205, 0.72, C(0xff66499e)),
    (0.205, 0.79, C(0xff5c3a6c)),
    (0.205, 0.895, C(0xff181d40)),
    (0.205, 1.01, C(0xff020e23)),
  ],
  [
    (0.238, -0.01, C(0xff01050f)),
    (0.238, 0.095, C(0xff040519)),
    (0.238, 0.265, C(0xff031a49)),
    (0.238, 0.415, C(0xff113d98)),
    (0.238, 0.555, C(0xff3766d7)),
    (0.238, 0.64, C(0xff6072e0)),
    (0.238, 0.72, C(0xff8c56a9)),
    (0.238, 0.79, C(0xff6f3c61)),
    (0.238, 0.895, C(0xff191b38)),
    (0.238, 1.01, C(0xff020d1a)),
  ],
  [
    (0.271, -0.01, C(0xff01050f)),
    (0.271, 0.085, C(0xff05061a)),
    (0.271, 0.24, C(0xff021746)),
    (0.271, 0.4, C(0xff1644aa)),
    (0.271, 0.56, C(0xff468df4)),
    (0.271, 0.645, C(0xff6898f6)),
    (0.271, 0.715, C(0xff6c5cb9)),
    (0.271, 0.785, C(0xff58355c)),
    (0.271, 0.895, C(0xff11162a)),
    (0.271, 1.01, C(0xff020914)),
  ],
  [
    (0.325, -0.01, C(0xff00040c)),
    (0.3232, 0.13, C(0xff030512)),
    (0.3139, 0.285, C(0xff041331)),
    (0.3055, 0.425, C(0xff0b327c)),
    (0.3091, 0.56, C(0xff2c53bd)),
    (0.3131, 0.645, C(0xff4064cd)),
    (0.3161, 0.71, C(0xff37428d)),
    (0.318, 0.78, C(0xff252549)),
    (0.318, 0.895, C(0xff0c0f1c)),
    (0.318, 1.01, C(0xff01070d)),
  ],
  [
    (0.355, -0.01, C(0xff01030a)),
    (0.355, 0.2, C(0xff030512)),
    (0.355, 0.36, C(0xff02112c)),
    (0.355, 0.47, C(0xff072451)),
    (0.355, 0.57, C(0xff223982)),
    (0.355, 0.645, C(0xff3c469d)),
    (0.355, 0.71, C(0xff3c366a)),
    (0.355, 0.78, C(0xff282137)),
    (0.355, 0.895, C(0xff110f13)),
    (0.355, 1.01, C(0xff02080a)),
  ],
  [
    (0.41, -0.01, C(0xff010308)),
    (0.41, 0.2, C(0xff010511)),
    (0.41, 0.38, C(0xff031021)),
    (0.41, 0.49, C(0xff0b1f41)),
    (0.41, 0.57, C(0xff272c5b)),
    (0.41, 0.645, C(0xff523769)),
    (0.41, 0.71, C(0xff663450)),
    (0.41, 0.78, C(0xff65242b)),
    (0.41, 0.87, C(0xff4f1716)),
    (0.41, 1.01, C(0xff1c0d06)),
  ],
  [
    (0.455, -0.01, C(0xff010208)),
    (0.455, 0.18, C(0xff030513)),
    (0.455, 0.35, C(0xff031129)),
    (0.455, 0.46, C(0xff0d2145)),
    (0.455, 0.555, C(0xff382f55)),
    (0.455, 0.64, C(0xff793b59)),
    (0.455, 0.71, C(0xffb23d4b)),
    (0.455, 0.785, C(0xffc63b31)),
    (0.455, 0.885, C(0xff8b2219)),
    (0.455, 1.01, C(0xff2f0d08)),
  ],
  [
    (0.49, -0.01, C(0xff00040d)),
    (0.49, 0.15, C(0xff030617)),
    (0.49, 0.31, C(0xff04173c)),
    (0.49, 0.44, C(0xff152f6e)),
    (0.49, 0.545, C(0xff4f428f)),
    (0.49, 0.65, C(0xffb75a95)),
    (0.49, 0.73, C(0xffef6967)),
    (0.49, 0.8, C(0xffee5d41)),
    (0.49, 0.885, C(0xffb52e22)),
    (0.49, 1.01, C(0xff3d0f0c)),
  ],
  [
    (0.521, -0.01, C(0xff00030f)),
    (0.521, 0.09, C(0xff030418)),
    (0.5214, 0.24, C(0xff051b47)),
    (0.5219, 0.405, C(0xff1d46ab)),
    (0.5217, 0.535, C(0xff576ee4)),
    (0.5213, 0.67, C(0xffd196ee)),
    (0.521, 0.74, C(0xfff9a4c5)),
    (0.521, 0.805, C(0xfff9895b)),
    (0.521, 0.885, C(0xffc43728)),
    (0.521, 1.01, C(0xff41100e)),
  ],
  [
    (0.536, -0.01, C(0xff010511)),
    (0.536, 0.06, C(0xff030417)),
    (0.5354, 0.21, C(0xff041946)),
    (0.5344, 0.385, C(0xff2557c7)),
    (0.5345, 0.53, C(0xff6998ff)),
    (0.5355, 0.675, C(0xffd4abfb)),
    (0.536, 0.75, C(0xfff6afd8)),
    (0.536, 0.805, C(0xfffa9464)),
    (0.536, 0.885, C(0xffc8382a)),
    (0.536, 1.01, C(0xff421110)),
  ],
  [
    (0.546, -0.01, C(0xff010311)),
    (0.546, 0.065, C(0xff030417)),
    (0.546, 0.215, C(0xff041b49)),
    (0.546, 0.39, C(0xff204eb8)),
    (0.546, 0.53, C(0xff607eed)),
    (0.546, 0.675, C(0xffd2a9f9)),
    (0.546, 0.75, C(0xfff9afda)),
    (0.546, 0.805, C(0xfff99567)),
    (0.5443, 0.885, C(0xffc4372a)),
    (0.54, 1.01, C(0xff421010)),
  ],
  [
    (0.572, -0.01, C(0xff000410)),
    (0.572, 0.115, C(0xff06071b)),
    (0.572, 0.275, C(0xff041e4c)),
    (0.572, 0.415, C(0xff1b3f98)),
    (0.572, 0.535, C(0xff5958cb)),
    (0.572, 0.67, C(0xffd090f2)),
    (0.572, 0.74, C(0xfff5a3d4)),
    (0.5719, 0.805, C(0xfff98a6a)),
    (0.5681, 0.885, C(0xffb7342c)),
    (0.558, 1.01, C(0xff3f1211)),
  ],
  [
    (0.61, -0.01, C(0xff00030b)),
    (0.61, 0.17, C(0xff020716)),
    (0.61, 0.33, C(0xff041836)),
    (0.61, 0.44, C(0xff132c5b)),
    (0.61, 0.54, C(0xff4c407d)),
    (0.61, 0.655, C(0xffbe68b8)),
    (0.61, 0.735, C(0xfff089b5)),
    (0.61, 0.8, C(0xffef6a62)),
    (0.6038, 0.885, C(0xff912c31)),
    (0.588, 1.01, C(0xff330f1d)),
  ],
  [
    (0.628, -0.01, C(0xff030309)),
    (0.628, 0.19, C(0xff040615)),
    (0.628, 0.35, C(0xff021936)),
    (0.628, 0.45, C(0xff132c59)),
    (0.628, 0.545, C(0xff4d3e7a)),
    (0.628, 0.65, C(0xffb863a4)),
    (0.628, 0.73, C(0xffeb81a7)),
    (0.628, 0.8, C(0xffe76056)),
    (0.6207, 0.885, C(0xff832735)),
    (0.602, 1.01, C(0xff2f0e21)),
  ],
  [
    (0.6335, -0.01, C(0xff020408)),
    (0.6335, 0.195, C(0xff040615)),
    (0.6335, 0.355, C(0xff031936)),
    (0.6335, 0.455, C(0xff162d5f)),
    (0.6335, 0.545, C(0xff4b4185)),
    (0.6335, 0.65, C(0xffb666b4)),
    (0.6335, 0.73, C(0xffe97fa5)),
    (0.6335, 0.8, C(0xffe65e56)),
    (0.6256, 0.885, C(0xff7e2837)),
    (0.6055, 1.01, C(0xff2e0e23)),
  ],
  [
    (0.6395, -0.01, C(0xff010308)),
    (0.6395, 0.195, C(0xff030714)),
    (0.6395, 0.355, C(0xff031837)),
    (0.6395, 0.455, C(0xff142d60)),
    (0.6395, 0.55, C(0xff4f4286)),
    (0.6395, 0.65, C(0xffb566b3)),
    (0.6395, 0.725, C(0xffe57da7)),
    (0.6395, 0.795, C(0xffe55d56)),
    (0.631, 0.885, C(0xff7a2738)),
    (0.6095, 1.01, C(0xff2d0d26)),
  ],
  [
    (0.648, -0.01, C(0xff020408)),
    (0.6481, 0.2, C(0xff040616)),
    (0.6484, 0.36, C(0xff031b3c)),
    (0.6483, 0.46, C(0xff163067)),
    (0.6467, 0.55, C(0xff4e479a)),
    (0.6448, 0.65, C(0xffb069bc)),
    (0.6435, 0.725, C(0xffe57aa2)),
    (0.643, 0.795, C(0xffe25b52)),
    (0.6345, 0.885, C(0xff742635)),
    (0.613, 1.01, C(0xff2b0d26)),
  ],
  [
    (0.664, -0.01, C(0xff020409)),
    (0.664, 0.2, C(0xff050618)),
    (0.664, 0.355, C(0xff021c3f)),
    (0.664, 0.46, C(0xff16316a)),
    (0.6637, 0.55, C(0xff4c438b)),
    (0.6633, 0.65, C(0xffaa5a98)),
    (0.6631, 0.72, C(0xffda6880)),
    (0.663, 0.79, C(0xffd5514c)),
    (0.6545, 0.885, C(0xff622028)),
    (0.633, 1.01, C(0xff1e0d1c)),
  ],
  [
    (0.685, -0.01, C(0xff00040d)),
    (0.685, 0.15, C(0xff040516)),
    (0.685, 0.3, C(0xff051c42)),
    (0.685, 0.435, C(0xff153c91)),
    (0.6855, 0.54, C(0xff3f5bc9)),
    (0.686, 0.645, C(0xff8b7be3)),
    (0.6864, 0.72, C(0xffbf7bc5)),
    (0.6865, 0.785, C(0xffc25359)),
    (0.678, 0.885, C(0xff4b1c21)),
    (0.6565, 1.01, C(0xff140b0f)),
  ],
  [
    (0.695, -0.01, C(0xff00040d)),
    (0.695, 0.11, C(0xff030514)),
    (0.6952, 0.26, C(0xff041436)),
    (0.6955, 0.415, C(0xff1745a3)),
    (0.6973, 0.535, C(0xff427bec)),
    (0.6996, 0.64, C(0xff809dfb)),
    (0.7012, 0.715, C(0xffaa85e1)),
    (0.702, 0.788, C(0xffa64a56)),
    (0.694, 0.882, C(0xff3d171c)),
    (0.672, 1.01, C(0xff0e0b0b)),
  ],
  [
    (0.707, -0.01, C(0xff00040d)),
    (0.707, 0.105, C(0xff030514)),
    (0.7068, 0.255, C(0xff031334)),
    (0.7066, 0.41, C(0xff173f9c)),
    (0.7103, 0.535, C(0xff427ae8)),
    (0.715, 0.64, C(0xff7599f5)),
    (0.7184, 0.715, C(0xff907bdc)),
    (0.72, 0.782, C(0xff783d58)),
    (0.7133, 0.876, C(0xff2d1117)),
    (0.692, 1.01, C(0xff0a0909)),
  ],
  [
    (0.75, -0.01, C(0xff010208)),
    (0.75, 0.14, C(0xff030514)),
    (0.75, 0.295, C(0xff06193b)),
    (0.75, 0.435, C(0xff144099)),
    (0.75, 0.555, C(0xff3c75e2)),
    (0.75, 0.65, C(0xff5f9cf7)),
    (0.75, 0.715, C(0xff6374d6)),
    (0.75, 0.785, C(0xff393553)),
    (0.7463, 0.868, C(0xff150f14)),
    (0.732, 1.01, C(0xff01070a)),
  ],
  [
    (0.8, -0.01, C(0xff010206)),
    (0.8, 0.19, C(0xff030612)),
    (0.8, 0.35, C(0xff03173a)),
    (0.8, 0.475, C(0xff113a8d)),
    (0.8, 0.58, C(0xff3165d0)),
    (0.8, 0.66, C(0xff4284e4)),
    (0.8, 0.72, C(0xff325db7)),
    (0.8, 0.785, C(0xff0e2b50)),
    (0.8, 0.87, C(0xff020a14)),
    (0.8, 1.01, C(0xff000307)),
  ],
  [
    (0.866, -0.01, C(0xff010206)),
    (0.866, 0.235, C(0xff030512)),
    (0.866, 0.385, C(0xff051432)),
    (0.8657, 0.49, C(0xff072d6b)),
    (0.8651, 0.58, C(0xff2147a7)),
    (0.8646, 0.665, C(0xff2f5ec6)),
    (0.8641, 0.735, C(0xff1c3f85)),
    (0.864, 0.8, C(0xff00203c)),
    (0.864, 0.87, C(0xff020a14)),
    (0.864, 1.01, C(0xff020408)),
  ],
  [
    (0.895, -0.01, C(0xff010206)),
    (0.895, 0.22, C(0xff010410)),
    (0.895, 0.365, C(0xff041029)),
    (0.8952, 0.48, C(0xff062b6a)),
    (0.8959, 0.58, C(0xff2151b8)),
    (0.8964, 0.665, C(0xff3772dd)),
    (0.8969, 0.735, C(0xff2f51ad)),
    (0.897, 0.8, C(0xff0b2b53)),
    (0.897, 0.87, C(0xff020d19)),
    (0.897, 1.01, C(0xff010207)),
  ],
  [
    (0.935, -0.01, C(0xff010206)),
    (0.935, 0.265, C(0xff020410)),
    (0.935, 0.395, C(0xff050d1f)),
    (0.935, 0.5, C(0xff04224f)),
    (0.935, 0.595, C(0xff1442a0)),
    (0.935, 0.67, C(0xff265ac1)),
    (0.935, 0.735, C(0xff1a4699)),
    (0.935, 0.8, C(0xff032448)),
    (0.935, 0.87, C(0xff020a15)),
    (0.935, 1.01, C(0xff010206)),
  ],
  [
    (1.01, -0.01, C(0xff030408)),
    (1.01, 0.3, C(0xff000209)),
    (1.01, 0.44, C(0xff030919)),
    (1.01, 0.53, C(0xff031b3d)),
    (1.01, 0.61, C(0xff093276)),
    (1.01, 0.68, C(0xff144196)),
    (1.01, 0.74, C(0xff083472)),
    (1.01, 0.8, C(0xff021a33)),
    (1.01, 0.87, C(0xff010611)),
    (1.01, 1.01, C(0xff010206)),
  ],
];

/// The color with its warm light taken out: the blue of the pillars, which
/// dies away as the red in it grows.
Color _cold(Color c) {
  final blue = c.b * (1 - c.r * c.r);
  return Color.from(
    alpha: 1,
    red: math.min(c.r, 0.27 * blue),
    green: math.min(c.g, 0.56 * blue),
    blue: blue,
  );
}

/// The color with [heat] times its warm light. Green and blue follow the
/// square of the heat, so a weak glow is red and a strong one turns orange.
Color _warm(Color c, double heat) {
  final cold = _cold(c);
  double add(double from, double to, double amount) =>
      (from + (to - from) * amount).clamp(0.0, 1.0);
  return Color.from(
    alpha: 1,
    red: add(cold.r, c.r, heat),
    green: add(cold.g, c.g, heat * heat),
    blue: add(cold.b, c.b, math.min(1, heat * heat)),
  );
}

OMeshRect _build(List<double> k) {
  // How far the light reaches up from the anchor.
  final reach =
      k[0] < 0.5 ? lerpD(0.78, 1, k[0] * 2) : lerpD(1, 1.6, k[0] * 2 - 1);
  // How much of the warm light there is.
  final heat =
      k[1] < 0.5 ? lerpD(0.6, 1, k[1] * 2) : lerpD(1, 1.13, k[1] * 2 - 1);

  final cols = _strands.length;
  final rows = _strands.first.length;

  Offset at(int c, int r) {
    final (x, y, _) = _strands[c][r];
    if (r >= _anchor) return Offset(x, y);
    final base = _strands[c][_anchor].$2;
    double lift(double y) => base - (base - y) * reach;
    if (r > 0) return Offset(x, lift(y));
    // The top row stays above the picture and above the row under it.
    return Offset(x, math.min(-0.01, lift(_strands[c][1].$2) - 0.05));
  }

  return OMeshRect(
    width: cols,
    height: rows,
    backgroundColor: black,
    colorSpace: OMeshColorSpace.linear,
    vertices: [
      for (var r = 0; r < rows; r++)
        for (var c = 0; c < cols; c++)
          () {
            final p = at(c, r);
            final left = at(c > 0 ? c - 1 : c, r);
            final right = at(c < cols - 1 ? c + 1 : c, r);
            final above = at(c, r > 0 ? r - 1 : r);
            final below = at(c, r < rows - 1 ? r + 1 : r);
            // Rows and strands run through each vertex along the line
            // between its two neighbors, so they bend without corners.
            final slope = (right.dy - left.dy) / (right.dx - left.dx);
            final slant = (below.dx - above.dx) / (below.dy - above.dy);

            OVertex across(Offset to) {
              final d = (to.dx - p.dx) / 3;
              return OVertex(p.dx + d, p.dy + d * slope);
            }

            OVertex down(Offset to) {
              final d = (to.dy - p.dy) / 3;
              return OVertex(p.dx + d * slant, p.dy + d);
            }

            return BezierOVertex(
              p.dx,
              p.dy,
              north: r > 0 ? down(above) : null,
              east: c < cols - 1 ? across(right) : null,
              south: r < rows - 1 ? down(below) : null,
              west: c > 0 ? across(left) : null,
            );
          }(),
    ],
    colors: [
      for (var r = 0; r < rows; r++)
        for (var c = 0; c < cols; c++) _warm(_strands[c][r].$3, heat),
    ],
  );
}
