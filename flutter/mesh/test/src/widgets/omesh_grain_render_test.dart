import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/mesh.dart';

OMeshRect _mesh({
  required List<Color> colors,
  OMeshColorSpace colorSpace = OMeshColorSpace.linear,
  bool smoothColors = true,
  Color? backgroundColor,
}) {
  return OMeshRect(
    width: 2,
    height: 2,
    colorSpace: colorSpace,
    smoothColors: smoothColors,
    backgroundColor: backgroundColor,
    vertices: [
      (0.0, 0.0).v, (1.0, 0.0).v, //
      (0.0, 1.0).v, (1.0, 1.0).v, //
    ],
    colors: colors,
  );
}

OMeshRect _flat(Color color) => _mesh(colors: [color, color, color, color]);

const _black = Color(0xff000000);
const _dark = Color(0xff202020);
const _mid = Color(0xff808080);
const _light = Color(0xffe0e0e0);
const _white = Color(0xffffffff);

/// A 3×3 mesh with a moved centre vertex and different colours in each
/// corner, so a flipped, shifted or wrongly scaled copy does not match.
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

/// Black to white from left to right, one level per pixel over 256 pixels,
/// with no easing, so a colour lookup moved by n pixels changes the value
/// by about n levels.
final OMeshRect _ramp = _mesh(
  smoothColors: false,
  colors: const [_black, _white, _black, _white],
);

const _rampRect = Rect.fromLTWH(0, 0, 256, 16);

/// Grain on every brightness, without scatter.
const _even = OMeshGrain(
  amount: 0.1,
  scatter: 0,
  shadows: 1,
  highlights: 1,
);

/// Grain with negative weights, which the [OMeshGrain] constructor rejects
/// only where asserts run.
class _NegativeWeights implements OMeshGrain {
  const _NegativeWeights();

  @override
  double get amount => 0.2;

  @override
  double get scatter => 0;

  @override
  double get shadows => -1;

  @override
  double get midtones => -1;

  @override
  double get highlights => -1;

  @override
  int get seed => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Pixels {
  _Pixels(this.width, this.height, this.bytes);

  final int width;
  final int height;
  final Uint8List bytes;

  int channel(int x, int y, int c) => bytes[(y * width + x) * 4 + c];

  int red(int x, int y) => channel(x, y, 0);

  /// The largest difference of any channel against [other].
  int maxDifference(_Pixels other) {
    expect(other.bytes.length, bytes.length);
    var max = 0;
    for (var i = 0; i < bytes.length; i++) {
      max = math.max(max, (bytes[i] - other.bytes[i]).abs());
    }
    return max;
  }

  /// The red channel of every pixel, minus [base].
  List<double> redOffsets(int base) => [
        for (var y = 0; y < height; y++)
          for (var x = 0; x < width; x++) (red(x, y) - base).toDouble(),
      ];

  /// The share of aligned [k]×[k] blocks whose pixels all have the same red
  /// value.
  double flatBlockShare(int k) {
    var flat = 0;
    var total = 0;
    for (var by = 0; by + k <= height; by += k) {
      for (var bx = 0; bx + k <= width; bx += k) {
        final first = red(bx, by);
        var same = true;
        for (var y = by; y < by + k && same; y++) {
          for (var x = bx; x < bx + k && same; x++) {
            same = red(x, y) == first;
          }
        }
        if (same) flat++;
        total++;
      }
    }
    return flat / total;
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

Future<_Pixels> _toPixels(WidgetTester tester, ui.Image image) async {
  final data = await tester.runAsync(image.toByteData);
  final pixels = _Pixels(image.width, image.height, data!.buffer.asUint8List());
  image.dispose();
  return pixels;
}

/// Runs [paint] on a canvas of [size] logical pixels, scaled by [dpr], and
/// reads it back at physical resolution.
Future<_Pixels> _record(
  WidgetTester tester,
  Size size,
  double dpr,
  void Function(Canvas canvas) paint,
) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder)..scale(dpr));
  final picture = recorder.endRecording();
  final image = (await tester.runAsync(
    () => picture.toImage(
      (size.width * dpr).round(),
      (size.height * dpr).round(),
    ),
  ))!;
  picture.dispose();
  return await _toPixels(tester, image);
}

/// Paints [mesh] with a new [OMeshRectPaint] into [rect] of a canvas of
/// [canvasSize] logical pixels, scaled by [dpr], and reads it back at
/// physical resolution.
Future<_Pixels> _paint(
  WidgetTester tester,
  OMeshShaderProvider provider,
  OMeshRect mesh, {
  OMeshGrain? grain,
  double dpr = 1,
  Rect rect = const Rect.fromLTWH(0, 0, 64, 64),
  Size? canvasSize,
  int tessellation = 8,
  DebugMode? debugMode,
  bool dither = true,
}) async {
  final painter = OMeshRectPaint(
    shaderProvider: provider,
    meshRect: mesh,
    tessellation: tessellation,
    debugMode: debugMode,
    dither: dither,
    grain: grain,
    devicePixelRatio: dpr,
  );
  final pixels = await _record(
    tester,
    canvasSize ?? Size(rect.right, rect.bottom),
    dpr,
    (canvas) => painter.paint(canvas, rect),
  );
  painter.dispose();
  return pixels;
}

final GlobalKey _boundaryKey = GlobalKey();

