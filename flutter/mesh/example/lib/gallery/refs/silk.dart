import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';

const double _aspect = 9 / 16;

const _void = C(0xff030209);
const _navy = C(0xff070a2c);
const _indigo = C(0xff1c0e70);
const _violet = C(0xff5814d0);
const _purple = C(0xff3c10a0);
const _grape = C(0xff4a16b8);
const _iris = C(0xff3a2ee0);
const _lavender = C(0xff7a62f0);
const _magenta = C(0xff9c1aa0);
const _rouge = C(0xffe23a72);
const _salmon = C(0xffff6f78);
const _peach = C(0xffffb08e);
const _hot = C(0xffffd0b4);
const _deepBlue = C(0xff1a1f9a);
const _blue = C(0xff2f4cff);
const _sky = C(0xff5a8cff);
const _periwinkle = C(0xff7e8cff);
const _ice = C(0xffb8d4ff);
const _ink = C(0xff0a0c34);

/// The heights where the columns of the cloth meet their rows. The base
/// mesh takes its colors exactly at these heights.
const _ys = [-0.05, 0.18, 0.4, 0.6, 0.8, 1.05];

/// The color given for the row of [_ys] at [y].
Color _at(List<Color> byRow, double y) {
  var i = 0;
  for (var r = 1; r < _ys.length; r++) {
    if ((_ys[r] - y).abs() < (_ys[i] - y).abs()) i = r;
  }
  return byRow[i];
}

/// A smooth curve through [keys], spaced evenly as [t] goes from 0 to 1.
double _spline(List<double> keys, double t) {
  final n = keys.length - 1;
  final x = t.clamp(0.0, 1.0) * n;
  final i = math.min(x.floor(), n - 1);
  final f = x - i;
  double k(int j) => keys[j.clamp(0, n)];
  final p0 = k(i - 1);
  final p1 = k(i);
  final p2 = k(i + 1);
  final p3 = k(i + 2);
  return p1 +
      0.5 * f * (p2 - p0) +
      f * f * (p0 - 2.5 * p1 + 2 * p2 - 0.5 * p3) +
      0.5 * f * f * f * (3 * p1 - p0 - 3 * p2 + p3);
}

