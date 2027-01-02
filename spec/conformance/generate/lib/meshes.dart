import 'dart:typed_data';
import 'dart:ui';

import 'package:mesh/mesh.dart';

/// The meshes of the test suite by id. Stacks refer to meshes by these ids.
final Map<String, OMeshRect> meshes = {
  // One mesh for each stack.
  'very_simple': _verySimple,
  'simple': _simple,
  'simple_linear': _simple.setColorSpace(OMeshColorSpace.linear),
  'simple_lab': _simple.setColorSpace(OMeshColorSpace.lab),
  'simple_xyy': _simple.setColorSpace(OMeshColorSpace.xyY),
  'simple_sharp': _simple.setSmoothColors(false),
  'custom': _custom,
  'complex': _complex,
  'color_spaces': _colorSpaces,
  'translucent': _translucent,
  for (final space in OMeshColorSpace.values)
    'clear_${space.name.toLowerCase()}': _clear.setColorSpace(space),
  'bezier': _bezier,
  'nulls_fallback': _nulls.copyWith(fallbackColor: const Color(0xff2f6fde)),
  'nulls_clear': _nulls,
  'wide_colors': _wideColors,
  'folded': _folded(_foldedOpaque),
  'folded_clear': _folded(_foldedClear),
  'inset': _inset,
  'half': _simple.setOpacity(0.5),
  'clear_background': _clear.copyWith(
    backgroundColor: _color(ColorSpace.extendedSRGB, 1.5, -0.2, 0.3, 0.5),
  ),
  'self_folded': _selfFolded,
  'black_xyy': _blackXyy,
  'contrast': _contrast,
  'extremes': _extremes,

  // The meshes of the stacks, bottom first.
  'base': _base,
  'middle': _middle,
  for (final mode in OMeshBlendMode.values)
    'top_${mode.name}': _top.setBlendMode(mode),
  'top_normal_faded': _top.setOpacity(0.4),
  'top_multiply_faded': _top.copyWith(
    blendMode: OMeshBlendMode.multiply,
    opacity: 0.55,
  ),
  'top_background': _top.copyWith(
    blendMode: OMeshBlendMode.multiply,
    opacity: 0.6,
    backgroundColor: const Color(0xff7fd4c1),
  ),
  'bottom_multiply': _middle.setBlendMode(OMeshBlendMode.multiply),
  'glow_left': _glow(const Color(0xffff4d6d), 0.2),
  'glow_right': _glow(
    const Color(0xff3a86ff),
    0.8,
  ).setBlendMode(OMeshBlendMode.screen),
  for (var i = 0; i < _veilModes.length; i++) 'veil_$i': _veil(i),
  'mixed_wide': _mixedWide,
  'mixed_tall': _mixedTall,

  // Meshes for the hashes only. They have no reference render.
  'hash_colors': _hashColors,
  'hash_float32': _hashCoordinates(_float32),
  'hash_float64': _hashCoordinates((value) => value),
  'hash_example': _hashExample,
  for (final MapEntry(key: name, value: opacity) in _hashOpacities.entries)
    'hash_opacity_$name': _verySimple.setOpacity(opacity),
  'hash_wide_palette': _large((index) => index),
  'hash_wide_count': _large((index) => index % 3),

  // Meshes for the lerps only.
  'lerp_bezier': _lerpBezier,
};

final _verySimple = OMeshRect(
  width: 2,
  height: 2,
  vertices: [
    (0.0, 0.0).v, (1.0, 0.0).v, // Row 1
    (0.0, 1.0).v, (1.0, 1.0).v, // Row 2
  ],
  colors: const [
    null, Color(0xff4693a9), // Row 1
    null, Color(0xff4693a9), // Row 2
  ],
);

final _simple = OMeshRect(
  width: 3,
  height: 3,
  vertices: [
    (0.00, -0.08).v,
    (0.58, -0.05).v,
    (1.36, 0.04).v, // Row 1

    (0.00, 0.31).v,
    (0.44, 0.63).v,
    (1.11, 0.4).v, // Row 2

    (0.0, 1.01).v,
    (1.0, 1.0).v,
    (1.0, 0.73).v, // Row 3
  ],
  colors: const [
    Color(0xffa52b68),
    Color(0xff4693a9),
    Color(0xff4693a9), // Row 1

    Color(0xffa52ba0),
    Color(0xffe8dad4),
    Color(0xff4693a9), // Row 2

    Color(0xff9715a9),
    Color(0xff4693a9),
    Color(0xff4693a9), // Row 3
  ],
);

