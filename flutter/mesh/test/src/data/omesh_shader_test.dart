import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/mesh.dart';
import 'package:mesh/src/internal_stuff/shader_mix.dart';

class const _Hatch({final double gap = 4}) extends OMeshShader {
  @override
  String get asset => 'hatch.frag';

  @override
  Map<String, Object> get values => {'uGap': gap};
}

/// A shader that goes away by widening its gap.
class const _Widening({final double gap = 4}) extends OMeshShader {
  @override
  String get asset => 'widening.frag';

  @override
  Map<String, Object> get values => {'uGap': gap};

  @override
  OMeshShader get inactive => const _Widening(gap: 100);
}

/// A shader of one asset with [values].
OMeshShader _shader(Map<String, Object> values, {double? detail}) =>
    OMeshShader.fromAsset('a.frag', values: values, detail: detail);

/// The shares of the parts of a fade, by asset. Null is the meshes alone.
Map<String?, double> _shares(OMeshShader? shader) => {
  for (final part in (shader! as OMeshShaderMix).parts)
    part.shader?.asset: part.share,
};

void main() {
  group('$OMeshShader', () {
    test('reads the meshes sharp and is active by default', () {
      const shader = OMeshShader.fromAsset('a.frag');
      expect(shader.asset, 'a.frag');
      expect(shader.values, isEmpty);
      expect(shader.detail, isNull);
      expect(shader.isActive, isTrue);
      expect(shader.inactive, isNull);
    });

    group('equality', () {
      test('goes by what the shader draws', () {
        // Each call makes new lists.
        OMeshShader make({double gap = 3}) => _shader({
          'uGap': gap,
          'uInks': [const Color(0xff102030), const Color(0xffffffff)],
          'uWeights': [0.5, 1.0],
        }, detail: 0.5);
        expect(make(), make());
        expect(make().hashCode, make().hashCode);
        expect(make(gap: 4), isNot(make()));
        expect(_Hatch(gap: double.parse('4')), const _Hatch());
        expect(const _Hatch(gap: 5), isNot(const _Hatch()));
      });

      test('differs by asset, detail and the names of the values', () {
        final base = _shader({'uGap': 1.0});
        expect(
          const OMeshShader.fromAsset('b.frag', values: {'uGap': 1.0}),
          isNot(base),
        );
        expect(_shader({'uGap': 1.0}, detail: 1), isNot(base));
        expect(_shader({'uInk': 1.0}), isNot(base));
        expect(_shader({'uGap': 1.0, 'uInk': 1.0}), isNot(base));
      });
    });

    group('lerp', () {
      test('blends the values of one shader', () {
        final from = _shader({
          'uNumber': 1.0,
          'uCount': 2,
          'uOffset': Offset.zero,
          'uSize': const Size(2, 2),
          'uColor': const Color(0xff000000),
          'uList': [0.0, 10.0],
          'uColors': [const Color(0xff000000)],
        });
        final to = _shader({
          'uNumber': 3.0,
          'uCount': 5,
          'uOffset': const Offset(4, 8),
          'uSize': const Size(4, 6),
          'uColor': const Color(0xffffffff),
          'uList': [1.0, 20.0],
          'uColors': [const Color(0xffffffff)],
        });
        final grey = Color.lerp(
          const Color(0xff000000),
          const Color(0xffffffff),
          0.5,
        );
        expect(OMeshShader.lerp(from, to, 0.5)!.values, {
          'uNumber': 2.0,
          'uCount': 3.5,
          'uOffset': const Offset(2, 4),
          'uSize': const Size(3, 4),
          'uColor': grey,
          'uList': [0.5, 15.0],
          'uColors': [grey],
        });
      });

      test('switches what it cannot blend at the halfway point', () {
        final from = _shader({
          'uOn': false,
          'uList': [1.0],
        });
        final to = _shader({
          'uOn': true,
          'uList': [1.0, 2.0],
        });
        expect(OMeshShader.lerp(from, to, 0.4)!.values, from.values);
        expect(OMeshShader.lerp(from, to, 0.6)!.values, to.values);
      });

      test('keeps a value that only one of the two has', () {
        final from = _shader({'uGap': 1.0, 'uOld': 7.0});
        final to = _shader({'uGap': 2.0, 'uNew': 9.0});
        for (final t in [0.1, 0.9]) {
          final values = OMeshShader.lerp(from, to, t)!.values;
          expect(values['uOld'], 7);
          expect(values['uNew'], 9);
        }
      });

      test('gives the shaders themselves at the ends and past them', () {
        const from = _Hatch();
        const to = _Hatch(gap: 8);
        expect(OMeshShader.lerp(from, to, 0), same(from));
        expect(OMeshShader.lerp(from, to, -0.1), same(from));
        expect(OMeshShader.lerp(from, to, 1), same(to));
        expect(OMeshShader.lerp(from, to, 1.1), same(to));
        expect(OMeshShader.lerp(null, null, 0.5), isNull);
      });

      test('keeps the higher detail of the two', () {
        double? detail(double? a, double? b) => OMeshShader.lerp(
          _shader(const {'uGap': 1.0}, detail: a),
          _shader(const {'uGap': 2.0}, detail: b),
          0.5,
        )!.detail;
        expect(detail(0.25, 0.5), 0.5);
        expect(detail(null, 0.5), isNull);
        expect(detail(0.5, null), isNull);
      });

      test('fades shaders with different assets into each other', () {
        final mixed = OMeshShader.lerp(
          const _Hatch(),
          const OMeshGrain(),
          0.25,
        );
        expect(_shares(mixed), {
          'hatch.frag': 0.75,
          const OMeshGrain().asset: 0.25,
        });
      });

      test('fades a shader in and out over the meshes', () {
        expect(_shares(OMeshShader.lerp(null, const _Hatch(), 0.25)), {
          null: 0.75,
          'hatch.frag': 0.25,
        });
        expect(
          _shares(OMeshShader.lerp(const _Hatch(), OMeshGrain.none, 0.25)),
          {'hatch.frag': 0.75, null: 0.25},
        );
      });

      test('goes on from the middle of a fade', () {
        final half = OMeshShader.lerp(const _Hatch(), const OMeshGrain(), 0.5);
        final back = OMeshShader.lerp(half, null, 0.5);
        expect(_shares(back), {
          'hatch.frag': 0.25,
          const OMeshGrain().asset: 0.25,
          null: 0.5,
        });
        expect(OMeshShader.lerp(half, null, 1), isNull);
      });

      test('has each asset once, however often a fade starts over', () {
        OMeshShader? shader;
        for (var i = 1; i <= 60; i++) {
          shader = OMeshShader.lerp(shader, _Hatch(gap: i + 0.0), 0.1);
          final parts = OMeshShaderMix.partsOf(shader);
          expect(parts, hasLength(2));
          expect(
            parts.fold<double>(0, (sum, part) => sum + part.share),
            closeTo(1, 1e-9),
          );
        }
        // Each restart moves a tenth of the picture to the shader.
        final shares = _shares(shader);
        expect(shares['hatch.frag'], closeTo(1 - math.pow(0.9, 60), 1e-9));
      });

      test('blends the values of one shader in the middle of a fade', () {
        final half = OMeshShader.lerp(null, const _Hatch(), 0.5);
        final later = OMeshShader.lerp(half, const _Hatch(gap: 8), 0.5);
        final hatch = OMeshShaderMix.partsOf(
          later,
        ).singleWhere((part) => part.shader != null);
        expect(hatch.share, 0.75);
        // A third of it was there before, with a gap of 4.
        expect(
          hatch.shader!.values['uGap'],
          closeTo(4 / 3 + 8 * 2 / 3, 1e-9),
        );
      });

      test('turns back to the inactive shader in the middle of a fade', () {
        final half = OMeshShader.lerp(null, const _Widening(), 0.5)!;
        expect(half.values['uGap'], 52);
        final back = OMeshShader.lerp(half, null, 0.5)!;
        expect(back.asset, 'widening.frag');
        expect(back.values['uGap'], 76);
      });

      test('does not fade between two that change nothing', () {
        final other = OMeshGrain.none.copyWith(seed: 3);
        expect(OMeshShader.lerp(null, OMeshGrain.none, 0.4), isNull);
        expect(OMeshShader.lerp(OMeshGrain.none, other, 0.6), same(other));
      });

      test('gives equal shaders for equal ends', () {
        OMeshShader? half() =>
            OMeshShader.lerp(const _Hatch(), const OMeshGrain(), 0.5);
        expect(half(), half());
        expect(half().hashCode, half().hashCode);
        expect(half(), isNot(const _Hatch()));
        expect(const _Hatch(), isNot(half()));
      });
    });
  });
}
