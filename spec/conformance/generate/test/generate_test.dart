import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/hash.dart';
import 'package:mesh/mesh.dart';
import 'package:omesh_conformance_generator/defects.dart';
import 'package:omesh_conformance_generator/fixture_json.dart';
import 'package:omesh_conformance_generator/hashes.dart';
import 'package:omesh_conformance_generator/renders.dart';
import 'package:omesh_conformance_generator/stacks.dart';

/// The folder to write to. By default the `conformance` folder.
const _out = String.fromEnvironment('OUT', defaultValue: '..');

/// Whether to write wrong renders instead, in a folder for each defect.
const _defects = bool.fromEnvironment('DEFECTS');

void main() {
  test('every hash gives its meshes back, opacity in steps of 0.5%', () {
    for (final id in stacks.keys) {
      expect(
        getMeshesFromHash(getHashFromMeshes(meshesOf(id))),
        [
          for (final mesh in meshesOf(id))
            mesh.setOpacity((mesh.opacity * 200).round() / 200),
        ],
        reason: id,
      );
    }
  });

  test('every bad hash is refused', () {
    for (final MapEntry(key: id, value: hash) in badHashes().entries) {
      expect(() => getMeshesFromHash(hash), throwsA(anything), reason: id);
    }
  });

  test('every other hash gives its stack', () {
    for (final MapEntry(key: id, :value) in otherHashes().entries) {
      expect(getMeshesFromHash(value.hash), meshesOf(value.stack), reason: id);
    }
  });

  testWidgets(
    'writes the fixtures and the reference renders',
    (tester) async {
      await _loadShaders(tester);
      final folder = Directory('$_out/renders');
      if (folder.existsSync()) {
        for (final file in folder.listSync()) {
          if (file is File && file.path.endsWith('.png')) file.deleteSync();
        }
      }
      folder.createSync(recursive: true);
      for (final render in renders) {
        await _write(tester, render, folder.path);
      }
      File('$_out/fixtures.json').writeAsStringSync(encodeFixtures());
    },
    skip: _defects,
  );

  testWidgets(
    'writes the wrong renders',
    (tester) async {
      await _loadShaders(tester);
      for (final MapEntry(key: name, value: defect) in defects.entries) {
        final folder = Directory('$_out/$name')..createSync(recursive: true);
        for (final render in renders.where(defect.appliesTo)) {
          await _write(tester, render, folder.path, defect: defect);
        }
      }
    },
    skip: !_defects,
  );
}

Future<void> _loadShaders(WidgetTester tester) => tester.runAsync(() async {
  final provider = await OMeshShaderProvider.load();
  await provider.loadGrainShader();
  await OMeshShaderProvider.debugLoadStackGrainShader();
  provider.dispose();
});

Future<void> _write(
  WidgetTester tester,
  Render reference,
  String folder, {
  Defect? defect,
}) async {
  final render = defect?.render?.call(reference) ?? reference;
  final meshes = meshesOf(render.stack);
  final ratio = render.devicePixelRatio;
  tester.view
    ..devicePixelRatio = ratio
    ..physicalSize = render.size * ratio;
  addTearDown(tester.view.reset);

  final drawn = defect?.meshes?.call(meshes) ?? meshes;
  final gradients = [
    for (final list
        in (defect?.separate ?? false)
            ? [
                for (final mesh in drawn) [mesh],
              ]
            : [drawn])
      OMeshGradient(
        meshes: list,
        tessellation: render.tessellation,
        dither: render.dither,
        grain: render.grain,
      ),
  ];
  var picture = gradients.length == 1
      ? gradients.single
      : Stack(
          alignment: Alignment.center,
          fit: StackFit.expand,
          children: gradients,
        ) as Widget;
  picture = defect?.wrap?.call(picture) ?? picture;
  if (render.rect case final rect?) {
    picture = Stack(
      alignment: Alignment.center,
      children: [Positioned.fromRect(rect: rect, child: picture)],
    );
  }
  if (render.backdrop case final backdrop?) {
    picture = ColoredBox(color: backdrop, child: picture);
  }

  final key = GlobalKey();
  await tester.pumpWidget(RepaintBoundary(key: key, child: picture));
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  expect(boundary.size, render.size);
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: ratio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    File('$folder/${render.name}.png')
        .writeAsBytesSync(data!.buffer.asUint8List());
  });
}
