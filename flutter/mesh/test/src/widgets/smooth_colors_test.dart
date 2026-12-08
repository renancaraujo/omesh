import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show ColorSpace;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/mesh.dart';

import 'reference_samples.dart';

const _size = 100;

/// The colors of the 3x3 mesh rendered in the reference samples.
const _referenceColors = [
  Color(0xfff44336), Color(0xff4caf50), Color(0xff2196f3), //
  Color(0xffffeb3b), Color(0xff9c27b0), Color(0xffff9800), //
  Color(0xff00bcd4), Color(0xffe91e63), Color(0xffffc107), //
];

OMeshRect _regularMesh({
  required int width,
  required int height,
  required List<Color> colors,
  OMeshColorSpace colorSpace = OMeshColorSpace.linear,
  bool smoothColors = true,
}) {
  return OMeshRect(
    width: width,
    height: height,
    colorSpace: colorSpace,
    smoothColors: smoothColors,
    vertices: [
      for (var i = 0; i < width * height; i++)
        ((i % width) / (width - 1), (i ~/ width) / (height - 1)).v,
    ],
    colors: colors,
  );
}

Future<ByteData> _render(
  WidgetTester tester,
  OMeshRect mesh, {
  int size = _size,
  bool dither = true,
}) async {
  await tester.runAsync(OMeshShaderProvider.load);
  final boundaryKey = GlobalKey();
  await tester.pumpWidget(
    Center(
      child: RepaintBoundary(
        key: boundaryKey,
        child: SizedBox.square(
          dimension: size.toDouble(),
          child: OMeshGradient(mesh: mesh, dither: dither),
        ),
      ),
    ),
  );

  final pixels = await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final bytes = await image.toByteData();
    image.dispose();
    return bytes!;
  });
  return pixels!;
}

List<int> _pixel(ByteData pixels, int x, int y) {
  final offset = (y * _size + x) * 4;
  return [for (var i = 0; i < 3; i++) pixels.getUint8(offset + i)];
}

/// Calculates the slope of a color channel at a vertex from its value on
/// the vertex [before] it, on the vertex itself and on the vertex [after] it.
double _slope(double before, double current, double after) {
  final a = current - before;
  final b = after - current;
  if (a * b <= 0) return 0;
  final slope = (a + b) / 2;
  final limit = 3 * math.min(a.abs(), b.abs());
  return slope.sign * math.min(slope.abs(), limit);
}

/// Calculates the color expected at ([x], [y]) of a regular mesh with
/// opaque [colors], smooth colors and the linear color space.
///
/// Both [x] and [y] go from 0 to 1.
List<double> _expectedSmoothColor(
  List<Color> colors,
  int width,
  int height,
  double x,
  double y,
) {
  final column = math.min((x * (width - 1)).floor(), width - 2);
  final row = math.min((y * (height - 1)).floor(), height - 2);
  final u = x * (width - 1) - column;
  final v = y * (height - 1) - row;

  double hermite(double p0, double m0, double p1, double m1, double t) {
    final t2 = t * t;
    final t3 = t2 * t;
    return (2 * t3 - 3 * t2 + 1) * p0 +
        (t3 - 2 * t2 + t) * m0 +
        (-2 * t3 + 3 * t2) * p1 +
        (t3 - t2) * m1;
  }

  return [
    for (final channel in <double Function(Color)>[
      (c) => c.r,
      (c) => c.g,
      (c) => c.b,
    ])
      () {
        double at(int column, int row) {
          final clampedColumn = column.clamp(0, width - 1);
          final clampedRow = row.clamp(0, height - 1);
          return channel(colors[clampedRow * width + clampedColumn]);
        }

        double dx(int column, int row) =>
            _slope(at(column - 1, row), at(column, row), at(column + 1, row));
        double dy(int column, int row) =>
            _slope(at(column, row - 1), at(column, row), at(column, row + 1));

        final c00 = at(column, row);
        final c01 = at(column + 1, row);
        final c10 = at(column, row + 1);
        final c11 = at(column + 1, row + 1);

        // The four edges of the patch.
        final top = hermite(c00, dx(column, row), c01, dx(column + 1, row), u);
        final bottom = hermite(
          c10,
          dx(column, row + 1),
          c11,
          dx(column + 1, row + 1),
          u,
        );
        final left = hermite(c00, dy(column, row), c10, dy(column, row + 1), v);
        final right = hermite(
          c01,
          dy(column + 1, row),
          c11,
          dy(column + 1, row + 1),
          v,
        );

        // Coons patch: the blend of the top and bottom edges plus the blend
        // of the left and right edges, minus the bilinear blend of the
        // corners.
        double mix(double a, double b, double t) => a + (b - a) * t;
        final corners = mix(mix(c00, c01, u), mix(c10, c11, u), v);
        return (mix(top, bottom, v) + mix(left, right, u) - corners) * 255;
      }(),
  ];
}

