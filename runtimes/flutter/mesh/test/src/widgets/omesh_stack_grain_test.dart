import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/internal_stuff.dart';
import 'package:mesh/mesh.dart';

const _side = 48;
const _size = Size(_side + 0.0, _side + 0.0);

const _blue = Color(0xff3050c0);
const _orange = Color(0xffe09030);
const _clear = Color(0x00000000);

const _grain = OMeshGrain(amount: 0.2, scatter: 0);

/// A mesh with the same [color] everywhere.
OMeshRect _flat(Color color) => _mesh(List.filled(4, color));

/// A mesh of one patch with a color at each corner.
OMeshRect _mesh(List<Color> colors) => OMeshRect(
  width: 2,
  height: 2,
  colorSpace: OMeshColorSpace.linear,
  smoothColors: false,
  vertices: [
    (0.0, 0.0).v, (1.0, 0.0).v, //
    (0.0, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: colors,
);

final GlobalKey<State<StatefulWidget>> _boundaryKey = GlobalKey();

/// Pumps a gradient of [meshes] and returns its pixels.
Future<Uint8List> _render(
  WidgetTester tester,
  List<OMeshRect> meshes, {
  OMeshGrain? grain,
  Size size = _size,
}) async {
  await tester.pumpWidget(
    Align(
      alignment: Alignment.topLeft,
      child: RepaintBoundary(
        key: _boundaryKey,
        child: SizedBox.fromSize(
          size: size,
          child: OMeshGradient(meshes: meshes, grain: grain, dither: false),
        ),
      ),
    ),
  );
  return await _pixels(tester);
}

Future<Uint8List> _pixels(WidgetTester tester) async {
  final boundary =
      _boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  return (await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData();
    image.dispose();
    return data!.buffer.asUint8List();
  }))!;
}

int _maxDifference(Uint8List a, Uint8List b) {
  expect(a.length, b.length);
  var most = 0;
  for (var i = 0; i < a.length; i++) {
    final difference = (a[i] - b[i]).abs();
    if (difference > most) most = difference;
  }
  return most;
}

/// The color of the first pixel.
Color _firstColor(Uint8List pixels) =>
    Color.fromARGB(pixels[3], pixels[0], pixels[1], pixels[2]);

List<int> _alphas(Uint8List pixels) => [
  for (var i = 3; i < pixels.length; i += 4) pixels[i],
];

