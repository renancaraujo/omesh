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
class const _NegativeWeights() implements OMeshGrain {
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

class _Pixels(final int width, final int height, final Uint8List bytes) {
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

/// Collects the images created while [body] runs.
Future<void> _trackImages(
  Future<void> Function(Set<ui.Image> created) body,
) async {
  final previousCreate = ui.Image.onCreate;
  final created = <ui.Image>{};
  ui.Image.onCreate = (image) {
    previousCreate?.call(image);
    created.add(image);
  };
  try {
    await body(created);
  } finally {
    ui.Image.onCreate = previousCreate;
  }
}

void main() {
  late OMeshShaderProvider provider;

  Future<void> load(WidgetTester tester) async {
    provider = (await tester.runAsync(OMeshShaderProvider.load))!;
    addTearDown(provider.dispose);
    await tester.runAsync(provider.loadGrainShader);
    expect(provider.getGrainShader(), isNotNull);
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
    // Zero weights send the mesh through both grain passes and the noise,
    // but add no noise, so the result must match the plain path.
    const zeroWeights = OMeshGrain(
      amount: 0.2,
      scatter: 0,
      shadows: 0,
      midtones: 0,
      highlights: 0,
    );

    for (final dpr in const [1.0, 2.0, 3.0]) {
      testWidgets('draws the same picture as the plain path at ratio $dpr', (
        t,
      ) async {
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
      testWidgets('keeps the last column and row at size $size, ratio $dpr', (
        t,
      ) async {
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

    testWidgets('midtones act on middle grey, not on black or white', (
      t,
    ) async {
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
      final a = await _paint(
        t,
        provider,
        _ramp,
        rect: _rampRect,
        grain: scatter,
      );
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

    testWidgets('gives the first pixel noise like any other at seed 0', (
      t,
    ) async {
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

    /// A black to white ramp of three patches, with the seams of the patches
    /// at [seams] across the picture and the colors of [_ramp] everywhere.
    OMeshRect patchedRamp(List<double> seams) => OMeshRect(
      width: 4,
      height: 2,
      colorSpace: OMeshColorSpace.linear,
      smoothColors: false,
      vertices: [
        for (final y in const [0.0, 1.0])
          for (final x in [0.0, ...seams, 1.0]) OVertex(x, y),
      ],
      colors: [
        for (var row = 0; row < 2; row++)
          for (final x in [0.0, ...seams, 1.0])
            Color.from(alpha: 1, red: x, green: x, blue: x),
      ],
    );

    const scatter = OMeshGrain(amount: 0, scatter: 12);

    testWidgets('makes no step where two patches meet', (t) async {
      await load(t);
      const rect = Rect.fromLTWH(0, 0, 256, 128);
      final mesh = patchedRamp(const [0.25, 0.75]);
      final plain = await _paint(t, provider, mesh, rect: rect);
      final scattered = await _paint(
        t,
        provider,
        mesh,
        rect: rect,
        grain: scatter,
      );
      double shift(int from, int to) => _mean([
        for (var y = 0; y < plain.height; y++)
          for (var x = from; x < to; x++)
            (scattered.red(x, y) - plain.red(x, y)).toDouble(),
      ]);
      for (final seam in const [64, 192]) {
        final step = shift(seam, seam + 4) - shift(seam - 4, seam);
        expect(step.abs(), lessThan(1), reason: 'at $seam');
      }
    });

    testWidgets('keeps its pattern in place while the mesh moves', (t) async {
      await load(t);
      Future<List<double>> shifts(List<double> seams) async {
        final mesh = patchedRamp(seams);
        final plain = await _paint(t, provider, mesh, rect: _rampRect);
        final scattered = await _paint(
          t,
          provider,
          mesh,
          rect: _rampRect,
          grain: scatter,
        );
        return _rampShifts(scattered, plain);
      }

      final before = await shifts(const [0.3, 0.7]);
      final after = await shifts(const [0.36, 0.8]);
      expect(_correlation(before, after), greaterThan(0.9));
    });

    testWidgets('has cells of one physical pixel', (t) async {
      await load(t);
      final pixels = await _paint(
        t,
        provider,
        _ramp,
        dpr: 3,
        grain: scatter,
      );
      expect(pixels.flatBlockShare(3), lessThan(0.02));
    });

    testWidgets('keeps the blend mode and the opacity of the mesh', (t) async {
      await load(t);
      const rect = Rect.fromLTWH(0, 0, 32, 32);
      for (final mode in OMeshBlendMode.values) {
        final mesh = _flat(_mid).copyWith(blendMode: mode, opacity: 0.6);
        Future<_Pixels> over(OMeshGrain? grain) => _record(
          t,
          rect.size,
          1,
          (canvas) {
            canvas.drawRect(rect, Paint()..color = const Color(0xff3060c0));
            OMeshRectPaint(
              shaderProvider: provider,
              meshRect: mesh,
              tessellation: 4,
              debugMode: null,
              dither: false,
              grain: grain,
            ).paint(canvas, rect);
          },
        );
        final plain = await over(null);
        expect(
          (await over(scatter)).maxDifference(plain),
          lessThanOrEqualTo(1),
          reason: '$mode',
        );
      }
    });

    testWidgets('leaves the debug dots in their place', (t) async {
      await load(t);
      Future<_Pixels> dots(OMeshGrain? grain) => _paint(
        t,
        provider,
        _flat(_dark),
        grain: grain,
        tessellation: 4,
        debugMode: DebugMode.dots,
        dither: false,
      );
      final plain = await dots(null);
      expect((await dots(scatter)).maxDifference(plain), lessThanOrEqualTo(1));
    });

    testWidgets('frees the image of each paint', (t) async {
      await load(t);
      final alive = <ui.Image>{};
      var made = 0;
      ui.Image.onCreate = (image) {
        made++;
        alive.add(image);
      };
      ui.Image.onDispose = alive.remove;
      addTearDown(() {
        ui.Image.onCreate = null;
        ui.Image.onDispose = null;
      });
      final painter = OMeshRectPaint(
        shaderProvider: provider,
        meshRect: _asymmetric,
        tessellation: 4,
        debugMode: null,
        grain: scatter,
      );
      for (var i = 0; i < 3; i++) {
        final recorder = ui.PictureRecorder();
        painter.paint(Canvas(recorder), Rect.fromLTWH(0, 0, 16.0 + i, 16));
        recorder.endRecording().dispose();
      }
      expect(made, 3);
      expect(alive, isEmpty);
    });
  });

  group('grain in two draws', () {
    const zeroWeights = OMeshGrain(
      amount: 0.2,
      scatter: 0,
      shadows: 0,
      midtones: 0,
      highlights: 0,
    );
    const clear = Color(0x00000000);

    /// A 3×3 mesh folded over itself: the first row of vertices is below the
    /// second, so the top patches cover part of the bottom ones.
    OMeshRect folded(List<Color> colors) => OMeshRect(
      width: 3,
      height: 3,
      colorSpace: OMeshColorSpace.linear,
      vertices: [
        (0.0, 0.7).v, (0.5, 0.7).v, (1.0, 0.7).v, //
        (0.0, 0.3).v, (0.5, 0.3).v, (1.0, 0.3).v, //
        (0.0, 1.0).v, (0.5, 1.0).v, (1.0, 1.0).v, //
      ],
      colors: colors,
    );

    const opaqueColors = [
      Color(0xffff3b30), Color(0xffffcc00), Color(0xff34c759), //
      Color(0xff5856d6), Color(0xff808080), Color(0xff00c7be), //
      Color(0xff202020), Color(0xffaf52de), Color(0xff007aff), //
    ];

    const translucentColors = [
      Color(0x00ff3b30), Color(0x80ffcc00), Color(0x00000000), //
      Color(0x405856d6), Color(0xc0808080), Color(0x2000c7be), //
      Color(0xff202020), Color(0x10af52de), Color(0x80007aff), //
    ];

    testWidgets('does not brighten patches that overlap', (t) async {
      await load(t);
      for (final colors in const [opaqueColors, translucentColors]) {
        final mesh = folded(colors);
        final plain = await _paint(t, provider, mesh, dither: false);
        final zero = await _paint(
          t,
          provider,
          mesh,
          grain: zeroWeights,
          dither: false,
        );
        expect(zero.maxDifference(plain), lessThanOrEqualTo(1));

        final grained = await _paint(
          t,
          provider,
          mesh,
          grain: _even,
          dither: false,
        );
        final offsets = <double>[];
        for (var i = 0; i < plain.bytes.length; i++) {
          if (i % 4 != 3) {
            offsets.add((grained.bytes[i] - plain.bytes[i]).toDouble());
          }
        }
        final peak = (_even.amount * 255).ceil();
        expect(grained.maxDifference(plain), lessThanOrEqualTo(peak + 1));
        expect(_mean(offsets).abs(), lessThan(0.5));
      }
    });

    testWidgets('grains the background colour', (t) async {
      await load(t);
      final flat = await _paint(
        t,
        provider,
        _flat(_mid),
        grain: _even,
        dither: false,
      );
      expect(_std(flat.redOffsets(0x80)), greaterThan(5));
      // Clear patches show the background alone. Half-clear grey patches
      // over it give the same grey, with grain from both.
      for (final patch in const [clear, Color(0x80808080)]) {
        final mesh = _mesh(
          colors: [patch, patch, patch, patch],
          backgroundColor: _mid,
        );
        final behind = await _paint(
          t,
          provider,
          mesh,
          grain: _even,
          dither: false,
        );
        expect(
          behind.maxDifference(flat),
          lessThanOrEqualTo(1),
          reason: '$patch',
        );
      }
    });

    group('takes the grain of the color over the background', () {
      /// Paints [mesh] with and without grain, and paints a flat mesh of
      /// the color the first one gives, with that grain. Returns the three.
      Future<(_Pixels plain, _Pixels grained, _Pixels finished)> paintAll(
        WidgetTester t,
        OMeshRect mesh,
      ) async {
        final plain = await _paint(t, provider, mesh, dither: false);
        final grained = await _paint(
          t,
          provider,
          mesh,
          grain: _even,
          dither: false,
        );
        final alpha = plain.channel(0, 0, 3);
        final color = Color.from(
          alpha: alpha / 255,
          red: plain.channel(0, 0, 0) / alpha,
          green: plain.channel(0, 0, 1) / alpha,
          blue: plain.channel(0, 0, 2) / alpha,
        );
        final finished = await _paint(
          t,
          provider,
          _flat(color),
          grain: _even,
          dither: false,
        );
        return (plain, grained, finished);
      }

      /// The mean change of the color channels. Each draw rounds to 8 bits,
      /// the same way on every pixel of a flat color, so it stays within a
      /// level of 0, not within half a level.
      double meanOffset(_Pixels grained, _Pixels plain) {
        final offsets = <double>[
          for (var i = 0; i < plain.bytes.length; i++)
            if (i % 4 != 3) (grained.bytes[i] - plain.bytes[i]).toDouble(),
        ];
        return _mean(offsets);
      }

      testWidgets('of a translucent saturated color over black', (t) async {
        await load(t);
        const red = Color(0x1aff0000);
        final (plain, grained, finished) = await paintAll(
          t,
          _mesh(
            colors: const [red, red, red, red],
            backgroundColor: _black,
          ),
        );
        expect(plain.channel(0, 0, 3), 255);
        final base = plain.red(0, 0);
        final grain = _std(grained.redOffsets(base));
        final reference = _std(finished.redOffsets(base));
        expect(reference, greaterThan(5));
        expect(grain, closeTo(reference, reference * 0.1));
        expect(meanOffset(grained, plain).abs(), lessThan(1));
      });

      testWidgets('of translucent white over middle grey', (t) async {
        await load(t);
        const white = Color(0x80ffffff);
        final (plain, grained, finished) = await paintAll(
          t,
          _mesh(
            colors: const [white, white, white, white],
            backgroundColor: _mid,
          ),
        );
        final base = plain.red(0, 0);
        final grain = _std(grained.redOffsets(base));
        final reference = _std(finished.redOffsets(base));
        expect(reference, greaterThan(5));
        expect(grain, closeTo(reference, reference * 0.1));
        expect(meanOffset(grained, plain).abs(), lessThan(1));
      });

      testWidgets('over a translucent background, with the alpha exact', (
        t,
      ) async {
        await load(t);
        const white = Color(0x80ffffff);
        final (plain, grained, finished) = await paintAll(
          t,
          _mesh(
            colors: const [white, white, white, white],
            backgroundColor: const Color(0x80808080),
          ),
        );
        var different = 0;
        for (var i = 3; i < plain.bytes.length; i += 4) {
          if (grained.bytes[i] != plain.bytes[i]) different++;
        }
        expect(different, 0);
        expect(plain.channel(0, 0, 3), inInclusiveRange(190, 193));
        final base = plain.red(0, 0);
        final grain = _std(grained.redOffsets(base));
        final reference = _std(finished.redOffsets(base));
        expect(reference, greaterThan(4));
        expect(grain, closeTo(reference, reference * 0.1));
        expect(meanOffset(grained, plain).abs(), lessThan(1));
      });
    });

    group('keeps the mean color', () {
      const rect = Rect.fromLTWH(0, 0, 256, 256);

      /// The largest change [grain] makes to the mean of a color channel of
      /// [mesh], over the pixels the mesh covers.
      Future<double> meanChange(
        WidgetTester t,
        OMeshRect mesh, {
        OMeshGrain grain = _even,
        bool dither = true,
      }) async {
        final plain = await _paint(
          t,
          provider,
          mesh,
          rect: rect,
          dither: dither,
        );
        final grained = await _paint(
          t,
          provider,
          mesh,
          grain: grain,
          rect: rect,
          dither: dither,
        );
        final sums = [0.0, 0.0, 0.0];
        var count = 0;
        for (var i = 0; i < plain.bytes.length; i += 4) {
          if (plain.bytes[i + 3] == 0) continue;
          count++;
          for (var c = 0; c < 3; c++) {
            sums[c] += grained.bytes[i + c] - plain.bytes[i + c];
          }
        }
        return sums.map((sum) => (sum / count).abs()).reduce(math.max);
      }

      for (final background in const [
        Color.from(alpha: 1, red: 0.5, green: 0.5, blue: 0.5),
        Color(0xff3060a0),
        Color(0x80406080),
        Color.from(
          alpha: 1,
          red: 0.1,
          green: 0.9,
          blue: 0.2,
          colorSpace: ui.ColorSpace.displayP3,
        ),
      ]) {
        testWidgets('of the background color $background', (t) async {
          await load(t);
          final mesh = _mesh(
            colors: const [clear, clear, clear, clear],
            backgroundColor: background,
          );
          expect(await meanChange(t, mesh), lessThan(0.1));
        });
      }

      test('with the channels of a background color outside sRGB', () {
        const wide = Color.from(
          alpha: 1,
          red: 1,
          green: 0.15,
          blue: 0.1,
          colorSpace: ui.ColorSpace.displayP3,
        );
        final extended = wide.withValues(
          colorSpace: ui.ColorSpace.extendedSRGB,
        );
        expect(extended.r, greaterThan(1));
        expect(extended.g, lessThan(0));
        expect(extended.b, lessThan(0));
        final drawn = OMeshRectPaint.debugGrainBackground(wide, _even)!;
        expect(drawn.colorSpace, ui.ColorSpace.extendedSRGB);
        expect(drawn.a, 1);
        expect(drawn.r, extended.r);
        expect(drawn.g, extended.g);
        expect(drawn.b, extended.b);

        // A channel inside sRGB is half its grain strength lower.
        const mixed = Color.from(
          alpha: 1,
          red: 1,
          green: 0.5,
          blue: 0.1,
          colorSpace: ui.ColorSpace.displayP3,
        );
        final mixedExtended = mixed.withValues(
          colorSpace: ui.ColorSpace.extendedSRGB,
        );
        final mixedDrawn = OMeshRectPaint.debugGrainBackground(mixed, _even)!;
        expect(mixedDrawn.r, mixedExtended.r);
        expect(mixedDrawn.g, lessThan(mixedExtended.g - 0.01));
        expect(mixedDrawn.g, greaterThan(0));
      });

      testWidgets('of a dark see-through color over a light background', (
        t,
      ) async {
        await load(t);
        for (final color in const [
          Color(0x80000000),
          Color(0x80ff0000),
          Color(0x80000080),
          Color(0x80202020),
        ]) {
          for (final background in const [_white, Color(0xff00ffff)]) {
            final mesh = _mesh(
              colors: [color, color, color, color],
              backgroundColor: background,
            );
            expect(
              await meanChange(t, mesh),
              lessThan(0.1),
              reason: '$color over $background',
            );
          }
        }
      });

      testWidgets(
        'of see-through patches folded over each other on a background',
        (t) async {
          await load(t);
          const clear = Color(0x80ffffff);
          // The second column of patches lies mirrored over the first.
          final folded = OMeshRect(
            width: 3,
            height: 2,
            colorSpace: OMeshColorSpace.linear,
            backgroundColor: _black,
            vertices: [
              (0.0, 0.0).v, (1.0, 0.0).v, (0.0, 0.0).v, //
              (0.0, 1.0).v, (1.0, 1.0).v, (0.0, 1.0).v, //
            ],
            colors: const [clear, clear, clear, clear, clear, clear],
          );
          expect(await meanChange(t, folded), lessThan(0.5));
          expect(
            await meanChange(t, folded, grain: const OMeshGrain()),
            lessThan(0.5),
          );
        },
      );

      testWidgets('of a faint color over black, with strong grain', (t) async {
        await load(t);
        const red = Color(0x1aff0000);
        final mesh = _mesh(
          colors: const [red, red, red, red],
          backgroundColor: _black,
        );
        const strong = OMeshGrain(amount: 1, scatter: 0);
        expect(await meanChange(t, mesh, grain: strong), lessThan(0.1));
      });

      testWidgets('of a flat color without dither', (t) async {
        await load(t);
        const grain = OMeshGrain(scatter: 0);
        expect(
          await meanChange(t, _flat(_mid), grain: grain, dither: false),
          lessThan(0.1),
        );
      });
    });

    testWidgets('keeps the alpha of a translucent mesh exactly', (t) async {
      await load(t);
      final mesh = OMeshRect(
        width: 3,
        height: 3,
        vertices: [
          (0.0, 0.0).v, (0.5, 0.0).v, (1.0, 0.0).v, //
          (0.0, 0.5).v, (0.65, 0.3).v, (1.0, 0.5).v, //
          (0.0, 1.0).v, (0.5, 1.0).v, (1.0, 1.0).v, //
        ],
        colors: translucentColors,
      );
      for (final (dpr, scatter) in const [(1.0, 0.0), (2.0, 6.0), (3.0, 0.0)]) {
        final plain = await _paint(
          t,
          provider,
          mesh,
          grain: OMeshGrain(amount: 0, scatter: scatter),
          dpr: dpr,
        );
        final grained = await _paint(
          t,
          provider,
          mesh,
          grain: _even.copyWith(amount: 0.2, scatter: scatter),
          dpr: dpr,
        );
        var different = 0;
        for (var i = 3; i < plain.bytes.length; i += 4) {
          if (grained.bytes[i] != plain.bytes[i]) different++;
        }
        expect(different, 0, reason: 'ratio $dpr, scatter $scatter');
      }
    });

    testWidgets('draws two meshes with different grain in one picture', (
      t,
    ) async {
      await load(t);
      final otherProvider = (await t.runAsync(OMeshShaderProvider.load))!;
      addTearDown(otherProvider.dispose);
      const left = Rect.fromLTWH(0, 0, 32, 32);
      const right = Rect.fromLTWH(32, 0, 32, 32);
      const size = Size(64, 32);
      final grains = [_even, _even.copyWith(amount: 0.15, seed: 7)];
      List<OMeshRectPaint> painters() => [
        for (final (index, grain) in grains.indexed)
          OMeshRectPaint(
            shaderProvider: index == 0 ? provider : otherProvider,
            meshRect: _asymmetric,
            tessellation: 4,
            debugMode: null,
            grain: grain,
            devicePixelRatio: 2,
          ),
      ];

      final together = painters();
      final both = await _record(t, size, 2, (canvas) {
        together[0].paint(canvas, left);
        together[1].paint(canvas, right);
      });
      final alone = painters();
      final first = await _record(
        t,
        size,
        2,
        (canvas) => alone[0].paint(canvas, left),
      );
      final second = await _record(
        t,
        size,
        2,
        (canvas) => alone[1].paint(canvas, right),
      );

      var leftDifferent = 0;
      var rightDifferent = 0;
      var halvesDifferent = 0;
      for (var y = 0; y < both.height; y++) {
        for (var x = 0; x < both.width ~/ 2; x++) {
          final mirror = x + both.width ~/ 2;
          for (var c = 0; c < 4; c++) {
            if (both.channel(x, y, c) != first.channel(x, y, c)) {
              leftDifferent++;
            }
            if (both.channel(mirror, y, c) != second.channel(mirror, y, c)) {
              rightDifferent++;
            }
            if (both.channel(x, y, c) != both.channel(mirror, y, c)) {
              halvesDifferent++;
            }
          }
        }
      }
      expect(leftDifferent, 0);
      expect(rightDifferent, 0);
      expect(halvesDifferent, greaterThan(both.width * both.height));
    });

    testWidgets('draws the shape the mesh has without grain', (t) async {
      await load(t);
      // Vertices on the corners, with tangents that bend each edge outward.
      final bulge = OMeshRect(
        width: 2,
        height: 2,
        vertices: [
          (0.0, 0.0).v.bezier(east: (0.3, -0.35).v, south: (-0.35, 0.3).v),
          (1.0, 0.0).v.bezier(west: (0.7, -0.35).v, south: (1.35, 0.3).v),
          (0.0, 1.0).v.bezier(east: (0.3, 1.35).v, north: (-0.35, 0.7).v),
          (1.0, 1.0).v.bezier(west: (0.7, 1.35).v, north: (1.35, 0.7).v),
        ],
        colors: opaqueColors.sublist(0, 4),
      );
      const clear = Color(0x80808080);
      final meshes = {
        'opaque': _flat(_mid),
        'translucent': _flat(clear),
        'translucent on a background': _flat(clear)
            .setBackgroundColor(const Color(0xff204060)),
        'reaching past the rect': bulge,
      };
      // Not on whole pixels, so the edges of the rect cover pixels in part.
      const rect = Rect.fromLTWH(10.3, 7.7, 80, 60);
      const size = Size(110, 100);
      for (final scale in const [0.25, 0.4, 0.75, 1.0, 1.5]) {
        for (final angle in const [0.0, 0.3]) {
          for (final MapEntry(key: name, value: mesh) in meshes.entries) {
            Future<_Pixels> draw(OMeshGrain? grain) {
              final painter = OMeshRectPaint(
                shaderProvider: provider,
                meshRect: mesh,
                tessellation: 8,
                debugMode: null,
                grain: grain,
              );
              return _record(t, size, scale, (canvas) {
                canvas.rotate(angle);
                painter.paint(canvas, rect);
              });
            }

            final plain = await draw(null);
            final grained = await draw(_even.copyWith(amount: 0.5));
            var different = 0;
            for (var i = 3; i < plain.bytes.length; i += 4) {
              if (grained.bytes[i] != plain.bytes[i]) different++;
            }
            expect(different, 0, reason: '$name, scale $scale, angle $angle');
          }
        }
      }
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

    Future<_Pixels> paintWith(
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
      painter.paint(canvas, rect);
      final picture = recorder.endRecording();
      final image = (await t.runAsync(
        () => picture.toImage(
          imageSize.width.round(),
          imageSize.height.round(),
        ),
      ))!;
      picture.dispose();
      final pixels = await _toPixels(t, image);
      return pixels;
    }

    testWidgets('draw a gradient taller than the GPU limit', (t) async {
      await load(t);
      // A 6000-tall gradient at ratio 3, seen through a 100×200 window.
      const rect = Rect.fromLTWH(0, 0, 100, 6000);
      void window(Canvas canvas) => canvas
        ..scale(3)
        ..clipRect(const Rect.fromLTWH(0, 0, 100, 200))
        ..translate(0, -2900);
      final plain = await paintWith(
        t,
        verticalRamp,
        rect: rect,
        imageSize: const Size(300, 600),
        setUp: window,
      );
      final grained = await paintWith(
        t,
        verticalRamp,
        rect: rect,
        imageSize: const Size(300, 600),
        setUp: window,
        grain: zeroWeights,
      );
      expect(plain.red(150, 300), inInclusiveRange(100, 155));
      expect(grained.maxDifference(plain), lessThanOrEqualTo(1));
    });

    testWidgets('keep the grain fixed to the mesh when the clip moves', (
      t,
    ) async {
      await load(t);
      Future<_Pixels> clipped(Rect clip) async {
        final pixels = await paintWith(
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

    testWidgets('draw a very long gradient as the plain path does', (t) async {
      await load(t);
      const rect = Rect.fromLTWH(0, 0, 4, 4000);
      // Alternating black and white rows, with steep edges between them.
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
      final plain = await paintWith(
        t,
        stripes,
        rect: rect,
        imageSize: const Size(12, 12000),
        setUp: (canvas) => canvas.scale(3),
      );
      final grained = await paintWith(
        t,
        stripes,
        rect: rect,
        imageSize: const Size(12, 12000),
        setUp: (canvas) => canvas.scale(3),
        grain: zeroWeights,
      );
      expect(plain.red(6, 6000), isNot(plain.red(6, 6030)));
      expect(grained.maxDifference(plain), lessThanOrEqualTo(1));
    });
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
    });

    testWidgets('creates no image without scatter', (t) async {
      await load(t);
      await _trackImages((created) async {
        final painter = OMeshRectPaint(
          shaderProvider: provider,
          meshRect: _asymmetric,
          tessellation: 4,
          debugMode: null,
          grain: _even,
          devicePixelRatio: 2,
        );
        for (var i = 0; i < 3; i++) {
          final recorder = ui.PictureRecorder();
          painter.paint(Canvas(recorder), Rect.fromLTWH(0, 0, 16.0 + i, 16));
          recorder.endRecording().dispose();
        }
        expect(created, isEmpty);
      });
    });

    testWidgets('paints like a new painter after each change', (t) async {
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

      // Each step changes the painter, then checks that it paints the same
      // as a new painter with the same settings.
      final steps = <(String, void Function())>[
        ('first paint', () {}),
        ('no change', () {}),
        ('amount', () => painter.grain = grain = grain.copyWith(amount: 0.2)),
        (
          'weights',
          () => painter.grain = grain = grain.copyWith(
            shadows: 0.5,
            midtones: 0.3,
            highlights: 0.8,
          ),
        ),
        ('position', () => rect = rect.shift(const Offset(8, 8))),
        ('same grain again', () => painter.grain = grain.copyWith()),
        ('scatter', () => painter.grain = grain = grain.copyWith(scatter: 4)),
        ('seed', () => painter.grain = grain = grain.copyWith(seed: 7)),
        ('mesh', () => painter.meshRect = mesh = _ramp),
        ('tessellation', () => painter.tessellation = tessellation = 3),
        ('debug mode', () => painter.debugMode = debugMode = DebugMode.dots),
        ('size', () => rect = const Rect.fromLTWH(8, 8, 48, 40)),
        ('pixel ratio', () => painter.devicePixelRatio = dpr = 2),
        ('dither', () => painter.dither = dither = false),
        (
          'scatter off',
          () => painter.grain = grain = grain.copyWith(scatter: 0),
        ),
        (
          'seed with scatter off',
          () => painter.grain = grain = grain.copyWith(seed: 9),
        ),
        ('markNeedsRepaint', painter.markNeedsRepaint),
        ('grain off', () => painter.grain = grain = OMeshGrain.none),
        ('grain on', () => painter.grain = grain = _even),
      ];

      for (final (name, change) in steps) {
        change();
        final pixels = await _record(t, canvasSize, dpr, (canvas) {
          painter.paint(canvas, rect);
        });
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

    testWidgets('paints the debug dots over the grain', (t) async {
      await load(t);
      Future<_Pixels> paint(
        Color color, {
        OMeshGrain? grain,
        DebugMode? debugMode,
      }) => _paint(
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
      }
    });

    testWidgets('paints without grain at a pixel ratio that is not above 0', (
      t,
    ) async {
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
      }
    });

    testWidgets(
      'its provider holds the grain shader from the first grain until it '
      'is disposed',
      (t) async {
        final own = (await t.runAsync(OMeshShaderProvider.load))!;
        await t.runAsync(own.loadGrainShader);
        final painter = OMeshRectPaint(
          shaderProvider: own,
          meshRect: _flat(_mid),
          tessellation: 4,
          debugMode: null,
        );
        void paint() {
          final recorder = ui.PictureRecorder();
          painter.paint(Canvas(recorder), const Rect.fromLTWH(0, 0, 16, 16));
          recorder.endRecording().dispose();
        }

        paint();
        expect(own.debugHasGrainShader, isFalse);

        painter.grain = const OMeshGrain(amount: 0, scatter: 4);
        paint();
        expect(own.debugHasGrainShader, isFalse);

        painter.grain = _even;
        paint();
        expect(own.debugHasGrainShader, isTrue);

        painter.grain = null;
        paint();
        expect(own.debugHasGrainShader, isTrue);

        own.dispose();
        expect(own.debugHasGrainShader, isFalse);
      },
    );
  });

  group('$OMeshGradient grain', () {
    testWidgets('uses the device pixel ratio for grain cells', (t) async {
      await load(t);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.resetDevicePixelRatio);
      final pixels = await _render(
        t,
        OMeshGradient(meshes: [_flat(_mid)], grain: _even),
        pixelRatio: 2,
      );
      expect(pixels.flatBlockShare(2), lessThan(0.05));
    });

    testWidgets('repaints when grain changes in place', (t) async {
      await load(t);
      Widget gradient(OMeshGrain? grain) => OMeshGradient(
        key: const ValueKey('g'),
        meshes: [_flat(_mid)],
        grain: grain,
      );
      final plain = await _render(t, gradient(null));
      final grained = await _render(t, gradient(_even));
      final back = await _render(t, gradient(null));
      expect(grained.maxDifference(plain), greaterThan(0));
      expect(back.maxDifference(plain), 0);
    });

    testWidgets('draws grain without an offscreen image', (t) async {
      await load(t);
      await _trackImages((created) async {
        await t.pumpWidget(
          Center(
            child: SizedBox.square(
              dimension: 32,
              child: OMeshGradient(meshes: [_flat(_mid)], grain: _even),
            ),
          ),
        );
        await t.pumpWidget(const SizedBox());
        expect(created, isEmpty);
      });
    });
  });

  group('$AnimatedOMeshGradient grain', () {
    testWidgets('passes grain to the painter', (t) async {
      await load(t);
      final pixels = await _render(
        t,
        AnimatedOMeshGradient(
          meshes: [_flat(_mid)],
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
            meshes: [_flat(_mid)],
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
/// and top and bottom rows skipped, where lookups fold back inside.
List<double> _rampShifts(_Pixels scattered, _Pixels plain) => [
  for (var y = 2; y < scattered.height - 2; y++)
    for (var x = 20; x < scattered.width - 20; x++)
      (scattered.red(x, y) - plain.red(x, y)).toDouble(),
];
