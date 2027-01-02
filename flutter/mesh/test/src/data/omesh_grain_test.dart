import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/mesh.dart';

void main() {
  group('$OMeshGrain', () {
    test('default turns both effects on', () {
      const grain = OMeshGrain();
      expect(grain.amount, greaterThan(0));
      expect(grain.scatter, greaterThan(0));
      expect(grain.isActive, isTrue);
    });

    test('none is inactive', () {
      expect(OMeshGrain.none.isActive, isFalse);
      expect(OMeshGrain.none.amount, 0);
      expect(OMeshGrain.none.scatter, 0);
    });

    test('rejects negative values and values that are not finite', () {
      for (final bad in [-0.1, double.infinity, double.nan]) {
        expect(() => OMeshGrain(amount: bad), throwsAssertionError);
        expect(() => OMeshGrain(scatter: bad), throwsAssertionError);
        expect(() => OMeshGrain(shadows: bad), throwsAssertionError);
        expect(() => OMeshGrain(midtones: bad), throwsAssertionError);
        expect(() => OMeshGrain(highlights: bad), throwsAssertionError);
      }
      expect(() => OMeshGrain(seed: -1), throwsAssertionError);
    });

    const base = OMeshGrain(
      amount: 0.1,
      scatter: 4,
      shadows: 0.2,
      midtones: 0.3,
      highlights: 0.4,
      seed: 5,
    );
    final changes = <String, OMeshGrain>{
      'amount': base.copyWith(amount: 0.2),
      'scatter': base.copyWith(scatter: 8),
      'shadows': base.copyWith(shadows: 0.9),
      'midtones': base.copyWith(midtones: 0.9),
      'highlights': base.copyWith(highlights: 0.9),
      'seed': base.copyWith(seed: 6),
    };

    test('equality and hashCode', () {
      const same = OMeshGrain(
        amount: 0.1,
        scatter: 4,
        shadows: 0.2,
        midtones: 0.3,
        highlights: 0.4,
        seed: 5,
      );
      expect(base, same);
      expect(base.hashCode, same.hashCode);
      for (final MapEntry(:key, :value) in changes.entries) {
        expect(value, isNot(base), reason: key);
        expect(value.hashCode, isNot(base.hashCode), reason: key);
      }
    });

    test('copyWith replaces only the given field', () {
      double field(OMeshGrain grain, String name) => switch (name) {
        'amount' => grain.amount,
        'scatter' => grain.scatter,
        'shadows' => grain.shadows,
        'midtones' => grain.midtones,
        'highlights' => grain.highlights,
        _ => grain.seed.toDouble(),
      };
      for (final MapEntry(key: changed, value: copy) in changes.entries) {
        for (final name in changes.keys) {
          if (name == changed) {
            expect(field(copy, name), isNot(field(base, name)), reason: name);
          } else {
            expect(
              field(copy, name),
              field(base, name),
              reason: '$name after copyWith($changed)',
            );
          }
        }
      }
      expect(base.copyWith(), base);
    });

    group('lerp', () {
      const grain = OMeshGrain(
        amount: 0.2,
        scatter: 10,
        shadows: 1,
        midtones: 0.25,
        highlights: 0,
        seed: 5,
      );

      OMeshGrain lerp(OMeshShader? a, OMeshShader? b, double t) =>
          OMeshShader.lerp(a, b, t)! as OMeshGrain;

      test('interpolates amounts and switches the seed halfway', () {
        const from = OMeshGrain(amount: 0, scatter: 2, seed: 1);
        final early = lerp(from, grain, 0.25);
        expect(early.amount, closeTo(0.05, 1e-9));
        expect(early.scatter, closeTo(4, 1e-9));
        expect(early.seed, 1);
        expect(lerp(from, grain, 0.75).seed, 5);
      });

      test('fades from no grain with the weights and seed of the grain', () {
        for (final off in [
          null,
          OMeshGrain.none,
          OMeshGrain.none.copyWith(shadows: 0, seed: 9),
        ]) {
          for (final t in [0.25, 0.75]) {
            for (final mixed in [
              lerp(off, grain, t),
              lerp(grain, off, 1 - t),
            ]) {
              expect(mixed.amount, closeTo(0.2 * t, 1e-9));
              expect(mixed.scatter, closeTo(10 * t, 1e-9));
              expect(
                mixed.copyWith(amount: grain.amount, scatter: grain.scatter),
                grain,
              );
            }
          }
        }
      });

      test('shrinks again when it is turned off while it grows', () {
        final growing = lerp(null, grain, 0.5);
        final shrinking = lerp(growing, null, 0.5);
        expect(shrinking.amount, closeTo(0.05, 1e-9));
        expect(shrinking.scatter, closeTo(2.5, 1e-9));
        expect(shrinking.shadows, 1);
      });

      test('blends with a shader of the same asset', () {
        final other = OMeshShader.fromAsset(
          grain.asset,
          values: {...grain.values, 'uAmount': 0.4},
        );
        final mixed = OMeshShader.lerp(grain, other, 0.5)!;
        expect(mixed.values['uAmount'], closeTo(0.3, 1e-9));
      });
    });

    test('needs less detail the more it scatters, to a limit', () {
      expect(const OMeshGrain(scatter: 0).detail, isNull);
      final details = [
        for (final scatter in [6.0, 24.0, 900.0])
          OMeshGrain(scatter: scatter).detail!,
      ];
      expect(details[1], lessThan(details[0]));
      expect(details[2], allOf(lessThan(details[1]), greaterThan(0.2)));
    });
  });
}
