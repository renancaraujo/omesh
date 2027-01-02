import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/mesh.dart';
import 'package:mesh/src/internal_stuff/shader_painter.dart';
import 'package:mesh/src/internal_stuff/shader_program.dart';

const _rect = Rect.fromLTWH(0, 0, 40, 20);
const _grey = Color(0xff808080);

/// Grain on every brightness, without scatter.
const _grain = OMeshGrain(amount: 0.2, scatter: 0, shadows: 1, highlights: 1);

/// The shader of [_grain] without any noise, which draws the picture as it is.
OMeshShader _plain({double? detail}) => OMeshShader.fromAsset(
  _grain.asset,
  values: {..._grain.values, 'uAmount': 0.0},
  detail: detail,
);

/// A shader that has none of the uniforms a painter sets, and no image.
const _bare = OMeshShader.fromAsset(
  'packages/mesh/shaders/omesh.frag',
  detail: 0,
);

void _paintGrey(Canvas canvas, Rect rect) =>
    canvas.drawRect(rect, Paint()..color = _grey);

/// Paints [shader] over a grey rect.
void _paint(
  OMeshShaderPainter painter,
  Canvas canvas, {
  required OMeshShader shader,
  Rect rect = _rect,
  double devicePixelRatio = 1,
  BlendMode blendMode = BlendMode.srcOver,
  void Function(Canvas canvas, Rect rect) paintPicture = _paintGrey,
}) => painter.paint(
  canvas,
  rect,
  shader: shader,
  devicePixelRatio: devicePixelRatio,
  blendMode: blendMode,
  paintPicture: paintPicture,
);

