import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/mesh.dart';

const _black = Color(0xff000000);
const _white = Color(0xffffffff);
const _red = Color(0xffff0000);
const _blue = Color(0xff0000ff);

/// Black to white from left to right, one level per pixel over 256 pixels,
/// with no easing, so a color lookup moved by n pixels changes the value
/// by about n levels.
final OMeshRect _ramp = OMeshRect(
  width: 2,
  height: 2,
  colorSpace: OMeshColorSpace.linear,
  smoothColors: false,
  vertices: [
    (0.0, 0.0).v, (1.0, 0.0).v, //
    (0.0, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [_black, _white, _black, _white],
);

/// Asymmetric 3x3 mesh for testing exact identity when scatter is off and
/// boundary clamping across internal patch edges.
final OMeshRect _asymmetric = OMeshRect(
  width: 3,
  height: 3,
  vertices: [
    (0.0, 0.0).v, (0.5, 0.0).v, (1.0, 0.0).v, //
    (0.0, 0.5).v, (0.65, 0.3).v, (1.0, 0.5).v, //
    (0.0, 1.0).v, (0.5, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0xffff3b30), Color(0xffffcc00), Color(0xff34c759), //
    Color(0xff5856d6), Color(0xffffffff), Color(0xff00c7be), //
    Color(0xff000000), Color(0xffaf52de), Color(0xff007aff), //
  ],
);

const _rampRect = Rect.fromLTWH(0, 0, 256, 16);

class _Pixels {
  _Pixels(this.width, this.height, this.bytes);

  final int width;
  final int height;
  final Uint8List bytes;

  int red(int x, int y) => bytes[(y * width + x) * 4];
  int green(int x, int y) => bytes[(y * width + x) * 4 + 1];
  int blue(int x, int y) => bytes[(y * width + x) * 4 + 2];

  int maxDifference(_Pixels other) {
    expect(other.bytes.length, bytes.length);
    var max = 0;
    for (var i = 0; i < bytes.length; i++) {
      max = math.max(max, (bytes[i] - other.bytes[i]).abs());
    }
    return max;
  }
}

double _mean(List<double> values) =>
    values.reduce((a, b) => a + b) / values.length;

double _std(List<double> values) {
  final mean = _mean(values);
  final squares = values.map((v) => (v - mean) * (v - mean));
  return math.sqrt(squares.reduce((a, b) => a + b) / values.length);
}

double _correlation(List<double> a, List<double> b) {
  final ma = _mean(a);
  final mb = _mean(b);
  var ab = 0.0;
  var aa = 0.0;
  var bb = 0.0;
  for (var i = 0; i < a.length; i++) {
    ab += (a[i] - ma) * (b[i] - mb);
    aa += (a[i] - ma) * (a[i] - ma);
    bb += (b[i] - mb) * (b[i] - mb);
  }
  return ab / math.sqrt(aa * bb);
}

List<double> _rampShifts(_Pixels scattered, _Pixels plain) => [
      for (var y = 2; y < scattered.height - 2; y++)
        for (var x = 20; x < scattered.width - 20; x++)
          (scattered.red(x, y) - plain.red(x, y)).toDouble(),
    ];

Future<_Pixels> _paint(
  WidgetTester tester,
  OMeshShaderProvider provider,
  OMeshRect mesh, {
  OMeshScatter? scatter,
  Rect rect = const Rect.fromLTWH(0, 0, 64, 64),
  int tessellation = 8,
}) async {
  final painter = OMeshRectPaint(
    shaderProvider: provider,
    meshRect: mesh,
    tessellation: tessellation,
    debugMode: null,
    scatter: scatter,
  );
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), rect);
  final picture = recorder.endRecording();
  final image = (await tester.runAsync(
    () => picture.toImage(rect.right.round(), rect.bottom.round()),
  ))!;
  picture.dispose();
  final data = await tester.runAsync(image.toByteData);
  final pixels = _Pixels(image.width, image.height, data!.buffer.asUint8List());
  image.dispose();
  return pixels;
}

Future<_Pixels> _renderWidget(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(256, 16),
}) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    Center(
      child: RepaintBoundary(
        key: key,
        child: SizedBox.fromSize(size: size, child: child),
      ),
    ),
  );
  final pixels = await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final data = await image.toByteData();
    final result = _Pixels(
      image.width,
      image.height,
      data!.buffer.asUint8List(),
    );
    image.dispose();
    return result;
  });
  return pixels!;
}

