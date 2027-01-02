import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/mesh.dart';

void main() {
  group('$OMeshRenderSettings', () {
    test('has no setting by default', () {
      const settings = OMeshRenderSettings();

      expect(settings.tessellation, isNull);
      expect(settings.dither, isNull);
      expect(settings.grain, isNull);
    });

    test('rejects a tessellation below the minimum', () {
      for (final bad in [0, -1]) {
        expect(
          () => OMeshRenderSettings(tessellation: bad),
          throwsAssertionError,
        );
      }
    });

    test('is equal to settings with the same values', () {
      OMeshRenderSettings settings({
        int? tessellation = 14,
        bool? dither = false,
        double amount = 0.1,
      }) => OMeshRenderSettings(
        tessellation: tessellation,
        dither: dither,
        grain: OMeshGrain(amount: amount),
      );

      expect(settings(), settings());
      expect(settings().hashCode, settings().hashCode);
      for (final other in [
        settings(tessellation: 15),
        settings(tessellation: null),
        settings(dither: true),
        settings(dither: null),
        settings(amount: 0.2),
        const OMeshRenderSettings(tessellation: 14, dither: false),
      ]) {
        expect(other, isNot(settings()));
      }
    });

    test('describes itself', () {
      expect(
        const OMeshRenderSettings(tessellation: 14, dither: true).toString(),
        'OMeshRenderSettings(tessellation: 14, dither: true, grain: null)',
      );
    });
  });
}