final _custom = OMeshRect(
  width: 5,
  height: 4,
  colorSpace: OMeshColorSpace.xyY,
  fallbackColor: const Color(0xff0e0e0e),
  vertices: [
    (-0.07, -0.04).v, (0.27, -0.07).v, (0.52, -0.08).v, (0.79, -0.07).v,
    (1.08, -0.08).v, // Row 1
    (-0.02, 0.41).v.bezier(north: (-0.03, 0.3).v, east: (0.15, 0.43).v),
    (0.52, 0.48).v.bezier(north: (0.54, 0.26).v, west: (0.38, 0.39).v),
    (0.57, 0.6).v.bezier(
      north: (0.66, 0.42).v,
      east: (0.69, 0.65).v,
      west: (0.52, 0.56).v,
    ),
    (0.75, 0.33).v.bezier(south: (0.8, 0.53).v),
    (1, 0.33).v, // Row 2
    (0, 0.67).v,
    (0.4, 0.6).v.bezier(south: (0.29, 0.62).v),
    (0.51, 0.71).v,
    (0.75, 0.67).v,
    (1, 0.67).v, // Row 3
    (-0.15, 1.09).v, (0.23, 1.08).v, (0.5, 1.1).v, (0.77, 1.14).v,
    (1.06, 1.06).v, // Row 4
  ],
  colors: const [
    Color(0xffc1aaa2), Color(0xffff0018), Color(0xffff0053),
    Color(0xffffb266), Color(0xffd3ff60), // Row 1
    Color(0xffff0053), Color(0xffff0053), Color(0xffff70c8),
    Color(0xffff0053), Color(0xffff0053), // Row 2
    Color(0xffff0053), Color(0xffff70c8), Color(0xffff0053),
    Color(0xffff0053), Color(0xffff0053), // Row 3
    Color(0xff9883a9), Color.fromARGB(255, 34, 16, 16), Color(0xffde9a9a),
    Color(0xffde9a9a), Color(0xffde9a9a), // Row 4
  ],
);

final _complex = OMeshRect(
  width: 5,
  height: 5,
  fallbackColor: const Color(0xffade3fa),
  backgroundColor: const Color(0xffcae3ec),
  vertices: [
    (-0.06, -0.01).v,
    (0.24, -0.07).v,
    (0.51, -0.11).v,
    (0.74, -0.05).v,
    (1.03, -0.02).v, // Row 1

    (-0.04, 0.34).v,
    (0.25, 0.29).v,
    (0.51, 0.17).v,
    (0.75, 0.25).v,
    (1.03, 0.27).v, // Row 2

    (-0.05, 0.44).v,
    (0.15, 0.61).v.bezier(east: (0.25, 0.57).v, west: (0.05, 0.65).v),
    (0.48, 0.44).v.bezier(east: (0.66, 0.43).v, west: (0.3, 0.47).v),
    (0.81, 0.51).v.bezier(east: (0.89, 0.51).v, west: (0.68, 0.48).v),
    (1.03, 0.4).v, // Row 3

    (-0.06, 0.67).v,
    (0.15, 0.65).v.bezier(east: (0.25, 0.61).v, west: (0.07, 0.68).v),
    (0.48, 0.54).v.bezier(east: (0.69, 0.55).v, west: (0.28, 0.56).v),
    (0.92, 0.67).v.bezier(north: (0.92, 0.6).v),
    (1.03, 0.7).v, // Row 4

    (-0.03, 1.04).v,
    (0.35, 1.02).v,
    (0.65, 1.06).v,
    (0.93, 1.02).v,
    (1.07, 1.03).v, // Row 5
  ],
  colors: const [
    null,
    null,
    null,
    null,
    null, // Row 1

    Color(0xffeef8ff),
    Color(0xffd5ebff),
    Color(0xffedf5ff),
    Color(0xffedf5ff),
    Color(0xffedf5ff), // Row 2

    Color(0x73efe8ff),
    Color(0x73efe8ff),
    Color(0x54efe8ff),
    Color(0x73efe8ff),
    Color(0x73efe8ff), // Row 3

    Color(0xff003e48),
    Color(0xff00495b),
    Color(0xff004e5b),
    Color(0xff004e5b),
    Color(0xff004e5b), // Row 4

    Color(0xf7010c0c),
    Color(0xf7011515),
    Color(0xf7011e1e),
    Color(0xf7013131),
    Color(0xff025352), // Row 5
  ],
);

