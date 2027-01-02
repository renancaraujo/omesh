import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:mesh/hash.dart';
import 'package:mesh/mesh.dart';
import 'package:omesh_conformance_generator/hashes.dart';
import 'package:omesh_conformance_generator/lerps.dart';
import 'package:omesh_conformance_generator/meshes.dart';
import 'package:omesh_conformance_generator/renders.dart';
import 'package:omesh_conformance_generator/stacks.dart';

/// The meshes of the stack [id], bottom first.
List<OMeshRect> meshesOf(String id) => _named(stacks[id]!);

List<OMeshRect> _named(List<String> ids) => [
  for (final id in ids) meshes[id]!,
];

/// The text of `fixtures.json`, with one line for each entry.
String encodeFixtures() {
  final sections = {
    'meshes': [
      for (final MapEntry(key: id, value: mesh) in meshes.entries)
        {'id': id, 'mesh': _mesh(mesh)},
    ],
    'stacks': [for (final id in stacks.keys) _stack(id)],
    'renders': [for (final render in renders) _render(render)],
    'badHashes': [
      for (final MapEntry(key: id, value: hash) in badHashes().entries)
        {'id': id, 'hash': hash},
    ],
    'otherHashes': [
      for (final MapEntry(key: id, :value) in otherHashes().entries)
        {'id': id, 'stack': value.stack, 'hash': value.hash},
    ],
    'lerps': [
      for (final (:id, :from, :to, :t) in listLerps)
        {
          'id': id,
          'from': from,
          'to': to,
          't': t,
          'meshes': [
            for (final mesh in OMeshRect.lerpList(_named(from), _named(to), t))
              _mesh(mesh),
          ],
        },
    ],
    'grainLerps': [
      for (final (:id, :from, :to, :t) in grainLerps)
        {
          'id': id,
          'from': _grain(from),
          'to': _grain(to),
          't': t,
          'grain': _grain(OMeshGrain.lerp(from, to, t)),
        },
    ],
  };
  final text = [
    for (final MapEntry(key: name, value: entries) in sections.entries)
      '"$name": [\n${entries.map(jsonEncode).join(',\n')}\n]',
  ].join(',\n');
  return '{\n$text\n}\n';
}

Map<String, Object?> _stack(String id) {
  final stack = meshesOf(id);
  final hash = getHashFromMeshes(stack);
  final meshesV2 = getMeshesFromHash(hash);
  final hashV1 = _hashV1(stack);
  final meshV1 = hashV1 == null ? null : getMeshesFromHash(hashV1).single;
  return {
    'id': id,
    'meshes': stacks[id],
    'hashV2': hash,
    'binaryV2Hex': [
      for (final byte in OMeshBinaryFormatCodec.v2.encode(stack))
        byte.toRadixString(16).padLeft(2, '0'),
    ].join(),
    'meshesV2': listEquals(meshesV2, stack)
        ? null
        : [for (final mesh in meshesV2) _mesh(mesh)],
    'hashV1': hashV1,
    'meshV1': meshV1 == null || meshV1 == stack.single ? null : _mesh(meshV1),
  };
}

/// Null when format v1 cannot hold [stack].
String? _hashV1(List<OMeshRect> stack) {
  if (stack.length != 1) return null;
  final mesh = stack.single;
  if (mesh.width > 15 ||
      mesh.height > 15 ||
      mesh.blendMode != OMeshBlendMode.normal ||
      mesh.opacity != 1) {
    return null;
  }
  return getHashFromMeshes(stack, codec: OMeshBinaryFormatCodec.v1);
}

Map<String, Object?> _render(Render render) => {
  'file': 'renders/${render.name}.png',
  'stack': render.stack,
  'width': render.size.width.toInt(),
  'height': render.size.height.toInt(),
  'devicePixelRatio': render.devicePixelRatio,
  'tessellation': render.tessellation,
  'dither': render.dither,
  'grain': _grain(render.grain),
  'rect': switch (render.rect) {
    null => null,
    final rect => {
      'left': rect.left,
      'top': rect.top,
      'width': rect.width,
      'height': rect.height,
    },
  },
  'backdrop': _color(render.backdrop),
  'kind': render.kind,
};

Map<String, Object?>? _grain(OMeshGrain? grain) => grain == null
    ? null
    : {
        'amount': grain.amount,
        'scatter': grain.scatter,
        'shadows': grain.shadows,
        'midtones': grain.midtones,
        'highlights': grain.highlights,
        'seed': grain.seed,
      };

Map<String, Object?> _mesh(OMeshRect mesh) => {
  'width': mesh.width,
  'height': mesh.height,
  'colorSpace': mesh.colorSpace.name,
  'smoothColors': mesh.smoothColors,
  'fallbackColor': _color(mesh.fallbackColor),
  'backgroundColor': _color(mesh.backgroundColor),
  'blendMode': mesh.blendMode.name,
  'opacity': mesh.opacity,
  'vertices': [for (final vertex in mesh.vertices) _vertex(vertex)],
  'colors': [for (final color in mesh.colors) _color(color)],
};

Map<String, Object?> _vertex(OVertex vertex) => {
  ..._point(vertex),
  if (vertex is BezierOVertex)
    for (final (side, point) in [
      ('north', vertex.north),
      ('east', vertex.east),
      ('south', vertex.south),
      ('west', vertex.west),
    ])
      if (point != null) side: _point(point),
};

Map<String, Object?> _point(OVertex point) => {'x': point.x, 'y': point.y};

Map<String, Object?>? _color(Color? color) => color == null
    ? null
    : {
        'r': color.r,
        'g': color.g,
        'b': color.b,
        'a': color.a,
        'colorSpace': color.colorSpace.name,
      };
