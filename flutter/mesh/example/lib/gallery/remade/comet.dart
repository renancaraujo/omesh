import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const cometGrain = OMeshGrain(
  amount: 0.052,
  scatter: 4,
  shadows: 0.7,
  midtones: 1,
  highlights: 0.45,
);

final GalleryEntry cometEntry = animatedLayers(
  'Comet',
  'One mesh whose rows crowd at the rim of the planet, where the light '
      'wanders, and a thin second mesh for the comets that cross the glow.',
  (t, k) => [_scene(t, k[0], k[1]), _comets(t, k[0], k[2])],
  knobs: const [Knob('Horizon', 0.7), Knob('Rim', 0.5), Knob('Tail', 0.5)],
  aspect: 1232 / 928,
);

/// The moment, in seconds, when every wave is at zero.
const _rest = 3.0;

/// A slow wave between -1 and 1, made of two periods given in seconds.
double _wave(double t, double first, double second) =>
    0.6 * math.sin((t - _rest) * tau / first) +
    0.4 * math.sin((t - _rest) * tau / second);

/// How much brighter or darker than at rest the rim is at [u], from -1 to 1.
/// Two waves run along the rim at their own paces, one against the other.
double _wander(double t, double u) {
  final s = (t - _rest) * tau;
  final at = u * 4.6;
  return 0.3125 * (math.sin(at - s / 17) - math.sin(at - s / 61)) +
      0.1875 * (math.sin(1.7 * at + 1 - s / 29) - math.sin(1.7 * at + 1));
}

/// [color] with its light multiplied by [gain], as far as its brightest
/// channel allows, so the hue holds.
Color _lit(Color color, double gain) {
  final top = math.max(color.r, math.max(color.g, color.b));
  final g = math.min(gain, 1 / top);
  return Color.from(
    alpha: color.a,
    red: color.r * g,
    green: color.g * g,
    blue: color.b * g,
  );
}

/// [color] a little brighter for a positive [light] and a little darker for a
/// negative one. As it darkens its weaker channels fall faster, so the pale
/// yellow goes to gold and the pale blue to a full blue.
Color _breathe(Color color, double light) {
  if (light >= 0) return _lit(color, 1 + light);
  final top = math.max(color.r, math.max(color.g, color.b));
  double sunk(double part) =>
      part * (1 + light) * (1 + 4 * light * (1 - part / top));
  return Color.from(
    alpha: color.a,
    red: sunk(color.r),
    green: sunk(color.g),
    blue: sunk(color.b),
  );
}

/// Where the columns cross the rim, from left to right.
const _us = [-0.01, 0.2, 0.4, 0.5, 0.58, 0.635, 0.688, 0.8, 0.9, 1.01];

/// How far down each row runs, at each column.
final _ys = <List<double>>[
  // The sky: two level rows, then rows that dip with the planet.
  List.filled(_us.length, -0.01),
  List.filled(_us.length, 0.11),
  [0.29, 0.29, 0.29, 0.29, 0.295, 0.3, 0.3, 0.3, 0.3, 0.3],
  [0.36, 0.365, 0.385, 0.395, 0.4, 0.4, 0.4, 0.4, 0.4, 0.4],
  [0.4, 0.41, 0.44, 0.465, 0.48, 0.485, 0.49, 0.485, 0.485, 0.485],
  [0.43, 0.44, 0.475, 0.51, 0.54, 0.572, 0.58, 0.582, 0.582, 0.58],
  [0.45, 0.465, 0.503, 0.54, 0.58, 0.613, 0.65, 0.682, 0.682, 0.68],
  // The pale haze on the rim.
  [0.472, 0.49, 0.531, 0.569, 0.612, 0.647, 0.678, 0.735, 0.76, 0.78],
  // The rim: its gold line, the red under it and the fall into the dark.
  [0.486, 0.504, 0.545, 0.583, 0.626, 0.661, 0.695, 0.775, 0.832, 0.879],
  [0.5, 0.516, 0.557, 0.596, 0.638, 0.673, 0.708, 0.79, 0.854, 0.91],
  [0.52, 0.535, 0.578, 0.615, 0.654, 0.687, 0.719, 0.803, 0.873, 0.938],
  [0.545, 0.56, 0.6, 0.638, 0.675, 0.706, 0.737, 0.821, 0.895, 0.972],
  [0.585, 0.6, 0.642, 0.68, 0.713, 0.741, 0.773, 0.858, 0.93, 1.03],
  // The black of the planet.
  [0.75, 0.77, 0.8, 0.83, 0.86, 0.88, 0.915, 1.02, 1.1, 1.18],
];