Future<_Pixels> _render(
  WidgetTester tester,
  Widget gradient, {
  Size size = const Size(64, 64),
  double pixelRatio = 1,
}) async {
  await tester.pumpWidget(
    Center(
      child: RepaintBoundary(
        key: _boundaryKey,
        child: SizedBox.fromSize(size: size, child: gradient),
      ),
    ),
  );
  final boundary =
      _boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = (await tester.runAsync(
    () => boundary.toImage(pixelRatio: pixelRatio),
  ))!;
  return await _toPixels(tester, image);
}

/// Tracks the images that are alive while [body] runs.
Future<void> _trackImages(
  Future<void> Function(Set<ui.Image> alive, Set<ui.Image> created) body,
) async {
  final previousCreate = ui.Image.onCreate;
  final previousDispose = ui.Image.onDispose;
  final alive = <ui.Image>{};
  final created = <ui.Image>{};
  ui.Image.onCreate = (image) {
    previousCreate?.call(image);
    alive.add(image);
    created.add(image);
  };
  ui.Image.onDispose = (image) {
    previousDispose?.call(image);
    alive.remove(image);
  };
  try {
    await body(alive, created);
  } finally {
    ui.Image.onCreate = previousCreate;
    ui.Image.onDispose = previousDispose;
  }
}

