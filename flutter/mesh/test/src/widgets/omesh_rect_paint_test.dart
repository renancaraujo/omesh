import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/internal_stuff.dart';
import 'package:mesh/mesh.dart';

const _red = Color(0xffff0000);
const _green = Color(0xff00ff00);
const _blue = Color(0xff0000ff);
const _white = Color(0xffffffff);
const _black = Color(0xff000000);
const _yellow = Color(0xffffff00);

OMeshRect _grid(
  int width,
  int height,
  List<Color> colors, {
  double extent = 1,
}) {
  return OMeshRect(
    width: width,
    height: height,
    colorSpace: OMeshColorSpace.linear,
    smoothColors: false,
    vertices: [
      for (var row = 0; row < height; row++)
        for (var col = 0; col < width; col++)
          (col / (width - 1) * extent, row / (height - 1) * extent).v,
    ],
    colors: colors,
  );
}

final OMeshRect _mesh3x3 = _grid(3, 3, const [
  _red, _green, _blue, //
  _white, _black, _yellow, //
  _blue, _red, _green, //
]);

final OMeshRect _mesh2x2 = _grid(2, 2, const [_red, _green, _blue, _white]);

final OMeshRect _bentMesh = OMeshRect(
  width: 2,
  height: 2,
  colorSpace: OMeshColorSpace.linear,
  smoothColors: false,
  vertices: [
    (0.1, 0.1).v.bezier(east: (0.4, 0.6).v, south: (0.5, 0.4).v),
    (0.9, 0.1).v.bezier(west: (0.6, -0.3).v, south: (0.5, 0.5).v),
    (0.1, 0.9).v.bezier(east: (0.4, 0.4).v, north: (0.4, 0.6).v),
    (0.9, 0.9).v.bezier(west: (0.6, 1.2).v, north: (1.2, 0.6).v),
  ],
  colors: const [_red, _green, _blue, _white],
);

/// A mesh of two patches, where the second one comes back over the first.
///
/// The first patch covers the whole rect in red. The second starts on the
/// right side, where the first one ends, and comes all the way back to the
/// left side, half a rect lower, turning into [folded] on the way.
OMeshRect _foldedMesh(Color folded, {Color? backgroundColor}) => OMeshRect(
      width: 3,
      height: 2,
      colorSpace: OMeshColorSpace.linear,
      smoothColors: false,
      backgroundColor: backgroundColor,
      vertices: _straightEdges(3, 2, [
        (0.0, 0.0).v, (1.0, 0.0).v, (0.0, 0.5).v, //
        (0.0, 1.0).v, (1.0, 1.0).v, (0.0, 1.5).v, //
      ]),
      colors: [
        _red, _red, folded, //
        _red, _red, folded, //
      ],
    );

/// Gives every vertex control points a third of the way to each of its
/// neighbors, so that every edge of the mesh is a straight line whatever the
/// control points of a folded row would be inferred as.
List<OVertex> _straightEdges(int width, int height, List<OVertex> vertices) {
  OVertex? towards(int index, int column, int row) {
    if (column < 0 || column >= width || row < 0 || row >= height) return null;
    final from = vertices[index];
    final to = vertices[row * width + column];
    return OVertex(
      from.x + (to.x - from.x) / 3,
      from.y + (to.y - from.y) / 3,
    );
  }

  return [
    for (var index = 0; index < vertices.length; index++)
      OVertex.bezier(
        position: vertices[index],
        north: towards(index, index % width, index ~/ width - 1),
        east: towards(index, index % width + 1, index ~/ width),
        south: towards(index, index % width, index ~/ width + 1),
        west: towards(index, index % width - 1, index ~/ width),
      ),
  ];
}