/// The color of each vertex, row by row, as red, green and blue.
final _colors = <List<int>>[
  // The sky, blue at the left, with the red light at the right.
  [
    0x1b2f90,
    0x17287d,
    0x171d5c,
    0x151641,
    0x100c2f,
    0x0f092b,
    0x0d0828,
    0x060524,
    0x010417,
    0x000001,
  ],
  [
    0x1740b6,
    0x1739a9,
    0x172884,
    0x151d60,
    0x17123a,
    0x1a0d2e,
    0x190c2a,
    0x110927,
    0x030621,
    0x00000a,
  ],
  [
    0x405bf4,
    0x3e5df6,
    0x2a4ce1,
    0x1a3fba,
    0x1b257c,
    0x201848,
    0x2c1229,
    0x47182a,
    0x261025,
    0x0f0c21,
  ],
  [
    0x4965f7,
    0x567afb,
    0x4c6efc,
    0x2d50e6,
    0x152d85,
    0x191436,
    0x40182a,
    0x78222c,
    0x601e2a,
    0x31172e,
  ],
  [
    0x4d63f0,
    0x6f94fa,
    0x6f98fc,
    0x496efc,
    0x2742b9,
    0x3a1f4c,
    0x963037,
    0xce3b3b,
    0xaf333a,
    0x772d41,
  ],
  [
    0x4e58d9,
    0x8c9ff8,
    0x88acfc,
    0x779ffc,
    0x5a6af1,
    0xac5190,
    0xef5a60,
    0xfe6d59,
    0xe25a5d,
    0xb55379,
  ],
  [
    0x4f4bc2,
    0x9b96e3,
    0xb9c8fd,
    0xacc3fd,
    0xb09df6,
    0xf98a9d,
    0xfdbc90,
    0xf0cabc,
    0xccabca,
    0x928ddf,
  ],
  // The pale haze on the rim.
  [
    0x483a96,
    0xab78b4,
    0xe4d2ee,
    0xe4ddf6,
    0xf4cff0,
    0xfcc4ae,
    0xecd9d2,
    0x98b1f8,
    0x79a1fa,
    0x5c89fb,
  ],
  // The rim: gold, red, two darker reds and the last trace of light.
  [
    0x3c2c73,
    0xae5c80,
    0xeea68f,
    0xf4b492,
    0xf8a88a,
    0xf69e78,
    0xd4aecc,
    0x535fe1,
    0x2a48d4,
    0x2446d0,
  ],
  [
    0x342557,
    0x983e58,
    0xda5b5c,
    0xe8655d,
    0xf05f54,
    0xde594b,
    0xae5c81,
    0x413ea4,
    0x1a2e90,
    0x163090,
  ],
  [
    0x261937,
    0x5c2745,
    0x983545,
    0xa53848,
    0xa7373e,
    0x97383c,
    0x803858,
    0x282455,
    0x141d54,
    0x0c1a4c,
  ],
  [
    0x120b1e,
    0x26132c,
    0x41182e,
    0x451836,
    0x45172e,
    0x401a2f,
    0x381a34,
    0x161428,
    0x0c0f24,
    0x080b20,
  ],
  [
    0x04020d,
    0x090618,
    0x0e061d,
    0x10061d,
    0x0f081d,
    0x0d0a1d,
    0x0c0a18,
    0x06040e,
    0x03030a,
    0x030308,
  ],
  // The black of the planet.
  List.filled(_us.length, 0x000000),
];

