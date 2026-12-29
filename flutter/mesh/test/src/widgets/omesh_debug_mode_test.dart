import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/mesh.dart';

const _side = 40;
const int _middle = _side ~/ 2;
const _color = Color(0xff102040);

/// A place for each kind of edge of [_split] at a tessellation of 1, and one
/// away from them all.
const (int, int) _down = (_middle, 5);
const (int, int) _across = (5, _middle);
const (int, int) _diagonal = (10, 10);
const (int, int) _between = (5, 13);

/// A mesh in one color, with its inner edges on the middle of the picture.
final OMeshRect _split = OMeshRect(
  width: 3,
  height: 3,
  vertices: [
    for (final y in [0.0, 0.5, 1.0])
      for (final x in [0.0, 0.5, 1.0]) (x, y).v,
  ],
  colors: List.filled(9, _color),
);

/// A mesh in one color with a single patch, so without inner edges.
final OMeshRect _whole = OMeshRect(
  width: 2,
  height: 2,
  vertices: [(0.0, 0.0).v, (1.0, 0.0).v, (0.0, 1.0).v, (1.0, 1.0).v],
  colors: List.filled(4, _color),
);

final GlobalKey<State<StatefulWidget>> _boundaryKey = GlobalKey();

Future<Uint8List> _render(
  WidgetTester tester,
  List<OMeshRect> meshes,
  DebugMode? debugMode, {
  OMeshGrain? grain,
}) async {
  await tester.pumpWidget(
    Align(
      alignment: Alignment.topLeft,
      child: RepaintBoundary(
        key: _boundaryKey,
        child: SizedBox.square(
          dimension: _side.toDouble(),
          child: OMeshGradient(
            meshes: meshes,
            debugMode: debugMode,
            grain: grain,
            dither: false,
            tessellation: 1,
          ),
        ),
      ),
    ),
  );
  final boundary =
      _boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  return (await tester.runAsync(
    () async => await _bytes(await boundary.toImage()),
  ))!;
}

Future<Uint8List> _bytes(ui.Image image) async {
  final bytes = await image.toByteData();
  image.dispose();
  return bytes!.buffer.asUint8List();
}

int _red(Uint8List pixels, (int x, int y) at) =>
    pixels[(at.$2 * _side + at.$1) * 4];

/// Checks that the inner edges of [_split] have a line, and that the place
/// between them has none.
void _expectInnerLines(Uint8List pixels, {required String reason}) {
  final between = _red(pixels, _between);
  expect(between, lessThan(40), reason: reason);
  for (final place in [_down, _across]) {
    expect(_red(pixels, place), greaterThan(between + 20), reason: reason);
  }
}

void main() {
  Future<void> load(WidgetTester tester) async {
    await tester.runAsync(() async {
      final provider = await OMeshShaderProvider.load();
      await provider.loadGrainShader();
      provider.dispose();
      await OMeshShaderProvider.debugLoadStackGrainShader();
    });
  }

  for (final mode in [DebugMode.patchEdges, DebugMode.triangles]) {
    group('$mode', () {
      testWidgets('draws the inner edges of a mesh', (tester) async {
        await load(tester);
        final pixels = await _render(tester, [_split], mode);
        _expectInnerLines(pixels, reason: 'one mesh');
        expect(
          _red(pixels, _diagonal),
          mode == DebugMode.triangles
              ? greaterThan(_red(pixels, _between) + 20)
              : _red(pixels, _between),
        );
      });

      testWidgets('comes and goes with the debug mode', (tester) async {
        await load(tester);
        final plain = await _render(tester, [_split], null);
        expect(_red(plain, _down), _red(plain, _between));
        _expectInnerLines(
          await _render(tester, [_split], mode),
          reason: 'after no debug mode',
        );
        expect(await _render(tester, [_split], DebugMode.none), plain);
      });

      testWidgets('draws over the meshes above', (tester) async {
        await load(tester);
        _expectInnerLines(
          await _render(tester, [_split, _whole], mode),
          reason: 'under another mesh',
        );
      });

      testWidgets('draws over scatter and grain', (tester) async {
        await load(tester);
        for (final grain in const [
          OMeshGrain(amount: 0),
          OMeshGrain(scatter: 0),
          OMeshGrain(),
        ]) {
          for (final meshes in [
            [_split],
            [_split, _whole],
          ]) {
            _expectInnerLines(
              await _render(tester, meshes, mode, grain: grain),
              reason: '${meshes.length} meshes with $grain',
            );
          }
        }
      });

      testWidgets('does not fade or blend with the mesh', (tester) async {
        await load(tester);
        final faint = _split
            .setOpacity(0.1)
            .setBlendMode(OMeshBlendMode.multiply);
        final pixels = await _render(tester, [_whole, faint], mode);
        final solid = await _render(tester, [_whole, _split], mode);
        for (final place in [_down, _across]) {
          expect(_red(pixels, place), closeTo(_red(solid, place), 3));
        }
      });

      testWidgets('draws nothing for a mesh with an opacity of 0', (
        tester,
      ) async {
        await load(tester);
        expect(
          await _render(tester, [_whole, _split.setOpacity(0)], mode),
          await _render(tester, [_whole], mode),
        );
      });

      testWidgets('stays in the rect of an $OMeshRectPaint', (tester) async {
        final provider = (await tester.runAsync(OMeshShaderProvider.load))!;
        addTearDown(provider.dispose);
        final paint = OMeshRectPaint(
          shaderProvider: provider,
          meshRect: _split,
          debugMode: mode,
          tessellation: 1,
        );
        const rect = Rect.fromLTRB(10, 10, 30, 30);
        final recorder = ui.PictureRecorder();
        paint.paint(Canvas(recorder), rect);
        final picture = recorder.endRecording();
        final pixels = (await tester.runAsync(
          () async => await _bytes(await picture.toImage(_side, _side)),
        ))!;
        picture.dispose();

        expect(
          _red(pixels, (_middle, 13)),
          greaterThan(_red(pixels, (12, 17)) + 20),
        );
        for (var y = 0; y < _side; y++) {
          for (var x = 0; x < _side; x++) {
            if (rect.contains(Offset(x + 0.5, y + 0.5))) continue;
            expect(pixels[(y * _side + x) * 4 + 3], 0, reason: '$x, $y');
          }
        }
      });
    });
  }
}