const _displayP3Color = Color.from(
  alpha: 1,
  red: 0.4,
  green: 0.59,
  blue: 0.65,
  colorSpace: ColorSpace.displayP3,
);

final _colorSpaces = OMeshRect(
  width: 3,
  height: 3,
  colorSpace: OMeshColorSpace.xyY,
  fallbackColor: const Color(0xff0e0e0e),
  vertices: [
    (0.00, -0.08).v,
    (0.58, -0.05).v,
    (1.36, 0.04).v, // Row 1

    (0.00, 0.31).v,
    (0.44, 0.63).v,
    (1.11, 0.4).v, // Row 2

    (0.0, 1.01).v,
    (1.0, 1.0).v,
    (1.0, 0.73).v, // Row 3
  ],
  colors: const [
    Color(0xffa52b68),
    _displayP3Color,
    Color(0xff4693a9), // Row 1

    Color(0xffa52ba0),
    null,
    _displayP3Color, // Row 2

    Color(0xff9715a9),
    null,
    _displayP3Color, // Row 3
  ],
);

final _translucent = OMeshRect(
  width: 2,
  height: 2,
  backgroundColor: const Color(0xff171721),
  vertices: [
    (0.0, 0.0).v, (1.0, 0.0).v, //
    (0.0, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0x12171721), Color(0x34f84f39), //
    Color(0x388f89fa), Color(0x34f985e1), //
  ],
);

/// See-through colors with no background color.
final _clear = OMeshRect(
  width: 3,
  height: 3,
  vertices: [
    (0.0, 0.0).v, (0.5, 0.0).v, (1.0, 0.0).v, //
    (0.0, 0.5).v, (0.6, 0.4).v, (1.0, 0.5).v, //
    (0.0, 1.0).v, (0.5, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0x00ff3b30), Color(0x80ffcc00), Color(0xff34c759), //
    Color(0xc05856d6), Color(0x40808080), Color(0x8000c7be), //
    Color(0xff202020), Color(0x60af52de), Color(0x00000000), //
  ],
);

/// Control points on every side, some of them far from their vertex.
final _bezier = OMeshRect(
  width: 3,
  height: 3,
  vertices: [
    (0.0, 0.0).v.bezier(east: (0.2, 0.25).v, south: (0.2, 0.2).v),
    (0.5, 0.0).v.bezier(
      east: (0.6, 0.2).v,
      south: (0.3, 0.2).v,
      west: (0.4, -0.2).v,
    ),
    (1.0, 0.0).v.bezier(south: (0.8, 0.2).v, west: (0.8, 0.1).v),
    (0.0, 0.5).v.bezier(
      north: (-0.1, 0.4).v,
      east: (0.25, 0.8).v,
      south: (0.1, 0.7).v,
    ),
    (0.5, 0.5).v.bezier(
      north: (0.75, 0.35).v,
      east: (0.65, 0.75).v,
      south: (0.25, 0.65).v,
      west: (0.35, 0.25).v,
    ),
    (1.0, 0.5).v.bezier(west: (0.8, 0.2).v),
    (0.0, 1.0).v.bezier(north: (0.1, 0.9).v),
    (0.5, 1.0).v.bezier(north: (0.7, 0.8).v, west: (0.3, 0.8).v),
    (1.0, 1.0).v,
  ],
  colors: const [
    Color(0xfff94144), Color(0xfff8961e), Color(0xfff9c74f), //
    Color(0xff90be6d), Color(0xff1d3557), Color(0xff43aa8b), //
    Color(0xff577590), Color(0xfff1faee), Color(0xff9b5de5), //
  ],
);

/// Vertices without a color, one of them at a corner.
final _nulls = OMeshRect(
  width: 4,
  height: 3,
  vertices: [
    (0.0, 0.0).v, (0.3, 0.0).v, (0.7, 0.0).v, (1.0, 0.0).v, //
    (0.0, 0.5).v, (0.4, 0.4).v, (0.6, 0.6).v, (1.0, 0.5).v, //
    (0.0, 1.0).v, (0.3, 1.0).v, (0.7, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0xffffbe0b), null, null, Color(0xfffb5607), //
    null, null, Color(0xffff006e), null, //
    Color(0xff8338ec), null, null, null, //
  ],
);