void main() {
  Future<void> load(WidgetTester tester) => tester.runAsync(() async {
    final provider = await OMeshShaderProvider.load();
    await provider.loadGrainShader();
    await OMeshShaderProvider.debugLoadStackGrainShader();
    provider.dispose();
  });

  setUp(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher.views.first
      ..devicePixelRatio = 1
      ..physicalSize = const Size(200, 200);
  });

  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.reset();
  });

  Future<ui.FragmentShader> noiseShader(WidgetTester tester) async {
    final program = await tester.runAsync(
      () => ui.FragmentProgram.fromAsset('shaders/omesh_grain_noise.frag'),
    );
    final shader = program!.fragmentShader();
    addTearDown(shader.dispose);
    return shader;
  }

  /// A canvas whose picture is freed at the end of the test.
  Canvas canvas() {
    final recorder = ui.PictureRecorder();
    addTearDown(() => recorder.endRecording().dispose());
    return Canvas(recorder);
  }

  group('the grain of several meshes', () {
    testWidgets('is the grain of the color they make together', (t) async {
      await load(t);
      for (final mode in OMeshBlendMode.values) {
        for (final opacity in [1.0, 0.6]) {
          final stack = [
            _flat(_blue),
            _flat(_orange).copyWith(blendMode: mode, opacity: opacity),
          ];
          final together = _firstColor(await _render(t, stack));
          final expected = await _render(t, [_flat(together)], grain: _grain);
          final actual = await _render(t, stack, grain: _grain);
          expect(
            _maxDifference(actual, expected),
            lessThanOrEqualTo(2),
            reason: '$mode at $opacity',
          );
        }
      }
    });

    testWidgets('is not stronger with more meshes', (t) async {
      await load(t);
      final one = await _render(t, [_flat(_blue)], grain: _grain);
      final many = await _render(
        t,
        [for (var i = 0; i < 5; i++) _flat(_blue).setOpacity(0.5)]
          ..insert(0, _flat(_blue)),
        grain: _grain,
      );
      expect(_maxDifference(one, many), lessThanOrEqualTo(2));
    });

    testWidgets('does not jump when a mesh starts to fade in', (t) async {
      await load(t);
      final ramp = _mesh(const [_blue, _orange, _orange, _blue]);
      final one = await _render(t, [ramp], grain: _grain);
      final two = await _render(
        t,
        [ramp, _flat(_orange).setOpacity(0)],
        grain: _grain,
      );
      expect(_maxDifference(one, two), lessThanOrEqualTo(2));
    });

    testWidgets('blends with the page as the first mesh does', (t) async {
      await load(t);
      Future<Uint8List> onPage(
        List<OMeshRect> meshes, {
        OMeshGrain? grain,
      }) async {
        await t.pumpWidget(
          Align(
            alignment: Alignment.topLeft,
            child: RepaintBoundary(
              key: _boundaryKey,
              child: ColoredBox(
                color: _blue,
                child: SizedBox.fromSize(
                  size: _size,
                  child: OMeshGradient(
                    meshes: meshes,
                    grain: grain,
                    dither: false,
                  ),
                ),
              ),
            ),
          ),
        );
        return await _pixels(t);
      }

      const noStrength = OMeshGrain(
        amount: 0.2,
        scatter: 0,
        shadows: 0,
        midtones: 0,
        highlights: 0,
      );
      for (final mode in OMeshBlendMode.values) {
        for (final opacity in [1.0, 0.6]) {
          final first = _flat(_orange).copyWith(
            blendMode: mode,
            opacity: opacity,
          );
          final one = await onPage([first]);
          // Scatter does not change a flat color either.
          for (final grain in [noStrength, const OMeshGrain(amount: 0)]) {
            final two = await onPage(
              [first, _flat(_blue).setOpacity(0)],
              grain: grain,
            );
            // Dodge and burn divide by a channel, which makes a rounding step
            // larger.
            final divides =
                mode == OMeshBlendMode.colorDodge ||
                mode == OMeshBlendMode.colorBurn;
            expect(
              _maxDifference(one, two),
              lessThanOrEqualTo(divides ? 6 : 2),
              reason: '$mode at $opacity with $grain',
            );
          }
        }
      }
    });

    testWidgets('stays smooth when a parent enlarges it', (t) async {
      await load(t);
      const black = Color(0xff000000);
      const white = Color(0xffffffff);
      await t.pumpWidget(
        Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: _boundaryKey,
            child: ClipRect(
              child: Transform.scale(
                scale: 4,
                alignment: Alignment.topLeft,
                child: SizedBox.fromSize(
                  size: _size,
                  child: OMeshGradient(
                    meshes: [
                      _mesh(const [black, white, black, white]),
                      _flat(_clear),
                    ],
                    grain: const OMeshGrain(
                      scatter: 0,
                      shadows: 0,
                      midtones: 0,
                      highlights: 0,
                    ),
                    dither: false,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final pixels = await _pixels(t);
      var steps = 0;
      for (var x = 1; x < _side; x++) {
        if (pixels[x * 4] != pixels[(x - 1) * 4]) steps++;
      }
      // The ramp climbs about 5 levels a pixel, so 4 times larger it still
      // climbs at almost every pixel.
      expect(steps, greaterThan(40));
    });

    testWidgets('frees the image when it cannot be drawn', (t) async {
      // The noise shader has no image to set.
      final shader = await noiseShader(t);
      final alive = <ui.Image>{};
      var created = 0;
      ui.Image.onCreate = (image) {
        created++;
        alive.add(image);
      };
      ui.Image.onDispose = alive.remove;
      addTearDown(() {
        ui.Image.onCreate = null;
        ui.Image.onDispose = null;
      });
      expect(
        () => paintStackGrain(
          canvas(),
          Offset.zero & _size,
          shader: shader,
          grain: _grain,
          devicePixelRatio: 1,
          paintStack: (_, _) {},
        ),
        throwsA(anything),
      );
      expect(created, 1);
      expect(alive, isEmpty);
    });

    testWidgets('blended, is not drawn where it has no size', (t) async {
      final noise = await noiseShader(t);
      final target = TestRecordingCanvas();
      var painted = 0;
      void paint(Rect rect, double devicePixelRatio) => paintStackGrainInLayers(
        target,
        rect,
        noise: noise,
        grain: _grain,
        devicePixelRatio: devicePixelRatio,
        paintStack: (_, _) => painted++,
      );
      for (final ratio in [0.0, -1.0, double.nan, double.infinity]) {
        paint(Offset.zero & _size, ratio);
      }
      paint(Rect.zero, 1);
      paint(const Rect.fromLTWH(0, 0, double.infinity, 4), 1);
      expect(painted, 6);
      expect(target.invocations, isEmpty);
    });

    testWidgets('blended, closes its layer when it cannot be drawn', (t) async {
      final noise = await noiseShader(t);
      final target = canvas();
      expect(
        () => paintStackGrainInLayers(
          target,
          Offset.zero & _size,
          noise: noise,
          grain: _grain,
          devicePixelRatio: 1,
          paintStack: (canvas, _) {
            canvas.saveLayer(null, Paint());
            throw StateError('no paint');
          },
        ),
        throwsStateError,
      );
      expect(target.getSaveCount(), 1);
    });

    testWidgets('keeps the alpha, and see-through parts clear', (t) async {
      await load(t);
      final stack = [
        _mesh(const [_blue, _clear, _blue, _clear]),
        _mesh(const [_clear, _clear, _orange, _clear]),
      ];
      final plain = await _render(t, stack);
      final grained = await _render(t, stack, grain: _grain);
      final plainAlphas = _alphas(plain);
      final grainedAlphas = _alphas(grained);
      for (var i = 0; i < plainAlphas.length; i++) {
        expect(
          grainedAlphas[i],
          closeTo(plainAlphas[i], 1),
          reason: 'pixel $i',
        );
      }
      expect(plainAlphas.toSet().length, greaterThan(10));
      expect(_maxDifference(plain, grained), greaterThan(10));

      final clear = await _render(
        t,
        [_flat(_clear), _flat(_clear)],
        grain: _grain,
      );
      expect(clear, everyElement(0));
    });

    testWidgets('repaints when only the grain changes', (t) async {
      await load(t);
      final stack = [_flat(_blue), _flat(_orange).setOpacity(0.5)];
      final plain = await _render(t, stack);
      final light = await _render(t, stack, grain: _grain);
      final heavy = await _render(
        t,
        stack,
        grain: _grain.copyWith(amount: 0.4),
      );
      final seeded = await _render(t, stack, grain: _grain.copyWith(seed: 1));
      final back = await _render(t, stack);
      expect(_maxDifference(plain, light), greaterThan(10));
      expect(_maxDifference(light, heavy), greaterThan(10));
      expect(_maxDifference(light, seeded), greaterThan(10));
      expect(_maxDifference(plain, back), 0);
    });

    testWidgets('is laid with one scatter over all of them', (t) async {
      await load(t);
      const scatter = OMeshGrain(amount: 0);
      final bottom = _mesh(const [_blue, _orange, _blue, _orange]);
      final one = await _render(t, [bottom], grain: scatter);
      final stack = [bottom, _flat(_clear), _flat(_clear)];
      final many = await _render(t, stack, grain: scatter);
      expect(_maxDifference(many, await _render(t, stack)), greaterThan(5));
      expect(_maxDifference(many, one), lessThanOrEqualTo(1));
    });

    testWidgets('has no holes at a size between whole pixels', (t) async {
      await load(t);
      const scatter = OMeshGrain(amount: 0);
      for (final size in const [Size(40.3, 30.1), Size(40.5, 30.7)]) {
        for (final stack in [
          [_flat(_blue)],
          [_flat(_blue), _flat(_orange).setOpacity(0.5)],
        ]) {
          final plain = await _render(t, stack, size: size);
          final scattered = await _render(t, stack, size: size, grain: scatter);
          expect(
            _alphas(scattered),
            _alphas(plain),
            reason: '${stack.length} meshes at $size',
          );
        }
      }
    });

    testWidgets('has the debug dots over the scatter', (t) async {
      await load(t);
      const scatter = OMeshGrain(amount: 0);
      final stack = [_flat(_blue), _flat(_blue)];
      Future<Uint8List> dots(OMeshGrain? grain) async {
        await t.pumpWidget(
          Align(
            alignment: Alignment.topLeft,
            child: RepaintBoundary(
              key: _boundaryKey,
              child: SizedBox.fromSize(
                size: _size,
                child: OMeshGradient(
                  meshes: stack,
                  grain: grain,
                  dither: false,
                  tessellation: 4,
                  debugMode: DebugMode.dots,
                ),
              ),
            ),
          ),
        );
        return await _pixels(t);
      }

      final plain = await dots(null);
      expect(_maxDifference(plain, await _render(t, stack)), greaterThan(50));
      // Two dots in one place cancel out over the meshes, so compare with
      // the dots of one mesh.
      stack.removeLast();
      final one = await dots(scatter);
      expect(_maxDifference(one, await dots(null)), lessThanOrEqualTo(1));
    });

    testWidgets('frees the image of each paint', (t) async {
      await load(t);
      final alive = <ui.Image>{};
      var created = 0;
      ui.Image.onCreate = (image) {
        created++;
        alive.add(image);
      };
      ui.Image.onDispose = alive.remove;
      addTearDown(() {
        ui.Image.onCreate = null;
        ui.Image.onDispose = null;
      });
      for (final opacity in [0.2, 0.4, 0.6]) {
        await t.pumpWidget(
          OMeshGradient(
            meshes: [_flat(_blue), _flat(_orange).setOpacity(opacity)],
            grain: _grain,
          ),
        );
      }
      expect(created, 3);
      expect(alive, isEmpty);
    });
  });

  testWidgets('makes no image when every mesh has an opacity of 0', (t) async {
    await load(t);
    var created = 0;
    ui.Image.onCreate = (_) => created++;
    addTearDown(() => ui.Image.onCreate = null);
    final hidden = _flat(_blue).setOpacity(0);
    for (final meshes in [
      [hidden],
      [hidden, hidden],
    ]) {
      await t.pumpWidget(
        OMeshGradient(meshes: meshes, grain: const OMeshGrain()),
      );
      expect(created, 0, reason: '${meshes.length} meshes');
    }
    await t.pumpWidget(
      OMeshGradient(
        meshes: [hidden, hidden.setOpacity(0.5)],
        grain: const OMeshGrain(),
      ),
    );
    expect(created, 1);
  });

  testWidgets('a stack longer than the largest image keeps its colors', (
    t,
  ) async {
    await load(t);
    const size = Size(4, 6000);
    t.view.physicalSize = size;
    final stack = [
      _mesh(const [_blue, _blue, _orange, _orange]),
      _flat(_clear),
    ];
    final plain = await _render(t, stack, size: size);
    final stretched = await _render(
      t,
      stack,
      size: size,
      grain: const OMeshGrain(
        scatter: 0,
        shadows: 0,
        midtones: 0,
        highlights: 0,
      ),
    );
    expect(plain.length, 4 * 6000 * 4);
    expect(_maxDifference(plain, stretched), lessThanOrEqualTo(1));

    final grained = await _render(t, stack, size: size, grain: _grain);
    var sameAsNext = 0;
    for (var y = 0; y < 5999; y++) {
      if (grained[y * 16] == grained[(y + 1) * 16]) sameAsNext++;
    }
    expect(sameAsNext, lessThan(600));
  });
}
