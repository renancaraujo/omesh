import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/internal_stuff.dart';
import 'package:mesh/mesh.dart';

double _linearToSrgb(double channel) {
  final abs = channel.abs();
  final srgb = abs <= 0.0031308
      ? 12.92 * abs
      : 1.055 * math.pow(abs, 1 / 2.4).toDouble() - 0.055;
  return channel < 0 ? -srgb : srgb;
}

List<double> _xyzToRgb(double x, double y, double z) => [
      3.2404542 * x - 1.5371385 * y - 0.4985314 * z,
      -0.9692660 * x + 1.8760108 * y + 0.0415560 * z,
      0.0556434 * x - 0.2040259 * y + 1.0572252 * z,
    ];

double _labF2(double t) {
  const d = 6 / 29;
  return t > d ? t * t * t : 3 * d * d * (t - 4 / 29);
}

List<double> _cielabToRgb(Float32List lab) {
  final fy = (lab[0] + 16) / 116;
  return _xyzToRgb(
    0.950489 * _labF2(fy + lab[1] / 500),
    _labF2(fy),
    0.825188 * _labF2(fy - lab[2] / 200),
  );
}

List<double> _oklabLmsToSrgb(Float32List value) {
  final a = value[3];
  if (a <= 0) return [0, 0, 0];
  final l_ = value[0] / a;
  final m_ = value[1] / a;
  final s_ = value[2] / a;
  final l = l_ * l_ * l_;
  final m = m_ * m_ * m_;
  final s = s_ * s_ * s_;
  final r = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s;
  final g = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s;
  final b = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s;
  return [_linearToSrgb(r) * a, _linearToSrgb(g) * a, _linearToSrgb(b) * a];
}

List<double> _xyYToRgb(Float32List xyY) {
  final x = xyY[0];
  final y = xyY[1];
  final luminance = xyY[2];
  return _xyzToRgb(
    luminance * x / y,
    luminance,
    luminance * (1 - x - y) / y,
  );
}

Float32List _convert(OMeshColorSpace space, Color color) {
  final output = Float32List(4);
  space.writeShaderColor(color, output, 0);
  return output;
}