/// The colors of [_colors], ready to use.
final List<List<Color>> _paints = [
  for (final row in _colors) [for (final c in row) C(0xff000000 | c)],
];

/// The row of [_ys] that is the gold line, the edge of the planet.
const _edge = 8;

/// Walks from value to value of [ys] as [u] walks along [_us].
double _along(List<double> ys, double u) {
  var i = 0;
  while (i < _us.length - 2 && u > _us[i + 1]) {
    i++;
  }
  return lerpD(ys[i], ys[i + 1], (u - _us[i]) / (_us[i + 1] - _us[i]));
}

/// A point of the sky or the planet: where it is, and how far each thing that
/// moves it carries it.
typedef _Spot = ({
  double x,
  double y,
  double tilt,
  double sway,
  double rise,
  double rim,
  double sink,
});

/// The point at [u] along [row].
_Spot _spot(int row, double u) {
  final y = _along(_ys[row], u);
  // The top of the sky does not sink with the horizon.
  final sink = smooth((y - 0.2) / 0.3);
  if (row > _edge) {
    // Under the gold line, distances from it stretch or shrink with the rim:
    // a tenth as much at the right, and less for the first red row.
    final edge = _along(_ys[_edge], u);
    final share =
        (1 - 0.9 * smooth((u - 0.55) / 0.35)) * (row == _edge + 1 ? 0.6 : 1);
    return (
      x: u,
      y: edge + (y - edge) * (1 - share),
      tilt: 0,
      sway: 0,
      rise: 0,
      rim: (y - edge) * share,
      sink: sink,
    );
  }
  // Around the streak the middle columns bow right, along the border between
  // the blue and the red light, which sways.
  final bow = row < 2 ? 0.0 : bell(u - 0.65, 0.08) * bell(y - 0.41, 0.095);
  return (
    x: u + 0.06 * bow,
    y: y,
    // Above the streak the columns lean left, most at the top of the sky.
    tilt: -math.max(0, u * (1 - u)) * math.max(0, 1 - y / 0.45),
    sway: bow,
    // The red light rises and sinks; the rows at the rim stay.
    rise: row < 2 || row > _edge - 2
        ? 0
        : -bell(u - 0.84, 0.13) * bell(y - 0.43, 0.09),
    rim: 0,
    sink: sink,
  );
}

/// How fast the point at [u] along [row] changes with [u].
_Spot _slope(int row, double u) {
  const d = 0.0005;
  final a = _spot(row, u - d);
  final b = _spot(row, u + d);
  return (
    x: (b.x - a.x) / (2 * d),
    y: (b.y - a.y) / (2 * d),
    tilt: (b.tilt - a.tilt) / (2 * d),
    sway: (b.sway - a.sway) / (2 * d),
    rise: (b.rise - a.rise) / (2 * d),
    rim: (b.rim - a.rim) / (2 * d),
    sink: (b.sink - a.sink) / (2 * d),
  );
}

/// The point of each vertex and the direction of its row there, row by row.
final List<_Spot> _spots = [
  for (var row = 0; row < _ys.length; row++)
    for (final u in _us) _spot(row, u),
];
final List<_Spot> _slopes = [
  for (var row = 0; row < _ys.length; row++)
    for (final u in _us) _slope(row, u),
];

/// How much each column takes part in the red light.
final List<double> _reds = [for (final u in _us) smooth((u - 0.52) / 0.16)];

/// How much of the orange of the rim each column has: the ends have none.
final List<double> _warmths = [
  for (final u in _us) smooth(u / 0.35) * (1 - smooth((u - 0.6) / 0.25)),
];

/// How the light on the rim changes the haze, the gold line, the red and the
/// darker red: the part it loses where it is dimmest, the part it gains where
/// it is brightest, and the color it warms to there with how far it goes.
const _rimLight = <(double, double, Color, double)>[
  (0.03, 0.06, C(0xffffe6dc), 0.35),
  (0.07, 0.14, C(0xffffc887), 0.7),
  (0.13, 0.2, C(0xffff7a48), 0.75),
  (0.12, 0.14, C(0xffc24a38), 0.45),
];