/// A mesh of one patch that is folded over itself: its rows go right, come
/// back left and go right again, so that three parts of the patch sit on top
/// of each other in the middle of it.
///
/// Red grows along the rows and green down the columns. The rows go down by
/// [slant] from the left side of the patch to the right side.
OMeshRect _sFoldedPatch({required double slant}) {
  const left = 0.1;
  const right = 0.9;
  const out = 1.5;
  const back = -0.5;
  OVertex onRow(double x, double y, double along) =>
      OVertex(x, y + slant * (along - 0.5));

  return OMeshRect(
    width: 2,
    height: 2,
    colorSpace: OMeshColorSpace.linear,
    smoothColors: false,
    vertices: [
      onRow(left, 0.2, 0).bezier(
        east: onRow(out, 0.2, 1 / 3),
        south: onRow(left, 0.4, 0),
      ),
      onRow(right, 0.2, 1).bezier(
        west: onRow(back, 0.2, 2 / 3),
        south: onRow(right, 0.4, 1),
      ),
      onRow(left, 0.8, 0).bezier(
        east: onRow(out, 0.8, 1 / 3),
        north: onRow(left, 0.6, 0),
      ),
      onRow(right, 0.8, 1).bezier(
        west: onRow(back, 0.8, 2 / 3),
        north: onRow(right, 0.6, 1),
      ),
    ],
    colors: const [
      Color(0xff000080), Color(0xffff0080), //
      Color(0xff00ff80), Color(0xffffff80), //
    ],
  );
}

class _RecordingCanvas implements Canvas {
  final vertices = <Vertices>[];
  final blendModes = <BlendMode>[];
  final points = <Float32List>[];
  int layers = 0;
  int restores = 0;
  Error? errorOnDraw;

  @override
  void drawRawPoints(PointMode pointMode, Float32List points, Paint paint) {
    this.points.add(points);
  }

  @override
  void drawVertices(Vertices vertices, BlendMode blendMode, Paint paint) {
    this.vertices.add(vertices);
    blendModes.add(paint.blendMode);
    if (errorOnDraw case final error?) throw error;
  }

  @override
  void saveLayer(Rect? bounds, Paint paint) => layers++;