void main() {
  group('smooth colors', () {
    for (final (colorSpace, samples) in [
      (OMeshColorSpace.linear, linearReferenceSamples),
      (OMeshColorSpace.lab, labReferenceSamples),
    ]) {
      testWidgets(
          'paint the reference colors in the ${colorSpace.name} color space',
          (tester) async {
        final pixels = await _render(
          tester,
          _regularMesh(
            width: 3,
            height: 3,
            colors: _referenceColors,
            colorSpace: colorSpace,
          ),
        );

        var totalDifference = 0;
        var worst = 0;
        for (var row = 0; row < 20; row++) {
          for (var column = 0; column < 20; column++) {
            final sample = samples[row * 20 + column];
            final pixel = _pixel(
              pixels,
              column * _size ~/ 20 + _size ~/ 40,
              row * _size ~/ 20 + _size ~/ 40,
            );
            for (var channel = 0; channel < 3; channel++) {
              final expected = (sample >> (16 - channel * 8)) & 0xff;
              final difference = (pixel[channel] - expected).abs();
              worst = difference > worst ? difference : worst;
              totalDifference += difference;
            }
          }
        }
        // The reference renders are dithered, so a channel can be a few
        // units away from the sample.
        expect(worst, lessThanOrEqualTo(6));
        expect(totalDifference / (20 * 20 * 3), lessThan(0.8));
      });
    }

    testWidgets('paint the expected color on every patch', (tester) async {
      const colors = [
        Color(0xff102030), Color(0xff405060), Color(0xffd0e0f0), //
        Color(0xffff0000), //
        Color(0xff00ff00), Color(0xff0000ff), Color(0xffffffff), //
        Color(0xff000000), //
        Color(0xff808080), Color(0xff906030), Color(0xffa04010), //
        Color(0xffb02000), //
      ];
      final pixels = await _render(
        tester,
        _regularMesh(width: 4, height: 3, colors: colors),
      );

      for (var y = 0; y < _size; y += 3) {
        for (var x = 0; x < _size; x += 3) {
          final expected = _expectedSmoothColor(
            colors,
            4,
            3,
            (x + 0.5) / _size,
            (y + 0.5) / _size,
          );
          final pixel = _pixel(pixels, x, y);
          for (var channel = 0; channel < 3; channel++) {
            expect(
              pixel[channel],
              closeTo(expected[channel], 2),
              reason: 'pixel at $x, $y, channel $channel',
            );
          }
        }
      }
    });

    testWidgets('are not painted when smoothColors is false', (tester) async {
      final pixels = await _render(
        tester,
        _regularMesh(
          width: 3,
          height: 3,
          colors: _referenceColors,
          smoothColors: false,
        ),
      );

      double mix(double a, double b, double t) => a + (b - a) * t;
      for (var y = 0; y < _size; y += 3) {
        for (var x = 0; x < _size; x += 3) {
          final column = math.min((x + 0.5) * 2 ~/ _size, 1);
          final row = math.min((y + 0.5) * 2 ~/ _size, 1);
          final u = (x + 0.5) * 2 / _size - column;
          final v = (y + 0.5) * 2 / _size - row;
          final c00 = _referenceColors[row * 3 + column];
          final c01 = _referenceColors[row * 3 + column + 1];
          final c10 = _referenceColors[(row + 1) * 3 + column];
          final c11 = _referenceColors[(row + 1) * 3 + column + 1];
          final expected = [
            for (final channel in <double Function(Color)>[
              (c) => c.r,
              (c) => c.g,
              (c) => c.b,
            ])
              mix(
                    mix(channel(c00), channel(c01), u),
                    mix(channel(c10), channel(c11), u),
                    v,
                  ) *
                  255,
          ];
          final pixel = _pixel(pixels, x, y);
          for (var channel = 0; channel < 3; channel++) {
            expect(
              pixel[channel],
              closeTo(expected[channel], 2),
              reason: 'pixel at $x, $y, channel $channel',
            );
          }
        }
      }
    });

    testWidgets('are painted around vertices with no color', (tester) async {
      const colors = [
        Color(0xff000000), null, Color(0xff000000), //
        null, Color(0xffffffff), null, //
        Color(0xff000000), null, Color(0xff000000), //
      ];
      OMeshRect mesh({required bool smoothColors}) => OMeshRect(
            width: 3,
            height: 3,
            colorSpace: OMeshColorSpace.linear,
            smoothColors: smoothColors,
            vertices: [
              for (var i = 0; i < 9; i++) ((i % 3) / 2, (i ~/ 3) / 2).v,
            ],
            colors: colors,
          );
      final smooth = await _render(tester, mesh(smoothColors: true));
      final straight = await _render(tester, mesh(smoothColors: false));

      // The pixel a quarter of the way from the middle vertex to the right
      // one. The slope of the middle vertex is zero, so smooth colors are
      // brighter than linear ones there.
      final smoothPixel = _pixel(smooth, _size * 5 ~/ 8, _size ~/ 2);
      final straightPixel = _pixel(straight, _size * 5 ~/ 8, _size ~/ 2);
      expect(straightPixel[0], closeTo(0xbf, 4));
      expect(smoothPixel[0] - straightPixel[0], greaterThan(16));
    });

    for (final colorSpace in OMeshColorSpace.values) {
      testWidgets('paint the color of a vertex on it in $colorSpace',
          (tester) async {
        final pixels = await _render(
          tester,
          _regularMesh(
            width: 3,
            height: 3,
            colors: _referenceColors,
            colorSpace: colorSpace,
          ),
        );

        // The middle vertex.
        final pixel = _pixel(pixels, _size ~/ 2, _size ~/ 2);
        expect(pixel[0], closeTo(0x9c, 3));
        expect(pixel[1], closeTo(0x27, 3));
        expect(pixel[2], closeTo(0xb0, 3));
      });
    }

    testWidgets(
        'do not spike transparent pixels when Coons alpha crosses zero in lab',
        (tester) async {
      final colors = List<Color>.filled(16, const Color(0xff000000));
      colors[5] = const Color(0x1affffff);
      colors[6] = const Color(0x00000000);
      colors[9] = const Color(0x00000000);
      colors[10] = const Color(0x1affffff);

      final mesh = _regularMesh(
        width: 4,
        height: 4,
        colors: colors,
        colorSpace: OMeshColorSpace.lab,
      );

      const size = 200;
      for (final dither in [false, true]) {
        final pixels = await _render(tester, mesh, size: size, dither: dither);
        var maxChannel = 0;
        for (var y = 67; y < 133; y++) {
          for (var x = 67; x < 133; x++) {
            final offset = (y * size + x) * 4;
            final r = pixels.getUint8(offset);
            final g = pixels.getUint8(offset + 1);
            final b = pixels.getUint8(offset + 2);
            final a = pixels.getUint8(offset + 3);
            if (a == 0) {
              expect(
                (r, g, b),
                (0, 0, 0),
                reason: 'transparent pixel at ($x, $y) with dither=$dither',
              );
            }
            maxChannel = math.max(maxChannel, math.max(r, math.max(g, b)));
          }
        }
        // Without the alpha cutoff, pixels near a == 0 spiked to 75+ at
        // 200x200 (and 100+ at 300x300).
        expect(maxChannel, lessThanOrEqualTo(50));
      }
    });

    testWidgets('preserve 1/255 alpha in lab', (tester) async {
      final mesh = _regularMesh(
        width: 2,
        height: 2,
        colors: List<Color>.filled(4, const Color(0x01ffffff)),
        colorSpace: OMeshColorSpace.lab,
      );
      final pixels = await _render(tester, mesh, size: 16, dither: false);
      const offset = (8 * 16 + 8) * 4;
      expect(pixels.getUint8(offset), 1);
      expect(pixels.getUint8(offset + 1), 1);
      expect(pixels.getUint8(offset + 2), 1);
      expect(pixels.getUint8(offset + 3), 1);
    });

    testWidgets('mirror negative extendedSRGB channels when mixing in lab',
        (tester) async {
      const extGreen = Color.from(
        alpha: 1,
        red: -0.5,
        green: 1,
        blue: 0,
        colorSpace: ColorSpace.extendedSRGB,
      );
      const red = Color(0xffff0000);
      final mesh = _regularMesh(
        width: 2,
        height: 2,
        colors: const [extGreen, red, extGreen, red],
        colorSpace: OMeshColorSpace.lab,
        smoothColors: false,
      );

      const size = 64;
      final pixels = await _render(tester, mesh, size: size, dither: false);
      const offset = (32 * size + 31) * 4;
      // With the unmirrored linear branch (-0.5 / 12.92 instead of extended
      // sRGB -((0.5 + 0.055) / 1.055)^2.4), red measured 204 instead of 188.
      expect(pixels.getUint8(offset), closeTo(188, 2));
      expect(pixels.getUint8(offset + 1), closeTo(172, 2));
      expect(pixels.getUint8(offset + 2), closeTo(1, 2));
    });
  });
}