/// How far down the planet and the light on it move for a [horizon].
double _drop(double horizon) => 0.2 * (0.7 - horizon);

/// The sky and the planet at [t] seconds.
///
/// [horizon] raises the planet and the light on it. [rim] spreads the rows
/// under the gold line, least at the right, where the edge is blue. Past its
/// middle it also brightens the two reds below that line.
///
/// The planet holds still. The red light breathes, rises and leans, the blue
/// light breathes less, and the light on the rim wanders along it.
OMeshRect _scene(double t, double horizon, double rim) {
  final spread = rim < 0.5 ? 0.5 + rim : 0.8 + 0.4 * rim;
  final double hot = math.max(0, rim - 0.5);
  final drop = _drop(horizon);
  final rise = 0.022 * _wave(t, 31, 17.7);
  final sway = 0.034 * _wave(t, 27, 14.3);
  final tilt = 0.8 + 0.11 * _wave(t, 41, 25);
  // The light of the sky brightens more than it dims.
  final swell = _wave(t, 23, 37);
  final blue = swell * (0.07 + 0.03 * swell);
  final breath = _wave(t, 19, 11.3);
  final glow = breath * (0.12 + 0.08 * breath);

  final cols = _us.length;
  final rows = _ys.length;
  Offset place(_Spot s) => Offset(
        s.x + tilt * s.tilt + sway * s.sway,
        s.y + rise * s.rise + spread * s.rim + drop * s.sink,
      );
  final points = [for (final spot in _spots) place(spot)];

  final vertices = <OVertex>[];
  final colors = <Color>[];
  final wander = [for (final u in _us) _wander(t, u)];
  for (var row = 0; row < rows; row++) {
    for (var col = 0; col < cols; col++) {
      final i = row * cols + col;
      final p = points[i];
      final along = place(_slopes[i]) / 3;
      final before = col > 0 ? _us[col] - _us[col - 1] : 0.0;
      final after = col < cols - 1 ? _us[col + 1] - _us[col] : 0.0;
      // Columns bend through the rows; the first and last rows end them.
      final up = row > 0 ? points[i - cols] : p;
      final down = row < rows - 1 ? points[i + cols] : p;
      final across = (down - up) / (row > 0 && row < rows - 1 ? 6 : 3);
      vertices.add(
        BezierOVertex(
          p.dx,
          p.dy,
          north: OVertex(p.dx - across.dx, p.dy - across.dy),
          east: OVertex(p.dx + along.dx * after, p.dy + along.dy * after),
          south: OVertex(p.dx + across.dx, p.dy + across.dy),
          west: OVertex(p.dx - along.dx * before, p.dy - along.dy * before),
        ),
      );

      final paint = _paints[row][col];
      final under = row - (_edge - 1);
      if (under >= _rimLight.length) {
        colors.add(paint);
      } else if (under >= 0) {
        final (less, more, warm, share) = _rimLight[under];
        final warmth = _warmths[col];
        final light = wander[col];
        var color = paint;
        if (under > 1) {
          final much = under == 2 ? 1.4 : 0.5;
          color = mix(color, const C(0xfff5583a), much * hot * warmth);
        }
        if (light > 0) color = mix(color, warm, share * light * warmth);
        colors.add(_lit(color, 1 + (light < 0 ? less : more) * light));
      } else {
        final red = _reds[col];
        // The pale foot of the red light breathes less.
        final much = under == -1 ? 0.5 : 1.0;
        colors.add(_breathe(paint, much * glow * red + blue * (1 - red)));
      }
    }
  }
  return OMeshRect(
    width: cols,
    height: rows,
    backgroundColor: black,
    colorSpace: OMeshColorSpace.linear,
    vertices: vertices,
    colors: colors,
  );
}