final GalleryEntry silkEntry = stillLayers(
  'Sheen',
  'Folds of satin as columns down the picture, each highlight soft on one '
      'side and sharp on the other. The rows of the warm fold follow its '
      'edge, close together at the shoulder; those of the bottom fold follow '
      'one curve.',
  (k) {
    final swell = k[0];
    // How high the bottom fold comes up: the height of its flat run.
    final level = lerpD(0.88, 0.7, k[1]);

    // The left fold and the blue fold beside it: columns down the picture.
    double spine(double y) =>
        0.31 - 0.04 * y - 0.345 * math.pow(math.max(y, 0), 2.5);
    double soft(double y) => lerpD(0.16, 0.04, smooth(y / 0.7));
    double sharp(double y) => lerpD(0.08, 0.008, smooth(y / 0.55));
    double face(double y) =>
        0.4 +
        0.03 * (1 - smooth(y / 0.4)) +
        0.08 * math.sin(math.pi * 0.9 * y.clamp(0, 1)) -
        0.07 * y * y;
    double ridge(double y) => face(y) + 0.06;
    double hollow(double y) => ridge(y) + 0.035;
    double channel(double y) => ridge(y) + 0.075;

    Edge e(double Function(double y) x, List<Color> byRow) =>
        Edge(x, (y) => _at(byRow, y));

    final base = vbands(
      [
        e(
          (y) => spine(y) - 0.45,
          [_void, _void, _void, _indigo, _violet, _lavender],
        ),
        e(
          (y) => spine(y) - soft(y) - 0.12,
          [_void, _void, _navy, _indigo, _violet, _lavender],
        ),
        e(
          (y) => spine(y) - soft(y),
          [_indigo, _magenta, _magenta, _violet, _lavender, _lavender],
        ),
        e(spine, [_rouge, _salmon, _hot, _peach, _periwinkle, _periwinkle]),
        e(
          (y) => spine(y) + sharp(y),
          [_violet, _violet, _blue, _blue, _sky, _periwinkle],
        ),
        e(face, [_navy, _deepBlue, _deepBlue, _deepBlue, _iris, _purple]),
        e(ridge, [_void, _navy, _indigo, _indigo, _purple, _purple]),
        // A thin dark crease between the blue fold and the violet one.
        e(hollow, [_void, _void, _navy, _navy, _indigo, _indigo]),
        e(channel, [_void, _void, _navy, _grape, _violet, _purple]),
        e((_) => 1.1, [_void, _void, _void, _indigo, _purple, _ink]),
      ],
      ys: _ys,
      bg: _void,
    );

    // The warm fold: rows that follow its edge, from just outside it in
    // towards a line off the right side of the picture. The first rows lie
    // close together, so the light stops short at the shoulder. Swell moves
    // the shoulder in and out; the lower end of the edge runs along the
    // crease above the bottom fold, so it rises with the fold instead.
    final shift = lerpD(0.1, -0.08, swell);
    const edgeKeys = [
      Offset(1.15, 0.13),
      Offset(1.06, 0.195),
      Offset(0.97, 0.26),
      Offset(0.89, 0.325),
      Offset(0.825, 0.39),
      Offset(0.78, 0.455),
      Offset(0.75, 0.525),
      Offset(0.73, 0.595),
      Offset(0.705, 0.66),
      Offset(0.66, 0.715),
      Offset(0.6, 0.755),
      Offset(0.53, 0.79),
      Offset(0.47, 0.835),
      Offset(0.415, 0.885),
      Offset(0.36, 0.95),
      Offset(0.31, 1.03),
      Offset(0.265, 1.11),
      Offset(0.22, 1.19),
    ];
    // Positions along the edge, counted in keys.
    double key(double u) => u * (edgeKeys.length - 1);
    // 1 along the shoulder and above it, 0 along the lower end.
    double upper(double u) => 1 - smooth((key(u) - 6) / 5.25);
    Offset edge(double u) => Offset(
          _spline([for (final p in edgeKeys) p.dx], u) + shift * upper(u),
          _spline([for (final p in edgeKeys) p.dy], u) +
              (level - 0.8) * (1 - upper(u)),
        );
    Offset far(double u) => Offset(1.35, 0.05 + 0.07 * key(u));
    // How far in each row lies. The first rows are measured from the edge
    // and spread as the fold comes down, so the edge softens; the rest are
    // fractions of the way to the far line.
    double softness(double u) => lerpD(1, 3, smooth((key(u) - 6) / 3.75));
    const warmRows = 7;
    Offset warmAt(int row, double u) {
      final a = edge(u);
      final b = far(u);
      final l = (b - a).distance;
      // The near rows never take more than a third of the way, so the
      // rows stay in order even where the far line comes close.
      final near = math.min(softness(u) / l, 0.33 / 0.07);
      final f = switch (row) {
        < 4 => const [-0.03, 0.0, 0.026, 0.07][row] * near,
        4 => math.max(0.4, 0.07 * near + 0.1),
        5 => 0.7,
        _ => 1.0,
      };
      return Offset.lerp(a, b, f)!;
    }

    // How lit each row is, from the edge in, and the colors along the way.
    const heat = [0.0, 0.12, 0.42, 0.66, 0.82, 0.91, 0.97];
    const warmRamp = [
      C(0xff2a0838),
      C(0xff8a1650),
      C(0xffff4e5a),
      C(0xffff8040),
      C(0xffffb060),
      C(0xffffd890),
      C(0xffffefd0),
    ];
    const coolRamp = [
      C(0xff1a0a50),
      C(0xff4a18a8),
      C(0xff9a2cc0),
      C(0xffe04ca8),
      C(0xffff7aa0),
      C(0xffff9c9c),
      C(0xffffc0b0),
    ];
    const stops = [0.0, 0.15, 0.4, 0.62, 0.8, 0.92, 1.0];
    Color glow(List<Color> ramp, double h) {
      var i = 0;
      while (i < stops.length - 2 && h > stops[i + 1]) {
        i++;
      }
      final t = (h - stops[i]) / (stops[i + 1] - stops[i]);
      return mix(ramp[i], ramp[i + 1], t);
    }

    Color warmColor(int row, double u) {
      final p = warmAt(row, u);
      final y = p.dy;
      // Dimmer where the fold turns away from the light: at the top, low
      // down, and most of all low down on the right, above the bottom fold.
      final lowRight = smooth((y - 0.62) / 0.14) * smooth((p.dx - 0.68) / 0.3);
      final h = heat[row] *
          lerpD(0.55, 1, smooth((y - 0.22) / 0.2)) *
          lerpD(1, 0.25, smooth((y - 0.58) / 0.2)) *
          lerpD(1, 0.45, lowRight);
      // Orange above the light, pink and then violet below it.
      return mix(
        glow(warmRamp, h),
        glow(coolRamp, h),
        smooth((y - 0.47) / 0.22),
      );
    }

    final warm = surface(
      cols: 14,
      rows: warmRows,
      smoothColors: false,
      at: warmAt,
      // The row outside the edge is the edge color, faded out.
      color: (row, _, u) =>
          row == 0 ? fade(warmColor(1, u), 0) : warmColor(row, u),
    );
    // The light itself: a half disc whose alpha falls off like a bell,
    // with its middle just off the right edge.
    const bloomRadii = [0.0, 0.025, 0.05, 0.08, 0.11, 0.145, 0.18, 0.22];
    final bloomSize = lerpD(0.65, 1.05, swell);
    final bloom = polar(
      segments: 10,
      rings: bloomRadii.length,
      start: math.pi * 0.5,
      sweep: math.pi,
      squash: _aspect * 3,
      smoothColors: false,
      center: (_) => const Offset(1.02, 0.45),
      // Shorter above the light than below it, where the fold turns away.
      radius: (ring, a) =>
          bloomRadii[ring] *
          bloomSize *
          lerpD(1, 0.55, math.max(0, -math.sin(a))),
      color: (ring, _, __) {
        final r = bloomRadii[ring];
        return fade(
          ramp(
            const [C(0xfffff4dc), C(0xffffdc9c), C(0xffffb464)],
            r / 0.17,
          ),
          ring == bloomRadii.length - 1 ? 0 : bell(r, 0.078),
        );
      },
    );

    // The bottom fold: one rim that climbs out of the bottom edge on a long
    // diagonal, bends, and runs out flat to the right. Rows are offset along
    // its normal in screen units, so every row keeps its width.
    const knee = 0.48;
    const bend = 0.08;
    const climb = 1.6;
    double fold(double x) =>
        level -
        0.03 * (x - knee) +
        climb * bend * math.log(1 + math.exp(-(x - knee) / bend));
    double slope(double x) => -0.03 - climb / (1 + math.exp((x - knee) / bend));
    double xOf(double u) => lerpD(0.26, 1.12, u);
    // Where the rim comes out of the bottom edge, near enough.
    final low =
        knee - bend * math.log(math.exp((1 - level) / (climb * bend)) - 1);
    // The thin line of light: it rises out of the bottom edge, is brightest
    // just before the bend and fades out along the flat run.
    double line(double x) =>
        smooth((x - low) / 0.1) * (1 - smooth((x - knee) / 0.35));
    // The cool sheen under the rim, widest low on the left.
    double sheen(double x) => 1 - smooth((x - low + 0.03) / 0.5);
    // The crease above the rim shows only along the middle of it.
    double crease(double x) => bell(x - (low + knee) / 2 - 0.035, 0.05);
    double offset(int row, double x) => switch (row) {
          0 => 0.008 + 0.02 * crease(x),
          1 => 0.0035,
          2 => 0.0,
          3 => -0.015,
          _ => -0.07 - 0.05 * sheen(x),
        };
    const rows = 7;
    Offset rimAt(int row, double u) {
      final x = xOf(u);
      final p = Offset(x, fold(x));
      if (row >= rows - 2) {
        // The last two rows head for a floor below the frame instead of
        // going on along the normal, which would fold them over inside the
        // bend. The first stops a third of the way, so the sheen above it
        // fades out over a long stretch.
        final floor = Offset(x + 0.15, 1.3);
        final f = row == rows - 2 ? 0.35 : 1.0;
        return Offset.lerp(rimAt(rows - 3, u), floor, f)!;
      }
      final ts = Offset(_aspect, slope(x));
      final n = Offset(ts.dy, -ts.dx) / ts.distance * offset(row, x);
      return p + Offset(n.dx / _aspect, n.dy);
    }

    final rim = surface(
      cols: 15,
      rows: rows,
      at: rimAt,
      color: (row, _, u) {
        final x = xOf(u);
        return switch (row) {
          0 => fade(_void, 0),
          1 => fade(_void, crease(x)),
          2 => fade(_ice, line(x)),
          3 => fade(
              mix(_ink, _sky, math.max(line(x), sheen(x))),
              lerpD(0.35, 1, math.max(line(x), sheen(x))),
            ),
          4 => mix(_ink, _blue, 0.75 * sheen(x)),
          5 => mix(_ink, _deepBlue, 0.4 * sheen(x)),
          _ => _ink,
        };
      },
    );

    // A soft dark pocket under the far end of the rim.
    final pocket = polar(
      segments: 12,
      rings: 4,
      squash: 0.42,
      tilt: -0.2,
      center: (_) => Offset(0.82, level + 0.07),
      radius: (ring, _) => 0.13 * ring / 3,
      color: (ring, _, __) => fade(_void, const [0.9, 0.7, 0.3, 0.0][ring]),
    );

    return [base, warm, bloom, rim, pocket];
  },
  knobs: const [
    Knob('Swell', 0.5),
    Knob('Rise', 0.4),
  ],
  aspect: _aspect,
);