  @override
  void restore() => restores++;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Future<ByteData> _render(
  WidgetTester tester,
  OMeshRectPaint painter,
  Rect rect, {
  Size size = const Size(64, 64),
}) async {
  final recorder = PictureRecorder();
  painter.paint(Canvas(recorder), rect);
  final picture = recorder.endRecording();
  final bytes = await tester.runAsync(() async {
    final image = await picture.toImage(
      size.width.toInt(),
      size.height.toInt(),
    );
    final bytes = await image.toByteData();
    image.dispose();
    return bytes!;
  });
  picture.dispose();
  return bytes!;
}

(int, int, int) _pixel(ByteData bytes, int x, int y, {int width = 64}) {
  final i = (y * width + x) * 4;
  return (bytes.getUint8(i), bytes.getUint8(i + 1), bytes.getUint8(i + 2));
}

(int, int, int) _expected(OMeshRect mesh, Rect rect, int x, int y) {
  final u = ((x + 0.5 - rect.left) / rect.width) * (mesh.width - 1);
  final v = ((y + 0.5 - rect.top) / rect.height) * (mesh.height - 1);
  final col = u.floor().clamp(0, mesh.width - 2);
  final row = v.floor().clamp(0, mesh.height - 2);
  final tu = u - col;
  final tv = v - row;
  Color at(int c, int r) => mesh.colors[r * mesh.width + c]!;
  double mix(double Function(Color) channel) {
    final top =
        channel(at(col, row)) * (1 - tu) + channel(at(col + 1, row)) * tu;
    final bottom = channel(at(col, row + 1)) * (1 - tu) +
        channel(at(col + 1, row + 1)) * tu;
    return top * (1 - tv) + bottom * tv;
  }

  return (
    (mix((c) => c.r) * 255).round(),
    (mix((c) => c.g) * 255).round(),
    (mix((c) => c.b) * 255).round(),
  );
}

void _expectMatches(
  ByteData bytes,
  OMeshRect mesh,
  Rect rect, {
  int width = 64,
}) {
  for (var y = rect.top.toInt() + 2; y < rect.bottom - 2; y += 5) {
    for (var x = rect.left.toInt() + 2; x < rect.right - 2; x += 5) {
      final (r, g, b) = _pixel(bytes, x, y, width: width);
      final (er, eg, eb) = _expected(mesh, rect, x, y);
      final reason = 'pixel ($x, $y)';
      expect(r, closeTo(er, 4), reason: reason);
      expect(g, closeTo(eg, 4), reason: reason);
      expect(b, closeTo(eb, 4), reason: reason);
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OMeshShaderProvider provider;

  OMeshRectPaint painter(
    OMeshRect mesh, {
    int tessellation = 4,
    DebugMode? debugMode,
    bool dither = true,
  }) {
    return OMeshRectPaint(
      shaderProvider: provider,
      meshRect: mesh,
      tessellation: tessellation,
      debugMode: debugMode,
      dither: dither,
    );
  }

  setUpAll(() async {
    provider = await OMeshShaderProvider.load();
  });

  group('tessellation range', () {
    test('clamps to 1..30', () {
      expect(OMeshRectPaint.clampTessellation(-3), 1);
      expect(OMeshRectPaint.clampTessellation(1), 1);
      expect(OMeshRectPaint.clampTessellation(12), 12);
      expect(OMeshRectPaint.clampTessellation(30), 30);
      expect(OMeshRectPaint.clampTessellation(31), 30);
    });

    test('rejects values below 1', () {
      expect(() => painter(_mesh2x2, tessellation: 0), throwsAssertionError);

      final paint = painter(_mesh2x2);
      expect(() => paint.tessellation = 0, throwsAssertionError);
      expect(paint.tessellation, 4);

      expect(
        () => OMeshGradient(mesh: _mesh2x2, tessellation: 0),
        throwsAssertionError,
      );
      expect(
        () => AnimatedOMeshGradient(
          mesh: _mesh2x2,
          duration: Duration.zero,
          tessellation: 0,
        ),
        throwsAssertionError,
      );
    });

    test('warns once for each value above 30', () {
      final messages = <String>[];
      final original = debugPrint;
      debugPrint = (message, {wrapWidth}) => messages.add(message!);
      addTearDown(() => debugPrint = original);

      painter(_mesh2x2, tessellation: 41)
        ..tessellation = 42
        ..tessellation = 41
        ..tessellation = 42
        ..tessellation = 30;

      expect(messages, hasLength(2));
      expect(messages.first, contains('41'));
      expect(messages.last, contains('42'));
    });

    testWidgets('renders a bent mesh at 40 like 30, unlike 12', (tester) async {
      const rect = Rect.fromLTWH(0, 0, 200, 200);
      Future<List<int>> at(int tessellation) async {
        final bytes = await _render(
          tester,
          painter(_bentMesh, tessellation: tessellation),
          rect,
          size: rect.size,
        );
        return bytes.buffer.asUint8List();
      }

      final max = await at(30);
      expect(await at(40), max);
      expect(await at(12), isNot(max));
    });

    testWidgets('renders debug dots at 40 like 30', (tester) async {
      const rect = Rect.fromLTWH(0, 0, 200, 200);
      Future<List<int>> at(int tessellation, {DebugMode? debugMode}) async {
        final bytes = await _render(
          tester,
          painter(_mesh3x3, tessellation: tessellation, debugMode: debugMode),
          rect,
          size: rect.size,
        );
        return bytes.buffer.asUint8List();
      }

      final max = await at(30, debugMode: DebugMode.dots);
      expect(await at(40, debugMode: DebugMode.dots), max);
      expect(await at(30), isNot(max));
    });
  });

  group('draw calls', () {
    test('draws one set of vertices per patch and disposes each', () {
      final canvas = _RecordingCanvas();
      painter(_mesh3x3).paint(canvas, Offset.zero & const Size(64, 64));
      expect(canvas.vertices, hasLength(4));
      expect(canvas.vertices.every((v) => v.debugDisposed), isTrue);
    });

    test('disposes the vertices when drawing throws', () {
      final canvas = _RecordingCanvas()..errorOnDraw = StateError('draw');
      expect(
        () => painter(_mesh3x3).paint(canvas, Offset.zero & const Size(64, 64)),
        throwsStateError,
      );
      expect(canvas.vertices, hasLength(1));
      expect(canvas.vertices.single.debugDisposed, isTrue);
    });
  });

  group('layer', () {
    const rect = Rect.fromLTWH(0, 0, 64, 64);

    test('an opaque mesh is painted without one', () {
      final canvas = _RecordingCanvas();
      painter(_mesh3x3).paint(canvas, rect);

      expect(canvas.layers, 0);
      expect(canvas.restores, 0);
      expect(canvas.blendModes, everyElement(BlendMode.srcOver));
    });

    test('a mesh with a color that is not opaque replaces on one', () {
      final canvas = _RecordingCanvas();
      painter(
        _grid(3, 3, [
          ..._mesh3x3.colors.take(8).cast(),
          _green.withValues(alpha: 0.5),
        ]),
      ).paint(canvas, rect);

      expect(canvas.layers, 1);
      expect(canvas.restores, 1);
      expect(canvas.blendModes, everyElement(BlendMode.src));
    });

    test('follows the colors on a reused painter', () {
      final paint = painter(_mesh3x3);
      final opaque = _RecordingCanvas();
      paint.paint(opaque, rect);
      expect(opaque.layers, 0);

      final translucent = _RecordingCanvas();
      paint
        ..meshRect = _grid(3, 3, List.filled(9, const Color(0x80ff0000)))
        ..paint(translucent, rect);
      expect(translucent.layers, 1);
    });

    for (final dither in [true, false]) {
      testWidgets(
          'an opaque mesh is painted over its background, with dither '
          '${dither ? 'on' : 'off'}', (tester) async {
        final mesh = _grid(3, 3, _mesh3x3.colors.cast(), extent: 0.5)
            .copyWith(backgroundColor: _green);
        final canvas = _RecordingCanvas();
        painter(mesh, dither: dither).paint(canvas, rect);
        expect(canvas.layers, 0);
        expect(canvas.blendModes, everyElement(BlendMode.srcOver));

        final bytes = await _render(
          tester,
          painter(mesh, dither: dither),
          rect,
        );
        _expectMatches(bytes, mesh, const Rect.fromLTWH(0, 0, 32, 32));
        expect(_pixel(bytes, 48, 16), (0, 255, 0));
        expect(_pixel(bytes, 16, 48), (0, 255, 0));
        expect(_pixel(bytes, 48, 48), (0, 255, 0));
      });
    }
  });

  group('debug dots', () {
    const rect = Rect.fromLTWH(10, 20, 64, 64);

    test('paints no dots without a debug mode', () {
      for (final debugMode in [null, DebugMode.none]) {
        final canvas = _RecordingCanvas();
        painter(_mesh3x3, debugMode: debugMode).paint(canvas, rect);
        expect(canvas.points, isEmpty);
      }
    });

    for (final (name, mesh) in [('flat', _mesh3x3), ('bent', _bentMesh)]) {
      test('paints one dot on each tessellated vertex of a $name mesh', () {
        const tessellation = 5;
        final canvas = _RecordingCanvas();
        painter(
          mesh,
          tessellation: tessellation,
          debugMode: DebugMode.dots,
        ).paint(canvas, rect);

        final tessellated = TessellatedMesh(tessellation: tessellation);
        final rendered = RenderedOMeshRect(mesh: mesh, rect: rect);
        final grid = Float32List(tessellated.floatsPerPatch);
        final vertices = <(double, double)>{};
        for (var row = 0; row < mesh.height - 1; row++) {
          for (var column = 0; column < mesh.width - 1; column++) {
            final topLeft = row * mesh.width + column;
            tessellated.writePatchGrid(
              cornerIndices: [
                topLeft, topLeft + 1, //
                topLeft + mesh.width, topLeft + mesh.width + 1, //
              ],
              mesh: rendered,
              output: grid,
            );
            for (var i = 0; i < grid.length; i += 2) {
              vertices.add((grid[i], grid[i + 1]));
            }
          }
        }

        final dots = canvas.points.single;
        final painted = [
          for (var i = 0; i < dots.length; i += 2) (dots[i], dots[i + 1]),
        ];
        expect(
          painted,
          hasLength(
            ((mesh.width - 1) * tessellation + 1) *
                ((mesh.height - 1) * tessellation + 1),
          ),
        );
        expect(painted, unorderedEquals(vertices));
      });
    }
  });

  group('texture grid cache', () {
    const rect = Rect.fromLTWH(0, 0, 64, 64);

    test('is reused while mesh size, paint size and tessellation stay the same',
        () {
      final paint = painter(_mesh3x3)..paint(_RecordingCanvas(), rect);
      expect(paint.debugTextureGridBuilds, 1);

      paint
        ..meshRect = _grid(3, 3, List.filled(9, _red))
        ..paint(_RecordingCanvas(), rect);
      expect(paint.debugTextureGridBuilds, 1);
    });

    test('is reused when only the rect origin changes', () {
      final paint = painter(_mesh3x3)
        ..paint(_RecordingCanvas(), rect)
        ..paint(_RecordingCanvas(), rect.shift(const Offset(3, 7)));
      expect(paint.debugTextureGridBuilds, 1);
    });

    test('is rebuilt when the paint size changes', () {
      final paint = painter(_mesh3x3)
        ..paint(_RecordingCanvas(), rect)
        ..paint(_RecordingCanvas(), const Rect.fromLTWH(0, 0, 80, 64));
      expect(paint.debugTextureGridBuilds, 2);
    });

    test('is rebuilt when the mesh size changes', () {
      final paint = painter(_mesh3x3)
        ..paint(_RecordingCanvas(), rect)
        ..meshRect = _mesh2x2
        ..paint(_RecordingCanvas(), rect);
      expect(paint.debugTextureGridBuilds, 2);
    });

    test('is rebuilt when the tessellation changes', () {
      final paint = painter(_mesh3x3)
        ..paint(_RecordingCanvas(), rect)
        ..tessellation = 7
        ..paint(_RecordingCanvas(), rect);
      expect(paint.debugTextureGridBuilds, 2);
    });

    test('is not rebuilt between tessellations above 30', () {
      final paint = painter(_mesh3x3, tessellation: 35)
        ..paint(_RecordingCanvas(), rect)
        ..tessellation = 45
        ..paint(_RecordingCanvas(), rect);
      expect(paint.debugTextureGridBuilds, 1);
    });
  });

  group('pixels', () {
    testWidgets('every patch shows its own colors', (tester) async {
      const rect = Rect.fromLTWH(0, 0, 64, 64);
      final bytes = await _render(tester, painter(_mesh3x3), rect);
      _expectMatches(bytes, _mesh3x3, rect);
    });

    testWidgets('a mesh smaller than the rect keeps its colors',
        (tester) async {
      final mesh = _grid(3, 3, _mesh3x3.colors.cast(), extent: 0.5);
      final bytes = await _render(
        tester,
        painter(mesh),
        const Rect.fromLTWH(0, 0, 64, 64),
      );
      _expectMatches(bytes, mesh, const Rect.fromLTWH(0, 0, 32, 32));
    });

    testWidgets('translucent colors are blended once', (tester) async {
      final mesh = _grid(2, 2, List.filled(4, const Color(0x80ff0000)));
      final bytes = await _render(
        tester,
        painter(mesh),
        const Rect.fromLTWH(0, 0, 64, 64),
      );
      for (var y = 2; y < 62; y += 5) {
        for (var x = 2; x < 62; x += 5) {
          final alpha = bytes.getUint8((y * 64 + x) * 4 + 3);
          expect(alpha, closeTo(128, 2), reason: 'pixel ($x, $y)');
        }
      }
    });

    testWidgets('follows the rect on a reused painter', (tester) async {
      final paint = painter(_mesh3x3);
      await _render(tester, paint, const Rect.fromLTWH(0, 0, 64, 64));

      const shifted = Rect.fromLTWH(16, 20, 40, 30);
      final shiftedBytes = await _render(tester, paint, shifted);
      _expectMatches(shiftedBytes, _mesh3x3, shifted);

      const shiftedAgain = Rect.fromLTWH(4, 8, 40, 30);
      final buildsBefore = paint.debugTextureGridBuilds;
      final shiftedAgainBytes = await _render(tester, paint, shiftedAgain);
      expect(paint.debugTextureGridBuilds, buildsBefore);
      _expectMatches(shiftedAgainBytes, _mesh3x3, shiftedAgain);
    });

    testWidgets('follows the mesh size on a reused painter', (tester) async {
      const rect = Rect.fromLTWH(0, 0, 64, 64);
      final paint = painter(_mesh3x3);
      await _render(tester, paint, rect);

      paint.meshRect = _mesh2x2;
      final bytes = await _render(tester, paint, rect);
      _expectMatches(bytes, _mesh2x2, rect);
    });

    testWidgets('follows the tessellation on a reused painter', (tester) async {
      const rect = Rect.fromLTWH(0, 0, 64, 64);
      final paint = painter(_mesh3x3);
      await _render(tester, paint, rect);

      paint.tessellation = 9;
      final bytes = await _render(tester, paint, rect);
      _expectMatches(bytes, _mesh3x3, rect);
    });
  });
  group('folded mesh', () {
    const rect = Rect.fromLTWH(0, 0, 64, 64);
    // Near the left side of the rect: inside the part of the second patch
    // that came back over the first one, and above it.
    const foldX = 6;
    const foldY = 51;
    const clearX = 6;
    const clearY = 10;

    int alpha(ByteData bytes, int x, int y) =>
        bytes.getUint8((y * 64 + x) * 4 + 3);

    testWidgets('a patch covers the ones before it', (tester) async {
      final bytes = await _render(
        tester,
        painter(_foldedMesh(_blue), tessellation: 12),
        rect,
      );

      final (r, _, b) = _pixel(bytes, foldX, foldY);
      expect(b, greaterThan(170));
      expect(r, lessThan(85));

      // Red, give or take the dither.
      final (clearR, clearG, clearB) = _pixel(bytes, clearX, clearY);
      expect(clearR, greaterThan(250));
      expect(clearG, lessThan(5));
      expect(clearB, lessThan(5));
    });

    testWidgets('a translucent patch replaces the ones it covers',
        (tester) async {
      final bytes = await _render(
        tester,
        painter(_foldedMesh(_blue.withValues(alpha: 0.5)), tessellation: 12),
        rect,
      );

      // Not blended over the red patch under it: little red is left, and the
      // pixel is as translucent as the patch on top.
      final (r, _, b) = _pixel(bytes, foldX, foldY);
      expect(r, lessThan(50));
      expect(b, inInclusiveRange(90, 128));
      expect(alpha(bytes, foldX, foldY), inInclusiveRange(128, 170));
      expect(alpha(bytes, clearX, clearY), 255);
    });

    // The background is inside the layer of the mesh with dither on, and
    // under it with dither off.
    for (final dither in [true, false]) {
      testWidgets(
          'a translucent fold shows the background, not the patch it '
          'covers, with dither ${dither ? 'on' : 'off'}', (tester) async {
        final bytes = await _render(
          tester,
          painter(
            _foldedMesh(
              _blue.withValues(alpha: 0.5),
              backgroundColor: _white,
            ),
            tessellation: 12,
            dither: dither,
          ),
          rect,
        );

        // White comes through, which red would have kept out of green and
        // blue. Half of the blue on top of it leaves half of the white.
        final (r, g, b) = _pixel(bytes, foldX, foldY);
        expect(r, inInclusiveRange(90, 150));
        expect(g, inInclusiveRange(90, 150));
        expect(b, greaterThan(215));
        expect(alpha(bytes, foldX, foldY), 255);
      });
    }

    testWidgets(
        'a translucent mesh is blended onto a translucent background the '
        'same with dither on and off', (tester) async {
      final mesh = _grid(3, 3, const [
        Color(0x80ff0000), Color(0x4000ff00), Color(0xc00000ff), //
        Color(0x60ffffff), Color(0x80000000), Color(0xa0ffff00), //
        Color(0x8000ff00), Color(0x40ff0000), Color(0xc0ffffff), //
      ]).copyWith(backgroundColor: const Color(0x66e61a1a));
      final on = await _render(tester, painter(mesh), rect);
      final off = await _render(tester, painter(mesh, dither: false), rect);

      // Dither moves a channel by one step at most, and so can rounding.
      var furthest = 0;
      for (var i = 0; i < on.lengthInBytes; i++) {
        final apart = (on.getUint8(i) - off.getUint8(i)).abs();
        if (apart > furthest) furthest = apart;
      }
      expect(furthest, lessThanOrEqualTo(2));
    });

    testWidgets('an opaque mesh leaves what is around it alone',
        (tester) async {
      final mesh = _grid(3, 3, _mesh3x3.colors.cast(), extent: 0.5);
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder)..drawPaint(Paint()..color = _green);
      painter(mesh).paint(canvas, rect);
      final picture = recorder.endRecording();
      final bytes = (await tester.runAsync(() async {
        final image = await picture.toImage(64, 64);
        final bytes = await image.toByteData();
        image.dispose();
        return bytes;
      }))!;
      picture.dispose();

      _expectMatches(bytes, mesh, const Rect.fromLTWH(0, 0, 32, 32));
      expect(_pixel(bytes, 48, 16), (0, 255, 0));
      expect(_pixel(bytes, 16, 48), (0, 255, 0));
      expect(_pixel(bytes, 48, 48), (0, 255, 0));
    });
  });

  group('patch folded over itself', () {
    const size = Size(96, 96);
    const rect = Rect.fromLTWH(0, 0, 96, 96);

    // The red of the pixels down the middle of the patch, where three parts
    // of it overlap. Red tells which part shows: it grows along the rows.
    Future<List<int>> redDownTheMiddle(
      WidgetTester tester, {
      required double slant,
      int tessellation = 12,
    }) async {
      final bytes = await _render(
        tester,
        painter(_sFoldedPatch(slant: slant), tessellation: tessellation),
        rect,
        size: size,
      );
      return [
        for (var y = 26; y <= 70; y++) _pixel(bytes, 48, y, width: 96).$1,
      ];
    }

    testWidgets('shows the part from further down the patch', (tester) async {
      // The rows go down towards the right. On the same spot, the part that
      // comes first along the rows is the one from further down the patch.
      final red = await redDownTheMiddle(tester, slant: 0.02);
      expect(red, everyElement(lessThan(90)));
    });

    testWidgets('shows the same part with rows going up', (tester) async {
      // Now the part that comes last along the rows is from further down.
      final red = await redDownTheMiddle(tester, slant: -0.02);
      expect(red, everyElement(greaterThan(165)));
    });

    testWidgets('shows the part further along the rows on a tie',
        (tester) async {
      final red = await redDownTheMiddle(tester, slant: 0);
      expect(red, everyElement(greaterThan(165)));
    });

    testWidgets('has no stripes at any tessellation', (tester) async {
      for (final tessellation in [5, 12, 30]) {
        for (final slant in [0.004, 0.02, 0.1, -0.004, -0.1]) {
          final red = await redDownTheMiddle(
            tester,
            slant: slant,
            tessellation: tessellation,
          );
          for (var i = 1; i < red.length; i++) {
            expect(
              (red[i] - red[i - 1]).abs(),
              lessThan(40),
              reason: 'tessellation $tessellation, slant $slant, row $i',
            );
          }
        }
      }
    });
  });
}