/// Points along a comet, from its tail to its head: how far behind the tip
/// it is, the height of the haze over it and the opacity of the bright line.
/// The shade under the line is as deep as the haze is high.
const _points = <(double, double, double)>[
  (0.397, 0.022, 0.0),
  (0.25, 0.028, 0.82),
  (0.137, 0.025, 0.95),
  (_neck, _neckHaze, 0.95),
  (0.014, 0.005, 1.0),
  (0.0, 0.005, 0.0),
];

/// Where the head of a comet ends and its tail begins, and the haze there.
const _neck = 0.032;
const _neckHaze = 0.0115;

/// The brightest of [_points].
const _brightest = 4;

/// The rows of a comet, in heights of its haze from the bright line: the top
/// of the haze, its middle, the line, the shade and the foot of the shade.
const _layers = [-1.0, -0.4, 0.0, 0.35, 1.2];

/// The color of the tail at a few places along x.
const _tints = <(double, Color)>[
  (0.10, C(0xffa4b4fc)),
  (0.35, C(0xffa9c4ff)),
  (0.50, C(0xff648cff)),
  (0.58, C(0xff3862f6)),
  (0.66, C(0xff3048c0)),
  (0.72, C(0xff6448aa)),
  (0.765, C(0xffa45eae)),
  (0.797, C(0xffc85078)),
  (0.90, C(0xffe88078)),
  (1.0, C(0xffc07088)),
];

/// The color of the head at a few places along x.
const _headTints = <(double, Color)>[
  (0.40, C(0xffdce8ff)),
  (0.62, C(0xffd6dcff)),
  (0.783, C(0xffecb2e2)),
  (0.90, C(0xffffd0c4)),
  (1.0, C(0xfff4c0cc)),
];

/// The color at [x], blended between [stops].
Color _tint(List<(double, Color)> stops, double x) {
  var next = 1;
  while (next < stops.length - 1 && stops[next].$1 < x) {
    next++;
  }
  final (from, start) = stops[next - 1];
  final (to, end) = stops[next];
  return mix(start, end, (x - from) / (to - from));
}

/// The opacity of the shade under a comet at [x]: strongest over the blue,
/// none over its palest part and over the red light.
double _shade(double x) => x < 0.58
    ? 0.55 * smooth((x - 0.46) / 0.12)
    : 0.55 * (1 - smooth((x - 0.58) / 0.15));

/// Where the tip of the first comet is at rest, where a comet fades in, where
/// the last of it has faded out and how far one follows the other.
const _tip = 0.797;
const _from = 0.22;
const _to = 1.15;
const _apart = 0.74;

/// The height of the path of a comet at [_tip], and how much it climbs over
/// the width of the picture.
const _height = 0.4418;
const _climb = 0.0232;

/// How much of the width of the picture a comet crosses in a second.
const _pace = 0.017;

/// One column of the mesh of the comets: its place, the height of its haze
/// and the colors of its haze, its line and its shade. `under` is how far down
/// the shade is, in heights of the haze.
typedef _Column = ({
  double x,
  double y,
  double over,
  double under,
  Color haze,
  Color line,
  Color shade,
});

