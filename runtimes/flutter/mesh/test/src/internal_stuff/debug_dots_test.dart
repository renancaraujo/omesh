import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/internal_stuff.dart';

const _side = 48;
const _radius = 0.8;

/// Two dots away from the pixel grid, two on it, and one on the edge.
final _centers = Float32List.fromList([
  4.3, 5.7, 10.5, 3.2, //
  8, 12, 12.5, 12.5, //
  0, 9, //
]);

/// The alpha of each pixel of what [paint] draws at [dpr].
Future<Uint8List> _alphas(
  WidgetTester tester,
  double dpr,
  void Function(Canvas canvas) paint,
) async {
  final recorder = PictureRecorder();
  paint(Canvas(recorder)..scale(dpr));
  final picture = recorder.endRecording();
  final bytes = await tester.runAsync(() async {
    final image = await picture.toImage(_side, _side);
    final bytes = await image.toByteData();
    image.dispose();
    return bytes!;
  });
  picture.dispose();
  return Uint8List.fromList([
    for (var i = 3; i < bytes!.lengthInBytes; i += 4) bytes.getUint8(i),
  ]);
}

Future<Uint8List> _triangles(
  WidgetTester tester,
  double dpr, {
  double? devicePixelRatio,
}) => _alphas(
  tester,
  dpr,
  (canvas) => paintDotsAsTriangles(
    canvas,
    _centers,
    radius: _radius,
    devicePixelRatio: devicePixelRatio ?? dpr,
  ),
);

void main() {
  group('paintDotsAsTriangles', () {
    for (final dpr in [1.0, 2.0, 3.0]) {
      testWidgets('looks like round points at $dpr', (tester) async {
        final points = await _alphas(
          tester,
          dpr,
          (canvas) => canvas.drawRawPoints(
            PointMode.points,
            _centers,
            Paint()
              ..color = const Color(0xffffffff)
              ..strokeCap = StrokeCap.round
              ..strokeWidth = _radius * 2,
          ),
        );
        final triangles = await _triangles(tester, dpr);

        var most = 0;
        for (var i = 0; i < points.length; i++) {
          most = math.max(most, (points[i] - triangles[i]).abs());
        }
        expect(points.reduce(math.max), greaterThan(200));
        expect(most, lessThan(64));
      });
    }

    testWidgets('takes a pixel ratio that is not usable as 1', (tester) async {
      final one = await _triangles(tester, 1);
      for (final ratio in [0.0, -1.0, double.nan, double.infinity]) {
        expect(
          await _triangles(tester, 1, devicePixelRatio: ratio),
          one,
          reason: '$ratio',
        );
      }
    });

    testWidgets('paints nothing without dots', (tester) async {
      final alphas = await _alphas(
        tester,
        1,
        (canvas) => paintDotsAsTriangles(
          canvas,
          Float32List(0),
          radius: _radius,
          devicePixelRatio: 1,
        ),
      );
      expect(alphas.every((alpha) => alpha == 0), isTrue);
    });
  });
}