/// Display P3 colors and extended sRGB colors outside of 0 to 1, over a
/// Display P3 background color.
final _wideColors = OMeshRect(
  width: 3,
  height: 2,
  backgroundColor: _color(ColorSpace.displayP3, 0.1, 0.8, 0.2),
  vertices: [
    (0.0, 0.0).v, (0.5, 0.0).v, (1.0, 0.0).v, //
    (0.0, 1.0).v, (0.5, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: [
    _color(ColorSpace.displayP3, 1, 0.2, 0.1),
    _color(ColorSpace.displayP3, 0.1, 0.3, 0.9, 0.5),
    _color(ColorSpace.sRGB, 0.1, 0.8, 0.2, 0), //
    _color(ColorSpace.extendedSRGB, 1.2, 0.9, -0.2),
    _color(ColorSpace.extendedSRGB, -0.15, 1.1, 0.4, 0.8),
    _color(ColorSpace.displayP3, 0.9, 0.9, 0.2), //
  ],
);

/// A mesh whose first row of vertices is below the second, so the top
/// patches cover part of the bottom ones.
OMeshRect _folded(List<Color> colors) => OMeshRect(
  width: 3,
  height: 3,
  vertices: [
    (0.0, 0.7).v, (0.5, 0.75).v, (1.0, 0.7).v, //
    (0.0, 0.25).v, (0.65, 0.3).v, (1.0, 0.2).v, //
    (0.0, 1.0).v, (0.5, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: colors,
);

const _foldedOpaque = [
  Color(0xffff3b30), Color(0xffffcc00), Color(0xff34c759), //
  Color(0xff5856d6), Color(0xff808080), Color(0xff00c7be), //
  Color(0xff202020), Color(0xffaf52de), Color(0xff007aff), //
];

const _foldedClear = [
  Color(0x20ff3b30), Color(0x80ffcc00), Color(0x30000000), //
  Color(0x405856d6), Color(0xc0808080), Color(0x6000c7be), //
  Color(0xff202020), Color(0x50af52de), Color(0x80007aff), //
];

/// A mesh that leaves part of the painted area to the background color.
final _inset = OMeshRect(
  width: 2,
  height: 2,
  backgroundColor: const Color(0xffe9c46a),
  vertices: [
    (0.25, 0.3).v, (0.7, 0.25).v, //
    (0.3, 0.7).v, (0.75, 0.75).v, //
  ],
  colors: const [
    Color(0xff264653), Color(0xff2a9d8f), //
    Color(0xffe76f51), Color(0xfff4a261), //
  ],
);

/// One patch that folds over itself, so the order of its triangles shows.
final _selfFolded = OMeshRect(
  width: 2,
  height: 2,
  vertices: [
    (0.1, 0.1).v.bezier(east: (1.8, 0.1).v),
    (0.9, 0.1).v.bezier(west: (-0.8, 0.1).v), //
    (0.1, 0.9).v.bezier(east: (1.8, 0.9).v),
    (0.9, 0.9).v.bezier(west: (-0.8, 0.9).v), //
  ],
  colors: const [
    Color(0xffff3b30), Color(0xff007aff), //
    Color(0xffffcc00), Color(0xff34c759), //
  ],
);

/// Opaque black next to bright colors, which shows the chromaticity of black.
final _blackXyy = OMeshRect(
  width: 3,
  height: 2,
  colorSpace: OMeshColorSpace.xyY,
  vertices: _evenGrid(3, 2),
  colors: const [
    Color(0xff000000), Color(0xffff2000), Color(0xff000000), //
    Color(0xff2040ff), Color(0xff000000), Color(0xffffe000), //
  ],
);

const _contrastColors = [
  Color(0xffffffff), Color(0xff101010), Color(0xffff2000), //
  Color(0xff00a0ff), Color(0xffffe000), //
];

/// Small patches of very different colors, which show a scattered lookup that
/// leaves its patch.
final _contrast = OMeshRect(
  width: 5,
  height: 4,
  vertices: _evenGrid(5, 4),
  colors: [
    for (var row = 0; row < 4; row++)
      for (var col = 0; col < 5; col++) _contrastColors[(col + row * 2) % 5],
  ],
);

/// Colors with channels at or near 0 and 1, where grain has little room.
final _extremes = OMeshRect(
  width: 3,
  height: 2,
  vertices: _evenGrid(3, 2),
  colors: const [
    Color(0xff000000), Color(0xffff0000), Color(0xffffffff), //
    Color(0xff080808), Color(0xff00ff00), Color(0xfff8f8f8), //
  ],
);

List<OVertex> _evenGrid(int width, int height) => [
  for (var row = 0; row < height; row++)
    for (var col = 0; col < width; col++)
      OVertex(col / (width - 1), row / (height - 1)),
];

final _base = OMeshRect(
  width: 3,
  height: 3,
  vertices: [
    (0.0, 0.0).v, (0.4, 0.0).v, (1.0, 0.0).v, //
    (0.0, 0.6).v, (0.55, 0.45).v, (1.0, 0.4).v, //
    (0.0, 1.0).v, (0.6, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0xff14213d), Color(0xffe63946), Color(0xfff4d35e), //
    Color(0xff3a5a98), Color(0xffc77dff), Color(0xff2a9d8f), //
    Color(0xffd9ed92), Color(0xff6d6875), Color(0xff10002b), //
  ],
);

final _middle = OMeshRect(
  width: 2,
  height: 3,
  vertices: [
    (0.0, 0.0).v, (1.0, 0.0).v, //
    (0.0, 0.4).v, (1.0, 0.6).v, //
    (0.0, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0x0000b4d8), Color(0x9000b4d8), //
    Color(0xa0ff9f1c), Color(0x20ffffff), //
    Color(0x40ff006e), Color(0xb0ff006e), //
  ],
);

final _top = OMeshRect(
  width: 3,
  height: 2,
  vertices: [
    (0.0, 0.0).v, (0.5, 0.0).v, (1.0, 0.0).v, //
    (0.0, 1.0).v, (0.5, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0xffff8c42), Color(0xe0247ba0), Color(0xfff2e8cf), //
    Color(0xff1b4332), Color(0xffd81159), Color(0xc08f2d56), //
  ],
);

/// A see-through spot of [color] at [x], clear around it.
OMeshRect _glow(Color color, double x) => OMeshRect(
  width: 3,
  height: 3,
  vertices: [
    (0.0, 0.0).v, (x, 0.0).v, (1.0, 0.0).v, //
    (0.0, 0.5).v, (x, 0.5).v, (1.0, 0.5).v, //
    (0.0, 1.0).v, (x, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: [
    for (var i = 0; i < 9; i++)
      color.withValues(alpha: i == 4 ? 0.9 : (i.isEven ? 0 : 0.3)),
  ],
);

const _veilModes = [
  (OMeshBlendMode.normal, 1.0),
  (OMeshBlendMode.normal, 0.5),
  (OMeshBlendMode.multiply, 0.7),
  (OMeshBlendMode.screen, 0.6),
  (OMeshBlendMode.overlay, 0.8),
  (OMeshBlendMode.softLight, 1.0),
  (OMeshBlendMode.difference, 0.3),
  (OMeshBlendMode.luminosity, 0.25),
];

const _veilColors = [
  Color(0xffef476f), Color(0xffffd166), Color(0xff06d6a0), //
  Color(0xff118ab2), Color(0xff073b4c), Color(0xffffffff), //
];

/// One of eight meshes that each have their own colors and blending.
OMeshRect _veil(int index) {
  final (mode, opacity) = _veilModes[index];
  Color color(int corner) => _veilColors[(index + corner) % 6].withValues(
    alpha: index == 0 ? 1 : 1 - 0.2 * corner,
  );
  return OMeshRect(
    width: 2,
    height: 2,
    blendMode: mode,
    opacity: opacity,
    vertices: [
      (0.0, 0.0).v, (1.0, 0.0).v, //
      (0.0, 1.0).v, (1.0, 1.0).v, //
    ],
    colors: [color(0), color(1), color(2), color(3)],
  );
}

final _mixedWide = OMeshRect(
  width: 5,
  height: 2,
  colorSpace: OMeshColorSpace.xyY,
  blendMode: OMeshBlendMode.softLight,
  vertices: [
    for (final y in [0.0, 1.0])
      for (var x = 0; x < 5; x++) OVertex(x / 4, y),
  ],
  colors: const [
    Color(0xffffffff), Color(0xff222222), Color(0xffffd60a), //
    Color(0xff003566), Color(0xffffffff), //
    Color(0xff000814), Color(0xffffc300), Color(0xff222222), //
    Color(0xffffffff), Color(0xff001d3d), //
  ],
);

final _mixedTall = OMeshRect(
  width: 2,
  height: 4,
  colorSpace: OMeshColorSpace.linear,
  smoothColors: false,
  vertices: [
    for (var y = 0; y < 4; y++) ...[
      OVertex(0.1, y / 3),
      OVertex(0.9, y / 3),
    ],
  ],
  colors: const [
    Color(0x00ffffff), Color(0xffd00000), //
    Color(0xff3f88c5), Color(0x40ffba08), //
    Color(0x40ffba08), Color(0xff136f63), //
    Color(0xffd00000), Color(0x00032b43), //
  ],
);

Color _color(ColorSpace space, double r, double g, double b, [double a = 1]) =>
    Color.from(alpha: a, red: r, green: g, blue: b, colorSpace: space);

double _float32(double value) => (Float32List(1)..[0] = value)[0];

/// Opacities whose byte shows how an encoder rounds, by name.
const _hashOpacities = {
  'zero': 0.0,
  'step': 0.005,
  'third': 1 / 3,
  // The product with 200 is 2.5.
  'halfway': 0.0125,
  // The product is 10.5 in 64-bit floats, and just below it in exact numbers.
  'halfway_product': 0.0525,
  // The product is just below 0.5, and adding 0.5 to it gives 1.
  'below_halfway': 0.0024999999999999996,
  // The product is just below 14.5, and 14.5 in 32-bit floats.
  'float64': 0.0725,
};

/// Every encoding of a color in every color space tag, and a missing color.
final _hashColors = OMeshRect(
  width: 4,
  height: 4,
  fallbackColor: _color(ColorSpace.displayP3, 0.25, 0.5, 0.75),
  backgroundColor: const Color(0x80112233),
  vertices: [
    for (var i = 0; i < 16; i++) OVertex((i % 4) / 4, (i ~/ 4) / 4),
  ],
  colors: [
    for (final space in ColorSpace.values) ...[
      _color(space, 51 / 255, 102 / 255, 204 / 255), // 8 bits, opaque
      _color(space, 51 / 255, 102 / 255, 204 / 255, 128 / 255), // 8 bits
      _color(space, 0.1234, 0.5, 0.75, 0.9), // fixed16
      _color(space, _float32(0.1), _float32(0.7), 0.5), // float32
      _color(space, 1 / 3, 2 / 3, 0.1), // float64
    ],
    null,
  ],
);

/// Coordinates that need more than fixed16, control points included.
OMeshRect _hashCoordinates(double Function(double) convert) {
  OVertex point(double x, double y) => OVertex(convert(x), convert(y));
  return OMeshRect(
    width: 3,
    height: 2,
    colorSpace: OMeshColorSpace.lab,
    vertices: [
      point(0, 0),
      point(
        1 / 3,
        -0.1,
      ).bezier(east: point(0.4, 1 / 7), west: point(0.2, -1 / 7)),
      point(1, 0).bezier(south: point(0.95, 1 / 3)),
      point(0, 1).bezier(north: point(1 / 9, 2 / 3)),
      point(2 / 3, 5.5),
      point(1, 1).bezier(
        north: point(1.1, 0.7),
        east: point(1.2, 0.8),
        south: point(1.3, 0.9),
        west: point(0.7, 1.1),
      ),
    ],
    colors: const [
      Color(0xffff0000), Color(0xff00ff00), Color(0xff0000ff), //
      Color(0xffff0000), null, Color(0xff0000ff), //
    ],
  );
}

/// The example of the v2 format in the formal specification.
final _hashExample = OMeshRect(
  width: 2,
  height: 2,
  backgroundColor: const Color(0xffffffff),
  blendMode: OMeshBlendMode.screen,
  opacity: 0.5,
  vertices: [
    (0.0, 0.0).v, (1.0, 0.0).v.bezier(west: (0.7, 0.1).v), //
    (0.0, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0xffff0000), null, //
    Color(0x800000ff), Color(0xffff0000), //
  ],
);

/// A mesh with some of the control points of [_bezier], in other places.
final _lerpBezier = OMeshRect(
  width: 3,
  height: 3,
  vertices: [
    for (final (index, vertex) in _bezier.vertices.indexed)
      switch (vertex) {
        BezierOVertex(:final east?) when index.isEven =>
          vertex.toOVertex().bezier(east: east + (0.1, -0.05).v),
        BezierOVertex() when index.isOdd => vertex * 0.9,
        _ => vertex,
      },
  ],
  colors: _simple.colors,
);

/// A mesh with more than 255 vertices, colored by [pick].
OMeshRect _large(int Function(int index) pick) => OMeshRect(
  width: 16,
  height: 17,
  vertices: [
    for (var i = 0; i < 272; i++) OVertex((i % 16) / 16, (i ~/ 16) / 16),
  ],
  colors: [
    for (var i = 0; i < 272; i++)
      Color(0xff000000 | (pick(i) * 7919) & 0xffffff),
  ],
);