/// The columns of the comet number [pass] with its tip at [head], without
/// those past the right edge of the picture. None when it is not seen.
///
/// It fades in over the pale blue with a long soft tail, brightens and draws
/// out as it nears the dark, and fades as its tail follows it out of the
/// picture. Each comet has its own height and length.
List<_Column> _comet(int pass, double head, double t, double tail) {
  if (head <= _from || head >= _to) return const [];
  final seen = smooth((head - _from) / 0.05) *
      (1 - smooth((head - 1.02) / (_to - 1.02)));
  final higher = pass == 0 ? 0.0 : lerpD(-0.004, 0.03, hash(5, pass));
  final longer = pass == 0 ? 1.0 : lerpD(0.85, 1.05, hash(9, pass));

  final drawn = tail < 0.5 ? 0.6 + 0.8 * tail : 0.4 + 1.2 * tail;
  final grown = smooth((head - _from) / (_tip - _from));
  final reach =
      drawn * longer * (1 + 0.1 * _wave(t, 13, 7.9)) * lerpD(0.7, 1, grown);
  final bright = lerpD(0.8, 1, smooth((head - 0.32) / 0.3));
  // Over the pale sky the line fades sooner behind the head.
  final young = 1 - smooth((head - 0.5) / 0.2);
  // The shade lifts and the end of the tail pales as the comet moves on.
  final leaving = smooth((head - 0.8) / 0.12);
  // A comet is slender while it is young, while it leaves and when it is short.
  final girth =
      lerpD(0.75, 1, grown) * lerpD(1, 0.45, smooth((head - 0.9) / 0.25));
  final double fullness = math.min(1, lerpD(0.1, 1, reach));
  // A short tail starts fainter, so it fades in over the dark.
  final double short = math.max(0, 1 - 2 * tail);

  final columns = <_Column>[];
  for (var i = 0; i < _points.length; i++) {
    final (back, haze, line) = _points[i];
    final x = head - (back > _neck ? _neck + (back - _neck) * reach : back);
    // The head is at full light from the start, the tail grows into it.
    final light = i == _brightest ? 1.0 : bright;
    // Over the blue the tail takes on the pale color of the head near it.
    final near = i == _brightest
        ? 1.0
        : 0.8 *
            (1 - smooth(back / lerpD(0.25, 0.12, young))) *
            (1 - smooth((x - 0.5) / 0.25));
    final pale = 0.7 * leaving * (1 - smooth((x - 0.62) / 0.16));
    final color = mix(
      mix(_tint(_tints, x), const C(0xff7f98ff), pale),
      _tint(_headTints, x),
      near * light,
    );
    final ease = seen *
        light *
        (1 - 0.75 * short * smooth((back - 0.08) / 0.22)) *
        (1 - 0.65 * young * smooth(back / 0.25));
    columns.add(
      (
        x: x,
        y: _height + _climb * (_tip - x) - higher,
        over: girth * (back > _neck ? lerpD(_neckHaze, haze, fullness) : haze),
        // Over the pale sky the line melts downward as softly as upward.
        under: lerpD(1, _layers[3], smooth((x - 0.4) / 0.16)),
        haze: fade(color, 0.5 * line * ease),
        line: fade(color, line * ease),
        shade: fade(
          mix(color, const C(0xff0c2a9c), 0.5),
          _shade(x) *
              math.min(1, line / 0.6) *
              (1 - short) *
              (1 - leaving) *
              seen,
        ),
      ),
    );
    if (x > 1.02) break;
  }
  return columns;
}

/// The comets at [t] seconds: one glides to the right along its line, and as
/// its tail leaves the picture the next one fades in at the left. They share
/// one mesh, clear between them. Where no comet has a shade, the row at the
/// foot of the shade is left out.
///
/// They move with the [horizon]; [tail] draws them out to the left, and the
/// head keeps its shape.
OMeshRect _comets(double t, double horizon, double tail) {
  // The pace drifts, always forward.
  final way = _tip - _from + _pace * (t - _rest) + 0.05 * _wave(t, 97, 61);
  final pass = (way / _apart).floor();
  // Each comet but the first is late by its own amount.
  double head(int pass) =>
      _from + way - pass * _apart - (pass == 0 ? 0 : 0.02 * hash(3, pass));

  final columns = [
    ..._comet(pass, head(pass), t, tail),
    ..._comet(pass - 1, head(pass - 1), t, tail),
  ];
  final drop = _drop(horizon);
  final shaded = columns.any((column) => column.shade.a > 0);
  return grid(
    columns.length,
    shaded ? _layers.length : _layers.length - 1,
    straight: true,
    space: OMeshColorSpace.linear,
    at: (col, row) {
      final (:x, :y, :over, :under, haze: _, line: _, shade: _) = columns[col];
      final sunk = y + drop * smooth((y - 0.2) / 0.3);
      return (x, sunk + (row == 3 ? under : _layers[row]) * over);
    },
    color: (col, row) {
      final column = columns[col];
      return switch (row) {
        1 => column.haze,
        2 => column.line,
        3 => column.shade,
        _ => fade(column.line, 0),
      };
    },
  );
}