void main() {
  group('OMeshShaderColorSpace.writeShaderColor', () {
    test('writes premultiplied rgb for linear', () {
      final result = _convert(
        OMeshColorSpace.linear,
        const Color.from(alpha: 0.5, red: 1, green: 0.5, blue: 0.25),
      );
      expect(result, [0.5, 0.25, 0.125, 0.5]);
    });

    test('writes CIELAB lightness for lab', () {
      final white = _convert(OMeshColorSpace.lab, const Color(0xFFFFFFFF));
      expect(white[0], closeTo(100, 1e-3));
      expect(white[3], 1);

      final red = _convert(OMeshColorSpace.lab, const Color(0xFFFF0000));
      expect(red[0], closeTo(53.24, 1e-2));

      for (final zero in const [Color(0xFF000000), Color(0x00FF8040)]) {
        final result = _convert(OMeshColorSpace.lab, zero);
        expect(result.any((v) => v.isNaN), isFalse);
        expect(result[0], closeTo(0, 1e-6));
      }
    });

    test('writes premultiplied Oklab cone responses for oklab', () {
      final white = _convert(OMeshColorSpace.oklab, const Color(0xFFFFFFFF));
      expect(white[0], closeTo(1, 1e-6));
      expect(white[1], closeTo(1, 1e-6));
      expect(white[2], closeTo(1, 1e-6));
      expect(white[3], 1);

      final halfWhite = _convert(
        OMeshColorSpace.oklab,
        const Color.from(alpha: 0.5, red: 1, green: 1, blue: 1),
      );
      expect(halfWhite[0], closeTo(0.5, 1e-6));
      expect(halfWhite[3], 0.5);

      for (final zero in const [Color(0xFF000000), Color(0x00FF8040)]) {
        final result = _convert(OMeshColorSpace.oklab, zero);
        expect(result.any((v) => v.isNaN), isFalse);
        expect(result.sublist(0, 3), [0, 0, 0]);
      }
    });

    test('round-trips negative extendedSRGB colors in oklab', () {
      const colors = [
        // Display P3 green expressed in extended sRGB.
        Color.from(
          alpha: 1,
          red: -0.5116,
          green: 1.0183,
          blue: -0.3106,
          colorSpace: ColorSpace.extendedSRGB,
        ),
        Color.from(
          alpha: 1,
          red: -0.5,
          green: 1,
          blue: 0,
          colorSpace: ColorSpace.extendedSRGB,
        ),
        Color.from(
          alpha: 0.6,
          red: -0.3,
          green: 0.9,
          blue: 0.2,
          colorSpace: ColorSpace.extendedSRGB,
        ),
      ];
      for (final color in colors) {
        final encoded = _convert(OMeshColorSpace.oklab, color);
        expect(encoded.any((v) => v.isNaN), isFalse);
        final decoded = _oklabLmsToSrgb(encoded);
        expect(decoded[0], closeTo(color.r * color.a, 1e-4));
        expect(decoded[1], closeTo(color.g * color.a, 1e-4));
        expect(decoded[2], closeTo(color.b * color.a, 1e-4));
      }
    });

    test('writes xyY and uses D65 white for black and transparent', () {
      final white = _convert(OMeshColorSpace.xyY, const Color(0xFFFFFFFF));
      expect(white[0], closeTo(0.3127, 1e-3));
      expect(white[1], closeTo(0.3290, 1e-3));
      expect(white[2], closeTo(1, 1e-3));

      for (final color in const [Color(0xFF000000), Color(0x00000000)]) {
        final result = _convert(OMeshColorSpace.xyY, color);
        expect(result.any((v) => v.isNaN), isFalse);
        expect(result[0], closeTo(0.3127, 1e-6));
        expect(result[1], closeTo(0.3290, 1e-6));
        expect(result[2], 0);
      }
    });

    test('round-trips random sRGB and extendedSRGB colors', () {
      final random = math.Random(1);
      for (var i = 0; i < 500; i++) {
        final srgb = Color.from(
          alpha: random.nextDouble(),
          red: random.nextDouble(),
          green: random.nextDouble(),
          blue: random.nextDouble(),
        );
        final expected = [
          srgb.r * srgb.a,
          srgb.g * srgb.a,
          srgb.b * srgb.a,
        ];
        final fromLab = _cielabToRgb(_convert(OMeshColorSpace.lab, srgb));
        final fromOklab = _oklabLmsToSrgb(
          _convert(OMeshColorSpace.oklab, srgb),
        );
        final fromXyY = _xyYToRgb(_convert(OMeshColorSpace.xyY, srgb));
        for (var c = 0; c < 3; c++) {
          expect(fromLab[c], closeTo(expected[c], 1e-4));
          expect(fromOklab[c], closeTo(expected[c], 1e-4));
          expect(fromXyY[c], closeTo(expected[c], 1e-4));
        }

        final ext = Color.from(
          alpha: 0.1 + random.nextDouble() * 0.9,
          red: random.nextDouble() * 2 - 0.5,
          green: random.nextDouble() * 2 - 0.5,
          blue: random.nextDouble() * 2 - 0.5,
          colorSpace: ColorSpace.extendedSRGB,
        );
        final fromExt = _oklabLmsToSrgb(_convert(OMeshColorSpace.oklab, ext));
        expect(fromExt[0], closeTo(ext.r * ext.a, 1e-4));
        expect(fromExt[1], closeTo(ext.g * ext.a, 1e-4));
        expect(fromExt[2], closeTo(ext.b * ext.a, 1e-4));
      }
    });
  });

  group('computeShaderColorSlopes', () {
    test('zeroes borders and extrema and applies Fritsch-Carlson clamp', () {
      // 4x1 row packed as 4 floats per vertex:
      //   ch 0: [0.0, 0.2, 0.8, 1.0] (avg 0.4, limit 3 * 0.2 = 0.6 -> 0.4)
      //   ch 1: [0.0, 0.1, 1.0, 1.0] (col 1: avg 0.5, limit 0.3 -> 0.3;
      //                               col 2: flat b = 0 -> 0)
      //   ch 2: [0.2, 0.9, 0.3, 0.8] (peaks/valleys -> 0)
      //   ch 3: [1.0, 0.9, 0.0, 0.0] (negative slope clamped to -0.3)
      final colors = Float32List.fromList([
        0, 0, 0.2, 1, //
        0.2, 0.1, 0.9, 0.9, //
        0.8, 1, 0.3, 0, //
        1, 1, 0.8, 0, //
      ]);
      final (dx, dy) = computeShaderColorSlopes(
        shaderColors: colors,
        width: 4,
        height: 1,
      );

      expect(dy.every((v) => v == 0), isTrue);
      expect(dx.sublist(0, 4), [0, 0, 0, 0]);
      expect(dx.sublist(12, 16), [0, 0, 0, 0]);

      expect(dx[4], closeTo(0.4, 1e-6));
      expect(dx[5], closeTo(0.3, 1e-6));
      expect(dx[6], 0);
      expect(dx[7], closeTo(-0.3, 1e-6));

      expect(dx[8], closeTo(0.4, 1e-6));
      expect(dx[9], 0);
      expect(dx[10], 0);
      expect(dx[11], 0);
    });
  });
}