/// The pixels of what [draw] draws on an area of [size].
Future<Uint8List> _pixels(
  void Function(Canvas canvas) draw, {
  Size size = const Size(40, 20),
}) async {
  final recorder = ui.PictureRecorder();
  draw(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(size.width.round(), size.height.round());
  final data = await image.toByteData();
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}

/// The first channel of each pixel.
List<int> _reds(Uint8List pixels) => [
  for (var i = 0; i < pixels.length; i += 4) pixels[i],
];

/// Draws with a canvas that is thrown away.
void _record(void Function(Canvas canvas) draw) {
  final recorder = ui.PictureRecorder();
  try {
    draw(Canvas(recorder));
  } finally {
    recorder.endRecording().dispose();
  }
}

void main() {
  late OMeshShaderPainter painter;

  setUp(() => painter = OMeshShaderPainter());
  tearDown(() => painter.release());

  Future<void> load() => Future.wait([_grain.load(), _bare.load()]);

  /// The sizes of the images made from now on, and the ones not freed yet.
  (List<Size> sizes, Set<ui.Image> alive) trackImages() {
    final sizes = <Size>[];
    final alive = <ui.Image>{};
    ui.Image.onCreate = (image) {
      sizes.add(Size(image.width.toDouble(), image.height.toDouble()));
      alive.add(image);
    };
    ui.Image.onDispose = alive.remove;
    addTearDown(() {
      ui.Image.onCreate = null;
      ui.Image.onDispose = null;
    });
    return (sizes, alive);
  }

  // The first test, since a shader loads once for all of them.
  test('draws the picture alone until the shader has loaded', () async {
    final program = OMeshShaderProgram.of(_grain.asset);
    expect(program.loadStarted, isFalse);
    Future<Set<int>> reds() async => {
      ..._reds(
        await _pixels((canvas) => _paint(painter, canvas, shader: _grain)),
      ),
    };
    expect(await reds(), {0x80});
    expect(program.loadStarted, isTrue);
    await load();
    expect((await reds()).length, greaterThan(20));
  });

  test('places the picture in the rect', () async {
    await load();
    const rect = Rect.fromLTWH(10, 4, 20, 12);
    void paintHalves(Canvas canvas, Rect rect) => canvas
      ..drawRect(rect, Paint()..color = const Color(0xffff0000))
      ..drawRect(
        Rect.fromLTRB(rect.left, rect.top, rect.center.dx, rect.bottom),
        Paint()..color = const Color(0xff0000ff),
      );
    final actual = await _pixels(
      (canvas) => _paint(
        painter,
        canvas,
        shader: _plain(),
        rect: rect,
        paintPicture: paintHalves,
      ),
    );
    expect(actual, await _pixels((canvas) => paintHalves(canvas, rect)));
  });

  test('makes the image as large as the detail asks for', () async {
    await load();
    final (sizes, alive) = trackImages();
    void paint(double? detail, double ratio, {Rect rect = _rect}) => _record(
      (canvas) => _paint(
        painter,
        canvas,
        shader: _plain(detail: detail),
        rect: rect,
        devicePixelRatio: ratio,
      ),
    );
    paint(null, 3);
    paint(0.5, 3);
    // Never more than the screen has.
    paint(5, 2);
    // At least one pixel each way.
    paint(0.01, 1);
    paint(null, 2, rect: const Rect.fromLTWH(0, 0, 8192, 4));
    expect(sizes, const [
      Size(120, 60),
      Size(20, 10),
      Size(80, 40),
      Size(1, 1),
      Size(OMeshShaderPainter.maxImageSide + 0.0, 2),
    ]);
    expect(alive, isEmpty);
  });

  test('makes no image without detail or without an active shader', () async {
    await load();
    final (sizes, _) = trackImages();
    _record((canvas) => _paint(painter, canvas, shader: _bare));
    expect(painter.debugFragmentShaders, hasLength(1));
    _record((canvas) => _paint(painter, canvas, shader: OMeshGrain.none));
    expect(painter.debugFragmentShaders, isEmpty);
    expect(sizes, isEmpty);
  });

  test('leaves out the shader where it has no pixels', () async {
    await load();
    final (sizes, _) = trackImages();
    for (final (rect, ratio) in const [
      (Rect.zero, 1.0),
      (Rect.fromLTWH(0, 0, double.infinity, 4), 1.0),
      (_rect, 0.0),
      (_rect, -1.0),
      (_rect, double.nan),
      (_rect, double.infinity),
    ]) {
      var painted = 0;
      _record(
        (canvas) => _paint(
          painter,
          canvas,
          shader: _grain,
          rect: rect,
          devicePixelRatio: ratio,
          paintPicture: (_, _) => painted++,
        ),
      );
      expect(painted, 1, reason: '$rect at $ratio');
    }
    expect(sizes, isEmpty);
    expect(painter.debugFragmentShaders, isEmpty);
  });

  test('cleans up when something throws', () async {
    await load();
    final (sizes, alive) = trackImages();
    final badShaders = [
      OMeshShader.fromAsset(
        _grain.asset,
        values: {..._grain.values, 'uMissing': 1.0},
      ),
      OMeshShader.fromAsset(
        _grain.asset,
        values: {..._grain.values, 'uAmount': 'much'},
      ),
    ];
    for (final shader in badShaders) {
      _record((canvas) {
        expect(
          () => _paint(painter, canvas, shader: shader),
          throwsArgumentError,
        );
        expect(canvas.getSaveCount(), 1);
      });
    }
    _record((canvas) {
      expect(
        () => _paint(
          painter,
          canvas,
          shader: OMeshShader.lerp(null, _grain.copyWith(), 0.5)!,
          paintPicture: (canvas, _) {
            canvas.saveLayer(null, Paint());
            throw StateError('no paint');
          },
        ),
        throwsStateError,
      );
      expect(canvas.getSaveCount(), 1);
    });
    expect(sizes, isEmpty);
    expect(alive, isEmpty);
  });

  test('says what to do about a shader that has no image', () async {
    await load();
    final shader = OMeshShader.fromAsset(_bare.asset);
    _record(
      (canvas) => expect(
        () => _paint(painter, canvas, shader: shader),
        throwsA(
          isFlutterError.having(
            (error) => error.message,
            'message',
            allOf(contains(_bare.asset), contains('`detail` of 0')),
          ),
        ),
      ),
    );
  });

  test('starts over when other uniforms get a value', () async {
    await load();
    ui.FragmentShader paint(Map<String, Object> values) {
      _record(
        (canvas) => _paint(
          painter,
          canvas,
          shader: OMeshShader.fromAsset(_grain.asset, values: values),
        ),
      );
      return painter.debugFragmentShaders.single;
    }

    final first = paint(_grain.values);
    expect(paint({..._grain.values, 'uAmount': 0.3}), same(first));
    final fewer = {..._grain.values}..remove('uAmount');
    final second = paint(fewer);
    expect(second, isNot(same(first)));
    expect(first.debugDisposed, isTrue);
    expect(
      paint({
        ..._grain.values,
        'uWeights': [1.0],
      }),
      isNot(same(second)),
    );
  });

  test('fades between the picture and a shader', () async {
    await load();
    // Both halves are the same grey, so together they are that grey again.
    final half = OMeshShader.lerp(null, _plain(), 0.5)!;
    final pixels = await _pixels(
      (canvas) => _paint(painter, canvas, shader: half),
    );
    expect(_reds(pixels), everyElement(closeTo(0x80, 1)));
    for (var i = 3; i < pixels.length; i += 4) {
      expect(pixels[i], closeTo(255, 1));
    }
  });

  test('blends onto the canvas once', () async {
    await load();
    const page = Color(0xff4080c0);
    Future<Uint8List> onPage(void Function(Canvas canvas) draw) => _pixels(
      (canvas) {
        canvas.drawRect(_rect, Paint()..color = page);
        draw(canvas);
      },
    );
    final expected = await onPage(
      (canvas) => canvas.drawRect(
        _rect,
        Paint()
          ..color = _grey
          ..blendMode = BlendMode.multiply,
      ),
    );
    final plain = _plain();
    for (final shader in [
      plain,
      OMeshGrain.none,
      OMeshShader.lerp(null, plain, 0.3)!,
    ]) {
      final actual = await onPage(
        (canvas) => _paint(
          painter,
          canvas,
          shader: shader,
          blendMode: BlendMode.multiply,
        ),
      );
      for (var i = 0; i < expected.length; i++) {
        expect(actual[i], closeTo(expected[i], 2), reason: '$shader at $i');
      }
    }
  });

  test('holds a fragment shader only while it is used', () async {
    await load();
    void paint(OMeshShader shader) =>
        _record((canvas) => _paint(painter, canvas, shader: shader));
    expect(painter.debugFragmentShaders, isEmpty);
    paint(_grain);
    paint(_grain.copyWith(amount: 0.1));
    expect(painter.debugFragmentShaders, hasLength(1));
    paint(OMeshGrain.none);
    expect(painter.debugFragmentShaders, isEmpty);
    paint(_grain);
    painter.release();
    expect(painter.debugFragmentShaders, isEmpty);
    paint(_grain);
    expect(painter.debugFragmentShaders, hasLength(1));
  });

  group('on a renderer that copies images', () {
    final copiesImages = OMeshShaderPainter.debugCopiesImages;
    setUp(() => OMeshShaderPainter.debugCopiesImages = true);
    tearDown(() => OMeshShaderPainter.debugCopiesImages = copiesImages);

    const large = Rect.fromLTWH(0, 0, 500, 300);

    /// What is printed while [shader] is painted [times] times in a row.
    Future<List<String>> printed(
      OMeshShader shader, {
      int times = 20,
      Rect rect = large,
    }) async {
      await load();
      OMeshShaderPainter.debugWarnedAssets.clear();
      final lines = <String>[];
      final print = debugPrint;
      debugPrint = (message, {wrapWidth}) => lines.add(message!);
      try {
        for (var i = 0; i < times; i++) {
          _record(
            (canvas) => _paint(painter, canvas, shader: shader, rect: rect),
          );
        }
      } finally {
        debugPrint = print;
      }
      return lines;
    }

    test('says so once when a shader needs a large image of a moving '
        'gradient', () async {
      final lines = await printed(_plain());
      expect(lines.single, contains(_grain.asset));
      expect(lines.single, contains('500 x 300'));
    });

    test('says nothing on any other renderer', () async {
      OMeshShaderPainter.debugCopiesImages = false;
      expect(await printed(_plain()), isEmpty);
    });

    test('says nothing when it stands still, needs a small image or '
        'none, or is not active', () async {
      expect(await printed(_plain(), times: 3), isEmpty);
      expect(await printed(_plain(detail: 0.25)), isEmpty);
      expect(await printed(_bare), isEmpty);
      expect(await printed(OMeshGrain.none), isEmpty);
      expect(await printed(_plain(), rect: _rect), isEmpty);
    });
  });
}
