import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/mesh.dart';

void main() {
  group('$OMeshScatter', () {
    test('defaults enable scatter with amount 12 and seed 0', () {
      const scatter = OMeshScatter();
      expect(scatter.amount, 12);
      expect(scatter.seed, 0);
      expect(scatter.isActive, isTrue);
    });

    test('none disables scatter', () {
      expect(OMeshScatter.none.amount, 0);
      expect(OMeshScatter.none.seed, 0);
      expect(OMeshScatter.none.isActive, isFalse);
    });

    test('rejects negative amount or seed', () {
      expect(() => OMeshScatter(amount: -1), throwsAssertionError);
      expect(() => OMeshScatter(seed: -1), throwsAssertionError);
    });

    test('copyWith replaces only provided fields', () {
      const base = OMeshScatter(amount: 8, seed: 3);
      expect(base.copyWith(), base);
      expect(
        base.copyWith(amount: 20),
        const OMeshScatter(amount: 20, seed: 3),
      );
      expect(base.copyWith(seed: 9), const OMeshScatter(amount: 8, seed: 9));
    });

    test('lerp interpolates amount and switches seed at halfway', () {
      expect(OMeshScatter.lerp(null, null, 0.5), isNull);

      const a = OMeshScatter(amount: 4, seed: 1);
      const b = OMeshScatter(amount: 14, seed: 9);

      expect(OMeshScatter.lerp(a, a, 0.5), same(a));
      expect(
        OMeshScatter.lerp(a, b, 0.25),
        const OMeshScatter(amount: 6.5, seed: 1),
      );
      expect(
        OMeshScatter.lerp(a, b, 0.5),
        const OMeshScatter(amount: 9, seed: 9),
      );
      expect(
        OMeshScatter.lerp(null, b, 0.5),
        const OMeshScatter(amount: 7, seed: 9),
      );
      expect(
        OMeshScatter.lerp(a, null, 0.5),
        const OMeshScatter(amount: 2),
      );
      // Overshoot below zero clamps to 0 instead of throwing.
      expect(
        OMeshScatter.lerp(a, b, -1),
        const OMeshScatter(amount: 0, seed: 1),
      );
    });

    test('equality, hashCode and toString', () {
      const a = OMeshScatter(amount: 10, seed: 2);
      const b = OMeshScatter(amount: 10, seed: 2);
      const c = OMeshScatter(amount: 10, seed: 3);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
      expect(a.toString(), 'OMeshScatter(amount: 10.0, seed: 2)');
    });
  });
}