void main() {
  late OMeshShaderProvider provider;

  Future<void> load(WidgetTester tester) async {
    provider = (await tester.runAsync(OMeshShaderProvider.load))!;
    addTearDown(provider.dispose);
    await tester.runAsync(provider.loadGrainShader);
    final shader = provider.createGrainShader();
    expect(shader, isNotNull);
    shader!.dispose();
  }

  group('grain off', () {
    testWidgets('no grain, none and zero amounts paint the same', (t) async {
      await load(t);
      final plain = await _paint(t, provider, _asymmetric);
      for (final grain in const [
        OMeshGrain.none,
        OMeshGrain(amount: 0, scatter: 0, seed: 123),
        OMeshGrain(amount: 0, scatter: 0, shadows: 0, highlights: 3),
      ]) {
        final off = await _paint(t, provider, _asymmetric, grain: grain);
        expect(off.maxDifference(plain), 0, reason: '$grain');
      }
    });
  });

  group('grain pass', () {
    // Zero weights send the mesh through the offscreen image and the grain
    // shader, but add no noise, so the result must match the plain path.
    const zeroWeights = OMeshGrain(
      amount: 0.2,
      scatter: 0,
      shadows: 0,
      midtones: 0,
      highlights: 0,
    );

    for (final dpr in const [1.0, 2.0, 3.0]) {
      testWidgets('draws the same picture as the plain path at ratio $dpr',
          (t) async {
        await load(t);
        const rect = Rect.fromLTWH(13, 7, 60, 50);
        const canvasSize = Size(80, 64);
        final plain = await _paint(
          t,
          provider,
          _asymmetric,
          dpr: dpr,
          rect: rect,
          canvasSize: canvasSize,
        );
        final grained = await _paint(
          t,
          provider,
          _asymmetric,
          grain: zeroWeights,
          dpr: dpr,
          rect: rect,
          canvasSize: canvasSize,
        );
        expect(grained.maxDifference(plain), lessThanOrEqualTo(1));
      });
    }

    for (final (size, dpr) in const [(40.25, 1.0), (61.0, 2.625)]) {
      testWidgets('keeps the last column and row at size $size, ratio $dpr',
          (t) async {
        await load(t);
        final rect = Rect.fromLTWH(0, 0, size, size);
        final canvasSize = Size.square(size.ceilToDouble() + 2);
        final plain = await _paint(
          t,
          provider,
          _flat(_white),
          dpr: dpr,
          rect: rect,
          canvasSize: canvasSize,
        );
        final grained = await _paint(
          t,
          provider,
          _flat(_white),
          grain: zeroWeights,
          dpr: dpr,
          rect: rect,
          canvasSize: canvasSize,
        );
        expect(grained.maxDifference(plain), lessThanOrEqualTo(1));
      });
    }

    testWidgets('keeps alpha and translucent colours', (t) async {
      await load(t);
      final mesh = _mesh(
        colors: const [
          Color(0x40ff0000), Color(0x8000ff00), //
          Color(0xc00000ff), Color(0x00000000), //
        ],
      );
      final plain = await _paint(t, provider, mesh);
      final grained = await _paint(t, provider, mesh, grain: zeroWeights);
      expect(grained.maxDifference(plain), lessThanOrEqualTo(1));

      final noisy = await _paint(t, provider, mesh, grain: _even);
      for (var i = 3; i < noisy.bytes.length; i += 4) {
        expect(noisy.bytes[i], plain.bytes[i]);
      }
    });
    for (final colorSpace in [
      OMeshColorSpace.oklab,
      OMeshColorSpace.lab,
      OMeshColorSpace.xyY,
    ]) {
      testWidgets('keeps the colours of translucent $colorSpace', (t) async {
        await load(t);
        // Mixing these in $colorSpace gives premultiplied red above alpha.
        final mesh = _mesh(
          colorSpace: colorSpace,
          colors: const [
            Color(0x80ff0000), Color(0x80ffffff), //
            Color(0x80ff8000), Color(0x80ffff00), //
          ],
        );
        final plain = await _paint(t, provider, mesh);
        final overAlpha = [
          for (var i = 0; i < plain.bytes.length; i += 4)
            if (plain.bytes[i] > plain.bytes[i + 3]) i,
        ];
        expect(overAlpha, isNotEmpty);
        final grained = await _paint(t, provider, mesh, grain: zeroWeights);
        expect(grained.maxDifference(plain), lessThanOrEqualTo(1));
      });
    }
  });

  group('grain amount', () {
    testWidgets('sets the size of the noise', (t) async {
      await load(t);
      final small = await _paint(
        t,
        provider,
        _flat(_mid),
        grain: _even.copyWith(amount: 0.05),
      );
      final large = await _paint(
        t,
        provider,
        _flat(_mid),
        grain: _even.copyWith(amount: 0.1),
      );
      // Triangular noise peaking at amount × 255 has a standard deviation
      // of amount × 255 / √6.
      final smallOffsets = small.redOffsets(0x80);
      final largeOffsets = large.redOffsets(0x80);
      expect(_std(smallOffsets), closeTo(0.05 * 255 / math.sqrt(6), 0.8));
      expect(_std(largeOffsets), closeTo(0.1 * 255 / math.sqrt(6), 1.2));
      expect(_mean(smallOffsets).abs(), lessThan(0.5));
      expect(_mean(largeOffsets).abs(), lessThan(0.5));
    });

    testWidgets('adds the same noise to red, green and blue', (t) async {
      await load(t);
      final pixels = await _paint(t, provider, _flat(_mid), grain: _even);
      for (var i = 0; i < pixels.bytes.length; i += 4) {
        expect(pixels.bytes[i + 1], pixels.bytes[i]);
        expect(pixels.bytes[i + 2], pixels.bytes[i]);
      }
    });
  });

  group('grain weights', () {
    // Dither off, so the noise measured is grain alone.
    Future<double> noise(WidgetTester t, Color color, OMeshGrain grain) async {
      final pixels = await _paint(
        t,
        provider,
        _flat(color),
        grain: grain,
        dither: false,
      );
      return _std(pixels.redOffsets((color.r * 255).round()));
    }

    const only = OMeshGrain(
      amount: 0.1,
      scatter: 0,
      shadows: 0,
      midtones: 0,
      highlights: 0,
    );

    testWidgets('shadows act on dark colours only', (t) async {
      await load(t);
      final grain = only.copyWith(shadows: 1);
      expect(await noise(t, _dark, grain), greaterThan(5));
      expect(await noise(t, _light, grain), 0);
    });

    testWidgets('highlights act on light colours only', (t) async {
      await load(t);
      final grain = only.copyWith(highlights: 1);
      expect(await noise(t, _light, grain), greaterThan(5));
      expect(await noise(t, _dark, grain), 0);
    });

    testWidgets('midtones act on middle grey, not on black or white',
        (t) async {
      await load(t);
      final grain = only.copyWith(midtones: 1);
      expect(await noise(t, _mid, grain), greaterThan(5));
      expect(await noise(t, _black, grain), 0);
      expect(await noise(t, _white, grain), 0);
    });
  });

  group('grain at black and white', () {
    const heavy = OMeshGrain(
      amount: 0.2,
      scatter: 0,
      shadows: 1,
      highlights: 1,
    );

    // Dither off, so what is measured is grain alone.
    Future<_Pixels> tile(WidgetTester t, Color color) => _paint(
          t,
          provider,
          _flat(color),
          grain: heavy,
          dither: false,
          rect: const Rect.fromLTWH(0, 0, 128, 128),
        );

    List<double> channel(_Pixels pixels, int c, int input) => [
          for (var y = 0; y < pixels.height; y++)
            for (var x = 0; x < pixels.width; x++)
              (pixels.channel(x, y, c) - input).toDouble(),
        ];

    int level(Color color, int c) =>
        ([color.r, color.g, color.b][c] * 255).round();

    testWidgets('keeps the average colour', (t) async {
      await load(t);
      for (final color in const [
        _black,
        _white,
        Color(0xffff0000),
        Color(0xffff3b30),
        Color(0xff0a0c28),
        Color(0xffffd1dc),
      ]) {
        final pixels = await tile(t, color);
        for (var c = 0; c < 3; c++) {
          expect(
            _mean(channel(pixels, c, level(color, c))).abs(),
            lessThan(0.25),
            reason: '$color, channel $c',
          );
        }
      }
    });

    testWidgets('leaves pure black, white and red without grain', (t) async {
      await load(t);
      for (final color in const [_black, _white, Color(0xffff0000)]) {
        final pixels = await tile(t, color);
        for (var c = 0; c < 3; c++) {
          expect(
            _std(channel(pixels, c, level(color, c))),
            0,
            reason: '$color, channel $c',
          );
        }
      }
    });

    testWidgets('limits the grain to the distance from black', (t) async {
      await load(t);
      // Level 16 is closer to black than the grain peak (51 levels), so the
      // grain peaks at 16 levels; level 64 is further, so it keeps all 51.
      final near = await tile(t, const Color(0xff101010));
      final far = await tile(t, const Color(0xff404040));
      expect(_std(channel(near, 0, 16)), closeTo(16 / math.sqrt(6), 1));
      expect(_std(channel(far, 0, 64)), closeTo(51 / math.sqrt(6), 1.2));
    });

    testWidgets('draws no grain with negative weights', (t) async {
      await load(t);
      for (final color in const [_black, _mid, _white]) {
        final pixels = await _paint(
          t,
          provider,
          _flat(color),
          grain: const _NegativeWeights(),
          dither: false,
        );
        expect(
          _std(channel(pixels, 0, level(color, 0))),
          0,
          reason: '$color',
        );
        expect(pixels.red(0, 0), level(color, 0), reason: '$color');
      }
    });
  });

  group('grain seed', () {
    testWidgets('the same seed repeats the pattern', (t) async {
      await load(t);
      final a = await _paint(t, provider, _flat(_mid), grain: _even);
      final b = await _paint(t, provider, _flat(_mid), grain: _even);
      expect(a.maxDifference(b), 0);
    });

    testWidgets('another seed gives an unrelated grain pattern', (t) async {
      await load(t);
      final a = await _paint(t, provider, _flat(_mid), grain: _even);
      final b = await _paint(
        t,
        provider,
        _flat(_mid),
        grain: _even.copyWith(seed: 7),
      );
      final correlation = _correlation(a.redOffsets(0x80), b.redOffsets(0x80));
      expect(correlation.abs(), lessThan(0.1));
    });

    testWidgets('another seed gives an unrelated scatter pattern', (t) async {
      await load(t);
      const scatter = OMeshGrain(amount: 0, scatter: 12);
      final plain = await _paint(t, provider, _ramp, rect: _rampRect);
      final a =
          await _paint(t, provider, _ramp, rect: _rampRect, grain: scatter);
      final b = await _paint(
        t,
        provider,
        _ramp,
        rect: _rampRect,
        grain: scatter.copyWith(seed: 7),
      );
      final correlation = _correlation(
        _rampShifts(a, plain),
        _rampShifts(b, plain),
      );
      expect(correlation.abs(), lessThan(0.1));
    });
  });

  group('grain cells', () {
    for (final dpr in const [2.0, 3.0]) {
      testWidgets('are one physical pixel at ratio $dpr', (t) async {
        await load(t);
        final pixels = await _paint(
          t,
          provider,
          _flat(_mid),
          grain: _even,
          dpr: dpr,
        );
        expect(pixels.flatBlockShare(dpr.toInt()), lessThan(0.05));
      });
    }

    testWidgets('neighbours are not correlated', (t) async {
      await load(t);
      final pixels = await _paint(t, provider, _flat(_mid), grain: _even);
      final left = <double>[];
      final right = <double>[];
      for (var y = 0; y < pixels.height; y++) {
        for (var x = 0; x + 1 < pixels.width; x++) {
          left.add(pixels.red(x, y).toDouble());
          right.add(pixels.red(x + 1, y).toDouble());
        }
      }
      expect(_correlation(left, right).abs(), lessThan(0.1));
    });
  });

  group('grain pattern', () {
    testWidgets('does not repeat along a diagonal', (t) async {
      await load(t);
      const size = 320;
      final pixels = await _paint(
        t,
        provider,
        _flat(_mid),
        grain: _even,
        rect: const Rect.fromLTWH(0, 0, 320, 320),
      );
      double correlationAt(int dx, int dy) {
        final a = <double>[];
        final b = <double>[];
        for (var y = math.max(0, -dy); y < size - math.max(0, dy); y++) {
          for (var x = math.max(0, -dx); x < size - math.max(0, dx); x++) {
            a.add(pixels.red(x, y).toDouble());
            b.add(pixels.red(x + dx, y + dy).toDouble());
          }
        }
        return _correlation(a, b);
      }

      for (final (dx, dy) in const [(97, -97), (194, -194), (97, 97)]) {
        expect(
          correlationAt(dx, dy).abs(),
          lessThan(0.05),
          reason: 'shift ($dx, $dy)',
        );
      }
    });

    testWidgets('gives the first pixel noise like any other at seed 0',
        (t) async {
      await load(t);
      const grain = OMeshGrain(
        amount: 0.2,
        scatter: 0,
        shadows: 1,
        highlights: 1,
      );
      final pixels = await _paint(
        t,
        provider,
        _flat(_mid),
        grain: grain,
        dither: false,
      );
      final darkest = 0x80 - (grain.amount * 255).round();
      expect(pixels.red(0, 0), isNot(darkest));
    });
  });

  group('scatter', () {
    testWidgets('moves colour lookups by up to scatter pixels', (t) async {
      await load(t);
      final plain = await _paint(t, provider, _ramp, rect: _rampRect);
      final scattered = await _paint(
        t,
        provider,
        _ramp,
        rect: _rampRect,
        grain: const OMeshGrain(amount: 0, scatter: 12),
      );
      final shifts = _rampShifts(scattered, plain);
      // Triangular jitter peaking at 12 has a standard deviation of 12 / √6.
      expect(_std(shifts), closeTo(12 / math.sqrt(6), 0.8));
      expect(_mean(shifts).abs(), lessThan(0.5));
      final largest = shifts.map((s) => s.abs()).reduce(math.max);
      expect(largest, inInclusiveRange(9, 13));
    });
  });

  group('large gradients', () {
    const zeroWeights = OMeshGrain(
      amount: 0.2,
      scatter: 0,
      shadows: 0,
      midtones: 0,
      highlights: 0,
    );

    /// Black at the top to white at the bottom.
    final verticalRamp = _mesh(
      smoothColors: false,
      colors: const [_black, _black, _white, _white],
    );

    Future<(_Pixels, List<ui.Image>)> paintWith(
      WidgetTester t,
      OMeshRect mesh, {
      required Rect rect,
      required Size imageSize,
      required void Function(Canvas) setUp,
      OMeshGrain? grain,
    }) async {
      final painter = OMeshRectPaint(
        shaderProvider: provider,
        meshRect: mesh,
        tessellation: 8,
        debugMode: null,
        grain: grain,
        devicePixelRatio: 3,
      );
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      setUp(canvas);
      final created = <ui.Image>[];
      await _trackImages((alive, all) async {
        painter.paint(canvas, rect);
        created.addAll(all);
      });
      final picture = recorder.endRecording();
      final image = (await t.runAsync(
        () => picture.toImage(
          imageSize.width.round(),
          imageSize.height.round(),
        ),
      ))!;
      picture.dispose();
      final pixels = await _toPixels(t, image);
      painter.dispose();
      return (pixels, created);
    }

    testWidgets('draw a gradient taller than the GPU limit', (t) async {
      await load(t);
      // A 6000-tall gradient at ratio 3, seen through a 100×200 window.
      const rect = Rect.fromLTWH(0, 0, 100, 6000);
      void window(Canvas canvas) => canvas
        ..scale(3)
        ..clipRect(const Rect.fromLTWH(0, 0, 100, 200))
        ..translate(0, -2900);
      final (plain, _) = await paintWith(
        t,
        verticalRamp,
        rect: rect,
        imageSize: const Size(300, 600),
        setUp: window,
      );
      final (grained, created) = await paintWith(
        t,
        verticalRamp,
        rect: rect,
        imageSize: const Size(300, 600),
        setUp: window,
        grain: zeroWeights,
      );
      expect(plain.red(150, 300), inInclusiveRange(100, 155));
      expect(grained.maxDifference(plain), lessThanOrEqualTo(1));
      expect(created.single.height, lessThanOrEqualTo(600 + 1));
    });

    testWidgets('render only the part inside the clip', (t) async {
      await load(t);
      final (_, created) = await paintWith(
        t,
        _asymmetric,
        rect: const Rect.fromLTWH(0, 0, 64, 64),
        imageSize: const Size(192, 192),
        setUp: (canvas) => canvas
          ..scale(3)
          ..clipRect(const Rect.fromLTWH(10, 20, 30, 10)),
        grain: _even,
      );
      final image = created.single;
      expect(image.width, inInclusiveRange(90, 91));
      expect(image.height, inInclusiveRange(30, 31));
    });

    testWidgets('keep the grain fixed to the mesh when the clip moves',
        (t) async {
      await load(t);
      Future<_Pixels> clipped(Rect clip) async {
        final (pixels, _) = await paintWith(
          t,
          _flat(_mid),
          rect: const Rect.fromLTWH(0, 0, 64, 64),
          imageSize: const Size(192, 192),
          setUp: (canvas) => canvas
            ..scale(3)
            ..clipRect(clip),
          grain: _even,
        );
        return pixels;
      }

      final full = await clipped(const Rect.fromLTWH(0, 0, 64, 64));
      final part = await clipped(const Rect.fromLTWH(16, 8, 32, 40));
      for (var y = 8 * 3; y < 48 * 3; y++) {
        for (var x = 16 * 3; x < 48 * 3; x++) {
          expect(part.red(x, y), full.red(x, y), reason: '($x, $y)');
        }
      }
    });

    testWidgets('redraw the image when the clip changes, and only then',
        (t) async {
      await load(t);
      const rect = Rect.fromLTWH(0, 0, 64, 64);
      OMeshRectPaint painter() => OMeshRectPaint(
            shaderProvider: provider,
            meshRect: _asymmetric,
            tessellation: 8,
            debugMode: null,
            grain: _even,
            devicePixelRatio: 3,
          );
      final kept = painter();
      addTearDown(kept.dispose);
      const steps = [
        (Rect.fromLTWH(0, 0, 64, 64), true),
        (Rect.fromLTWH(0, 0, 64, 64), false),
        (Rect.fromLTWH(16, 8, 32, 40), true),
        (Rect.fromLTWH(20, 8, 32, 40), true),
        (Rect.fromLTWH(20, 8, 32, 40), false),
        (Rect.fromLTWH(20, 8, 40, 40), true),
        (Rect.fromLTWH(20, 12, 40, 40), true),
        (Rect.fromLTWH(20, 12, 40, 32), true),
      ];
      await _trackImages((alive, created) async {
        for (final (clip, redraws) in steps) {
          var drawn = 0;
          final pixels = await _record(t, rect.size, 3, (canvas) {
            canvas.clipRect(clip);
            final before = created.length;
            kept.paint(canvas, rect);
            drawn = created.length - before;
          });
          expect(drawn, redraws ? 1 : 0, reason: '$clip');
          final fresh = painter();
          final expected = await _record(t, rect.size, 3, (canvas) {
            canvas.clipRect(clip);
            fresh.paint(canvas, rect);
          });
          fresh.dispose();
          expect(pixels.maxDifference(expected), 0, reason: '$clip');
        }
      });
    });

    testWidgets('cap the image and stretch it smoothly', (t) async {
      await load(t);
      const rect = Rect.fromLTWH(0, 0, 4, 4000);
      // Alternating black and white rows, steep enough that sampling the
      // stretched image without blending shows steps.
      const rows = 40;
      final stripes = OMeshRect(
        width: 2,
        height: rows,
        colorSpace: OMeshColorSpace.linear,
        smoothColors: false,
        vertices: [
          for (var i = 0; i < rows; i++) ...[
            (0.0, i / (rows - 1)).v,
            (1.0, i / (rows - 1)).v,
          ],
        ],
        colors: [
          for (var i = 0; i < rows; i++) ...[
            if (i.isEven) _black else _white,
            if (i.isEven) _black else _white,
          ],
        ],
      );
      final (plain, _) = await paintWith(
        t,
        stripes,
        rect: rect,
        imageSize: const Size(12, 12000),
        setUp: (canvas) => canvas.scale(3),
      );
      final (grained, created) = await paintWith(
        t,
        stripes,
        rect: rect,
        imageSize: const Size(12, 12000),
        setUp: (canvas) => canvas.scale(3),
        grain: zeroWeights,
      );
      expect(plain.red(6, 6000), isNot(plain.red(6, 6030)));
      expect(created.single.height, lessThanOrEqualTo(4096));
      var total = 0;
      for (var i = 0; i < plain.bytes.length; i += 4) {
        total += (grained.bytes[i] - plain.bytes[i]).abs();
      }
      final meanDifference = total / (plain.bytes.length / 4);
      expect(grained.maxDifference(plain), lessThanOrEqualTo(2));
      expect(meanDifference, lessThan(0.3));
    });

    // One logical pixel less keeps the capped image at the same size and
    // position, and only changes how far it is stretched.
    for (final (rect, clip) in const [
      (Rect.fromLTWH(0, 0, 4, 4000), Rect.fromLTWH(0, 0, 4, 3999)),
      (Rect.fromLTWH(0, 0, 4000, 4), Rect.fromLTWH(0, 0, 3999, 4)),
    ]) {
      testWidgets('redraw a capped image when its stretch changes, $rect',
          (t) async {
        await load(t);
        OMeshRectPaint painter() => OMeshRectPaint(
              shaderProvider: provider,
              meshRect: _asymmetric,
              tessellation: 8,
              debugMode: null,
              grain: _even,
              devicePixelRatio: 3,
            );
        final kept = painter();
        addTearDown(kept.dispose);
        await _trackImages((alive, created) async {
          for (final (clip, redraws) in [(rect, true), (clip, true)]) {
            var drawn = 0;
            final pixels = await _record(t, rect.size, 3, (canvas) {
              canvas.clipRect(clip);
              final before = created.length;
              kept.paint(canvas, rect);
              drawn = created.length - before;
            });
            expect(drawn, redraws ? 1 : 0, reason: '$clip');
            final fresh = painter();
            final expected = await _record(t, rect.size, 3, (canvas) {
              canvas.clipRect(clip);
              fresh.paint(canvas, rect);
            });
            fresh.dispose();
            expect(pixels.maxDifference(expected), 0, reason: '$clip');
          }
        });
      });
    }
  });

  group('$OMeshRectPaint', () {
    testWidgets('a grain or ratio change asks for a repaint', (t) async {
      await load(t);
      final painter = OMeshRectPaint(
        shaderProvider: provider,
        meshRect: _flat(_mid),
        tessellation: 4,
        debugMode: null,
      );
      void painted() {
        final recorder = ui.PictureRecorder();
        painter.paint(Canvas(recorder), const Rect.fromLTWH(0, 0, 4, 4));
        recorder.endRecording().dispose();
        expect(painter.needsRepaint, isFalse);
      }

      painted();
      painter.grain = const OMeshGrain();
      expect(painter.needsRepaint, isTrue);

      painted();
      painter.grain = const OMeshGrain(scatter: 3);
      expect(painter.needsRepaint, isTrue);

      painted();
      painter.grain = const OMeshGrain(scatter: 3);
      expect(painter.needsRepaint, isFalse);

      painter.devicePixelRatio = 2;
      expect(painter.needsRepaint, isTrue);
      painter.dispose();
    });

    testWidgets('frees the previous offscreen image when it draws a new one',
        (t) async {
      await load(t);
      await _trackImages((alive, created) async {
        final painter = OMeshRectPaint(
          shaderProvider: provider,
          meshRect: _flat(_mid),
          tessellation: 4,
          debugMode: null,
          grain: _even,
        );
        for (var i = 0; i < 3; i++) {
          final recorder = ui.PictureRecorder();
          painter.paint(Canvas(recorder), Rect.fromLTWH(0, 0, 16.0 + i, 16));
          recorder.endRecording().dispose();
        }
        expect(created, hasLength(3));
        expect(alive, hasLength(1));

        painter.dispose();
        expect(alive, isEmpty);
      });
    });

    testWidgets('keeps the offscreen image until something in it changes',
        (t) async {
      await load(t);
      const canvasSize = Size(80, 80);
      var mesh = _asymmetric;
      var tessellation = 8;
      DebugMode? debugMode;
      var dither = true;
      var grain = const OMeshGrain(
        amount: 0.1,
        scatter: 2,
        shadows: 1,
        highlights: 1,
      );
      var rect = const Rect.fromLTWH(0, 0, 64, 64);
      var dpr = 1.0;
      final painter = OMeshRectPaint(
        shaderProvider: provider,
        meshRect: mesh,
        tessellation: tessellation,
        debugMode: debugMode,
        grain: grain,
      );
      addTearDown(painter.dispose);

      // Each step changes the painter, then checks whether the next paint
      // draws a new offscreen image, and that it paints the same as a new
      // painter with the same settings.
      final steps = <(String, void Function(), bool)>[
        ('first paint', () {}, true),
        ('no change', () {}, false),
        (
          'amount',
          () => painter.grain = grain = grain.copyWith(amount: 0.2),
          false
        ),
        (
          'weights',
          () => painter.grain = grain = grain.copyWith(
                shadows: 0.5,
                midtones: 0.3,
                highlights: 0.8,
              ),
          false,
        ),
        ('position', () => rect = rect.shift(const Offset(8, 8)), false),
        ('same grain again', () => painter.grain = grain.copyWith(), false),
        (
          'scatter',
          () => painter.grain = grain = grain.copyWith(scatter: 4),
          true
        ),
        ('seed', () => painter.grain = grain = grain.copyWith(seed: 7), true),
        ('mesh', () => painter.meshRect = mesh = _ramp, true),
        ('tessellation', () => painter.tessellation = tessellation = 3, true),
        (
          'debug mode',
          () => painter.debugMode = debugMode = DebugMode.dots,
          false,
        ),
        ('size', () => rect = const Rect.fromLTWH(8, 8, 48, 40), true),
        ('pixel ratio', () => painter.devicePixelRatio = dpr = 2, true),
        ('dither', () => painter.dither = dither = false, true),
        (
          'scatter off',
          () => painter.grain = grain = grain.copyWith(scatter: 0),
          true
        ),
        (
          'seed with scatter off',
          () => painter.grain = grain = grain.copyWith(seed: 9),
          false
        ),
        ('markNeedsRepaint', painter.markNeedsRepaint, true),
      ];

      await _trackImages((alive, created) async {
        for (final (name, change, redraws) in steps) {
          change();
          var drawn = 0;
          final pixels = await _record(t, canvasSize, dpr, (canvas) {
            final before = created.length;
            painter.paint(canvas, rect);
            drawn = created.length - before;
          });
          expect(drawn, redraws ? 1 : 0, reason: name);
          final fresh = await _paint(
            t,
            provider,
            mesh,
            grain: grain,
            dpr: dpr,
            rect: rect,
            canvasSize: canvasSize,
            tessellation: tessellation,
            debugMode: debugMode,
            dither: dither,
          );
          expect(pixels.maxDifference(fresh), 0, reason: name);
        }
      });
    });

    testWidgets('paints the debug dots over the grain', (t) async {
      await load(t);
      Future<_Pixels> paint(
        Color color, {
        OMeshGrain? grain,
        DebugMode? debugMode,
      }) =>
          _paint(
            t,
            provider,
            _flat(color),
            grain: grain,
            dpr: 4,
            rect: const Rect.fromLTWH(0, 0, 32, 32),
            tessellation: 4,
            debugMode: debugMode,
            dither: false,
          );
      const grain = OMeshGrain(
        amount: 0.2,
        scatter: 0,
        shadows: 1,
        highlights: 1,
      );
      final grained = await paint(_mid, grain: grain);
      final dotted = await paint(_mid, grain: grain, debugMode: DebugMode.dots);

      // Where the dots are: a dot inverts the dark mesh under it.
      final dots = await paint(_dark, debugMode: DebugMode.dots);
      const outside = 0x20;
      const inside = 255 - outside;
      var inDots = 0;
      var wrongInDots = 0;
      var wrongOutside = 0;
      for (var y = 0; y < dots.height; y++) {
        for (var x = 0; x < dots.width; x++) {
          final dot = dots.red(x, y);
          final withDots = dotted.red(x, y);
          final withoutDots = grained.red(x, y);
          if (dot == outside && withDots != withoutDots) {
            wrongOutside++;
          } else if (dot == inside) {
            inDots++;
            if ((withDots - (255 - withoutDots)).abs() > 1) wrongInDots++;
          }
        }
      }
      expect(inDots, greaterThan(100));
      expect(wrongInDots, 0);
      expect(wrongOutside, 0);
    });

    testWidgets('paints an infinite rect without grain', (t) async {
      await load(t);
      for (final grain in const [null, OMeshGrain()]) {
        final painter = OMeshRectPaint(
          shaderProvider: provider,
          meshRect: _flat(_mid),
          tessellation: 4,
          debugMode: null,
          grain: grain,
        );
        final recorder = ui.PictureRecorder();
        expect(
          () => painter.paint(
            Canvas(recorder),
            const Rect.fromLTWH(0, 0, double.infinity, 10),
          ),
          returnsNormally,
          reason: '$grain',
        );
        recorder.endRecording().dispose();
        painter.dispose();
      }
    });

    testWidgets('paints without grain at a pixel ratio that is not above 0',
        (t) async {
      await load(t);
      const rect = Rect.fromLTWH(0, 0, 16, 16);
      final plain = await _paint(
        t,
        provider,
        _flat(_mid),
        rect: rect,
        dither: false,
      );
      for (final ratio in const [
        double.nan,
        double.infinity,
        double.negativeInfinity,
        0.0,
        -2.0,
      ]) {
        final painter = OMeshRectPaint(
          shaderProvider: provider,
          meshRect: _flat(_mid),
          tessellation: 8,
          debugMode: null,
          dither: false,
          grain: _even,
          devicePixelRatio: ratio,
        );
        final pixels = await _record(
          t,
          rect.size,
          1,
          (canvas) => painter.paint(canvas, rect),
        );
        expect(pixels.maxDifference(plain), 0, reason: '$ratio');
        painter.dispose();
      }
    });

    testWidgets('frees the offscreen image when grain is turned off',
        (t) async {
      await load(t);
      await _trackImages((alive, created) async {
        final painter = OMeshRectPaint(
          shaderProvider: provider,
          meshRect: _flat(_mid),
          tessellation: 4,
          debugMode: null,
          grain: _even,
        );
        void paint() {
          final recorder = ui.PictureRecorder();
          painter.paint(Canvas(recorder), const Rect.fromLTWH(0, 0, 16, 16));
          recorder.endRecording().dispose();
        }

        paint();
        expect(alive, hasLength(1));

        painter.grain = null;
        paint();
        expect(alive, isEmpty);

        painter
          ..grain = _even
          ..dispose();
      });
    });

    testWidgets('holds its grain shader only while it holds the image',
        (t) async {
      await load(t);
      final painter = OMeshRectPaint(
        shaderProvider: provider,
        meshRect: _flat(_mid),
        tessellation: 4,
        debugMode: null,
        grain: _even,
      );
      void paint() {
        final recorder = ui.PictureRecorder();
        painter.paint(Canvas(recorder), const Rect.fromLTWH(0, 0, 16, 16));
        recorder.endRecording().dispose();
      }

      expect(painter.debugHasGrainShader, isFalse);
      paint();
      expect(painter.debugHasGrainShader, isTrue);

      painter.grain = null;
      paint();
      expect(painter.debugHasGrainShader, isFalse);

      painter.grain = _even;
      paint();
      expect(painter.debugHasGrainShader, isTrue);

      painter.dispose();
      expect(painter.debugHasGrainShader, isFalse);
    });

    testWidgets('paint after dispose fails an assertion', (t) async {
      await load(t);
      final painter = OMeshRectPaint(
        shaderProvider: provider,
        meshRect: _flat(_mid),
        tessellation: 4,
        debugMode: null,
        grain: _even,
      )..dispose();
      final recorder = ui.PictureRecorder();
      expect(
        () => painter.paint(
          Canvas(recorder),
          const Rect.fromLTWH(0, 0, 16, 16),
        ),
        throwsAssertionError,
      );
      recorder.endRecording().dispose();
    });

    testWidgets('dispose works without painting', (t) async {
      await load(t);
      final painter = OMeshRectPaint(
        shaderProvider: provider,
        meshRect: _flat(_mid),
        tessellation: 4,
        debugMode: null,
        grain: const OMeshGrain(),
        devicePixelRatio: 2,
      );
      expect(painter.dispose, returnsNormally);
    });
  });

  group('$OMeshGradient grain', () {
    testWidgets('uses the device pixel ratio for grain cells', (t) async {
      await load(t);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.resetDevicePixelRatio);
      final pixels = await _render(
        t,
        OMeshGradient(mesh: _flat(_mid), grain: _even),
        pixelRatio: 2,
      );
      expect(pixels.flatBlockShare(2), lessThan(0.05));
    });

    testWidgets('repaints when grain changes in place', (t) async {
      await load(t);
      Widget gradient(OMeshGrain? grain) => OMeshGradient(
            key: const ValueKey('g'),
            mesh: _flat(_mid),
            grain: grain,
          );
      final plain = await _render(t, gradient(null));
      final grained = await _render(t, gradient(_even));
      final back = await _render(t, gradient(null));
      expect(grained.maxDifference(plain), greaterThan(0));
      expect(back.maxDifference(plain), 0);
    });

    testWidgets('frees its offscreen image when removed', (t) async {
      await load(t);
      await _trackImages((alive, created) async {
        await t.pumpWidget(
          Center(
            child: SizedBox.square(
              dimension: 32,
              child: OMeshGradient(mesh: _flat(_mid), grain: _even),
            ),
          ),
        );
        expect(created, isNotEmpty);
        await t.pumpWidget(const SizedBox());
        expect(alive, isEmpty);
      });
    });
  });

  group('$AnimatedOMeshGradient grain', () {
    testWidgets('passes grain to the painter', (t) async {
      await load(t);
      final pixels = await _render(
        t,
        AnimatedOMeshGradient(
          mesh: _flat(_mid),
          duration: const Duration(milliseconds: 100),
          grain: _even,
        ),
      );
      expect(_std(pixels.redOffsets(0x80)), greaterThan(5));
    });

    testWidgets('animates to a new grain', (t) async {
      await load(t);
      const from = OMeshGrain(amount: 0.1, scatter: 0);
      const to = OMeshGrain(amount: 0.2, scatter: 8, shadows: 1, seed: 3);
      Widget gradient(OMeshGrain? grain) => Center(
            child: SizedBox.square(
              dimension: 32,
              child: AnimatedOMeshGradient(
                mesh: _flat(_mid),
                duration: const Duration(milliseconds: 100),
                grain: grain,
              ),
            ),
          );
      OMeshGrain? shown() =>
          t.widget<OMeshGradient>(find.byType(OMeshGradient)).grain;

      await t.pumpWidget(gradient(from));
      expect(shown(), from);

      await t.pumpWidget(gradient(to));
      await t.pump(const Duration(milliseconds: 50));
      expect(shown(), OMeshGrain.lerp(from, to, 0.5));
      await t.pump(const Duration(milliseconds: 50));
      expect(shown(), to);

      await t.pumpWidget(gradient(null));
      await t.pump(const Duration(milliseconds: 50));
      expect(shown(), OMeshGrain.lerp(to, null, 0.5));
      await t.pump(const Duration(milliseconds: 50));
      expect(shown(), OMeshGrain.none);
    });
  });
}

/// How far each pixel's colour lookup moved, in pixels, for the [_ramp]
/// mesh: the difference against the [plain] picture, left and right edges
/// and top and bottom rows skipped, where lookups are clamped to the patch.
List<double> _rampShifts(_Pixels scattered, _Pixels plain) => [
      for (var y = 2; y < scattered.height - 2; y++)
        for (var x = 20; x < scattered.width - 20; x++)
          (scattered.red(x, y) - plain.red(x, y)).toDouble(),
    ];