void main() {
  late OMeshShaderProvider provider;

  Future<void> ensureLoaded(WidgetTester tester) async {
    provider = (await tester.runAsync(OMeshShaderProvider.load))!;
  }

  group('scatter rendering', () {
    testWidgets('null, none and zero amount paint identically', (t) async {
      await ensureLoaded(t);
      final plain = await _paint(t, provider, _asymmetric);
      for (final scatter in const [
        OMeshScatter.none,
        OMeshScatter(amount: 0, seed: 123),
      ]) {
        final off = await _paint(t, provider, _asymmetric, scatter: scatter);
        expect(off.maxDifference(plain), 0, reason: '$scatter');
      }
    });

    testWidgets('moves color lookups by up to amount pixels', (t) async {
      await ensureLoaded(t);
      final plain = await _paint(t, provider, _ramp, rect: _rampRect);
      final scattered = await _paint(
        t,
        provider,
        _ramp,
        rect: _rampRect,
        scatter: const OMeshScatter(),
      );
      final shifts = _rampShifts(scattered, plain);
      // Triangular jitter peaking at 12 has a standard deviation of 12 / sqrt(6).
      expect(_std(shifts), closeTo(12 / math.sqrt(6), 0.8));
      expect(_mean(shifts).abs(), lessThan(0.5));
      final largest = shifts.map((s) => s.abs()).reduce(math.max);
      expect(largest, inInclusiveRange(9, 13));
    });

    testWidgets('different seeds produce uncorrelated patterns', (t) async {
      await ensureLoaded(t);
      final plain = await _paint(t, provider, _ramp, rect: _rampRect);
      final a = await _paint(
        t,
        provider,
        _ramp,
        rect: _rampRect,
        scatter: const OMeshScatter(),
      );
      final b = await _paint(
        t,
        provider,
        _ramp,
        rect: _rampRect,
        scatter: const OMeshScatter(seed: 7),
      );
      final correlation = _correlation(
        _rampShifts(a, plain),
        _rampShifts(b, plain),
      );
      expect(correlation.abs(), lessThan(0.1));
    });

    testWidgets('seeds 997 apart produce the same pattern', (t) async {
      await ensureLoaded(t);
      final a = await _paint(
        t,
        provider,
        _ramp,
        rect: _rampRect,
        scatter: const OMeshScatter(seed: 5),
      );
      final b = await _paint(
        t,
        provider,
        _ramp,
        rect: _rampRect,
        scatter: const OMeshScatter(seed: 5 + 997),
      );
      expect(a.maxDifference(b), 0);
    });

    testWidgets('does not extrapolate colors past patch boundaries', (t) async {
      await ensureLoaded(t);
      final redBlue = OMeshRect(
        width: 2,
        height: 2,
        colorSpace: OMeshColorSpace.linear,
        smoothColors: false,
        vertices: [
          (0.0, 0.0).v, (1.0, 0.0).v, //
          (0.0, 1.0).v, (1.0, 1.0).v, //
        ],
        colors: const [_red, _blue, _red, _blue],
      );
      final scattered = await _paint(
        t,
        provider,
        redBlue,
        scatter: const OMeshScatter(amount: 32),
      );
      for (var y = 0; y < scattered.height; y++) {
        for (var x = 0; x < scattered.width; x++) {
          // Green must stay 0 across a pure red-to-blue linear ramp.
          expect(scattered.green(x, y), 0, reason: 'pixel ($x, $y)');
        }
      }
    });

    testWidgets('OMeshRectPaint marks needsRepaint when scatter changes',
        (t) async {
      await ensureLoaded(t);
      final painter = OMeshRectPaint(
        shaderProvider: provider,
        meshRect: _ramp,
        tessellation: 4,
        debugMode: null,
      );
      void painted() {
        final recorder = ui.PictureRecorder();
        painter.paint(Canvas(recorder), const Rect.fromLTWH(0, 0, 8, 8));
        recorder.endRecording().dispose();
        expect(painter.needsRepaint, isFalse);
      }

      painted();
      painter.scatter = const OMeshScatter();
      expect(painter.needsRepaint, isTrue);

      painted();
      painter.scatter = const OMeshScatter();
      expect(painter.needsRepaint, isFalse);

      painter.scatter = const OMeshScatter(amount: 6);
      expect(painter.needsRepaint, isTrue);

      painted();
      painter.scatter = null;
      expect(painter.needsRepaint, isTrue);
    });

    testWidgets('OMeshGradient and AnimatedOMeshGradient forward scatter',
        (t) async {
      await ensureLoaded(t);
      final plain = await _renderWidget(t, OMeshGradient(mesh: _ramp));
      final scattered = await _renderWidget(
        t,
        OMeshGradient(mesh: _ramp, scatter: const OMeshScatter()),
      );
      expect(scattered.maxDifference(plain), greaterThan(5));

      final animated = await _renderWidget(
        t,
        AnimatedOMeshGradient(
          mesh: _ramp,
          duration: const Duration(milliseconds: 100),
          scatter: const OMeshScatter(),
        ),
      );
      expect(animated.maxDifference(scattered), 0);
    });
  });
}
