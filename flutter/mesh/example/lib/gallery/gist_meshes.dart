// Meshes authored by hand on the O'Mesh playground.
//
// These were exported in the playground's early compact format (a 5x5 grid
// that stores only the vertices and colors that differ from the defaults,
// plus the four corner colors) and are transcribed here as plain
// [OMeshRect]s.
// ignore_for_file: prefer_const_constructors
// ignore_for_file: prefer_const_literals_to_create_immutables

import 'dart:ui';

import 'package:mesh/mesh.dart';

final gistComet1 = OMeshRect(
  width: 5,
  height: 5,
  backgroundColor: const Color(0xff000000),
  vertices: [
    (0.0, 0.0).v, (0.25, 0.0).v, (0.5, 0.0).v, (0.75, 0.0).v, (1.0, 0.0).v, //
    (0.0, 0.25).v, (0.033, 0.099).v, (0.336, 0.221).v, (0.641, 0.232).v,
    (1.0, 0.25).v, //
    (0.0, 0.5).v, (0.259, 0.403).v, (0.644, 0.626).v, (0.711, 0.535).v,
    (1.0, 0.5).v, //
    (0.0, 0.75).v, (0.401, 0.632).v, (0.569, 0.752).v, (0.75, 0.75).v,
    (1.0, 0.75).v, //
    (0.0, 1.0).v, (0.25, 1.0).v, (0.5, 1.0).v, (0.75, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0xff191919), null, null, null, Color(0xff380052), //
    null, null, null, null, null, //
    null, null, Color(0xffffeedf), null, null, //
    null, null, null, null, null, //
    Color(0xff050330), null, null, null, Color(0xffa90047), //
  ],
);

final gistComet2 = OMeshRect(
  width: 5,
  height: 5,
  backgroundColor: const Color(0xff000000),
  vertices: [
    (0.0, 0.0).v, (0.25, 0.0).v, (0.5, 0.0).v, (0.75, 0.0).v, (1.0, 0.0).v, //
    (0.0, 0.25).v, (0.033, 0.099).v, (0.393, 0.301).v, (0.531, 0.352).v,
    (1.0, 0.25).v, //
    (0.0, 0.5).v, (0.33, 0.448).v, (0.644, 0.626).v, (0.692, 0.498).v,
    (1.0, 0.5).v, //
    (0.0, 0.75).v, (0.429, 0.597).v, (0.569, 0.752).v, (0.75, 0.75).v,
    (1.0, 0.75).v, //
    (0.0, 1.0).v, (0.25, 1.0).v, (0.5, 1.0).v, (0.75, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0xff191919), null, null, null, Color(0xff380052), //
    null, null, null, null, null, //
    null, null, Color(0xffffeedf), null, null, //
    null, null, null, null, null, //
    Color(0xff050330), null, null, null, Color(0xffa90047), //
  ],
);

final gistPinkFlame = OMeshRect(
  width: 5,
  height: 5,
  backgroundColor: const Color(0xff000000),
  vertices: [
    (0.0, 0.0).v, (0.244, 0.0).v, (0.595, 0.0).v, (0.849, 0.0).v,
    (1.0, 0.0).v, //
    (0.0, 0.282).v, (0.219, 0.396).v, (0.54, 0.309).v, (0.712, 0.454).v,
    (1.0, 0.551).v, //
    (0.0, 0.615).v, (0.188, 0.61).v, (0.454, 0.582).v, (0.677, 0.581).v,
    (1.0, 0.624).v, //
    (0.0, 0.857).v, (0.176, 0.84).v, (0.407, 0.791).v, (0.684, 0.806).v,
    (1.0, 0.889).v, //
    (0.0, 1.0).v, (0.25, 1.0).v, (0.5, 1.0).v, (0.75, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0x00191919), null, null, null, Color(0x00521300), //
    null, Color(0x11ff004e), Color(0xffff0061), Color(0x22d1006d), null, //
    null, Color(0x8fff0077), Color(0xffe20060), Color(0xffff0b67), null, //
    null, Color(0x8f000000), Color(0x44000000), Color(0x44000000), null, //
    Color(0x00050330), null, null, null, Color(0x000035a9), //
  ],
);

final gistPretty = OMeshRect(
  width: 5,
  height: 5,
  backgroundColor: const Color(0xff000000),
  vertices: [
    (0.0, 0.0).v, (0.25, 0.0).v, (0.5, 0.0).v, (0.75, 0.0).v, (1.0, 0.0).v, //
    (0.0, 0.25).v, (0.262, 0.266).v, (0.382, 0.204).v, (0.767, 0.234).v,
    (1.0, 0.25).v, //
    (0.0, 0.5).v, (0.181, 0.354).v, (0.438, 0.475).v, (0.646, 0.383).v,
    (1.0, 0.5).v, //
    (0.0, 0.75).v, (0.301, 0.662).v, (0.534, 0.737).v, (0.758, 0.758).v,
    (1.0, 0.75).v, //
    (0.0, 1.0).v, (0.25, 1.0).v, (0.5, 1.0).v, (0.75, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0xfff1e4ee), null, null, null, Color(0xfff9f2f2), //
    null, null, Color(0xfff25269), null, null, //
    null, Color(0xfff22832), Color(0xfff4555d), Color(0xffcb73c8), null, //
    null, Color(0xfff22832), null, Color(0xffcb6288), null, //
    Color(0xfff9cdd5), null, null, null, Color(0xfff382b1), //
  ],
);

final gistPurple = OMeshRect(
  width: 5,
  height: 5,
  backgroundColor: const Color(0xff000000),
  vertices: [
    (0.0, 0.0).v, (0.324, 0.0).v, (0.486, 0.0).v, (0.555, 0.0).v,
    (1.0, 0.0).v, //
    (0.0, 0.082).v, (0.308, 0.189).v, (0.463, 0.369).v, (0.809, 0.222).v,
    (1.0, 0.437).v, //
    (0.0, 0.417).v, (0.319, 0.409).v, (0.513, 0.493).v, (0.751, 0.433).v,
    (1.0, 0.707).v, //
    (0.0, 0.672).v, (0.263, 0.596).v, (0.47, 0.82).v, (0.747, 0.745).v,
    (1.0, 0.912).v, //
    (0.0, 1.0).v, (0.25, 1.0).v, (0.5, 1.0).v, (0.75, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0x00000000), null, null, null, Color(0x00000000), //
    null, Color(0x665c0e7d), Color(0x99ba29ff), Color(0xff200635), null, //
    Color(0x00000000), Color(0xfff90b8a), Color(0xffff0066), Color(0xffec008b),
    null, //
    null, Color(0xfff80940), Color(0xfff81090), Color(0xffd40070), null, //
    Color(0x00000000), null, null, null, Color(0x00000000), //
  ],
);

final gistPurple2 = OMeshRect(
  width: 5,
  height: 5,
  backgroundColor: const Color(0xff000000),
  vertices: [
    (0.0, 0.0).v, (0.324, 0.0).v, (0.486, 0.0).v, (0.642, 0.0).v,
    (1.0, 0.0).v, //
    (0.0, 0.209).v, (0.308, 0.189).v, (0.54, 0.252).v, (0.89, 0.341).v,
    (1.0, 0.437).v, //
    (0.0, 0.574).v, (0.233, 0.478).v, (0.39, 0.649).v, (0.802, 0.494).v,
    (1.0, 0.707).v, //
    (0.0, 0.857).v, (0.212, 0.83).v, (0.343, 0.841).v, (0.656, 0.672).v,
    (1.0, 0.912).v, //
    (0.0, 1.0).v, (0.25, 1.0).v, (0.5, 1.0).v, (0.75, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0x00000000), null, null, Color(0x00000000), Color(0x00000000), //
    Color(0x00000000), Color(0x555c0e7d), Color(0xddff0067), Color(0xffff008b),
    null, //
    Color(0x00000000), Color(0xfff90b8a), Color(0xffff0066), Color(0xffec008b),
    null, //
    null, Color(0x44f80940), Color(0xeef80658), Color(0xfff10082), null, //
    Color(0x00000000), null, null, null, Color(0x00000000), //
  ],
);

final gistWaves1 = OMeshRect(
  width: 5,
  height: 5,
  backgroundColor: const Color(0xff000000),
  vertices: [
    (0.0, 0.0).v, (0.217, 0.0).v, (0.614, 0.0).v, (0.85, 0.0).v,
    (1.0, 0.0).v, //
    (0.0, 0.148).v, (0.218, 0.187).v, (0.558, 0.199).v, (0.867, 0.348).v,
    (1.0, 0.332).v, //
    (0.0, 0.441).v, (0.16, 0.558).v, (0.485, 0.273).v, (0.803, 0.551).v,
    (1.0, 0.393).v, //
    (0.0, 0.561).v, (0.163, 0.649).v, (0.48, 0.392).v, (0.796, 0.64).v,
    (1.0, 0.513).v, //
    (0.0, 1.0).v, (0.25, 1.0).v, (0.5, 1.0).v, (0.75, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0xffe2f5ff), null, null, null, Color(0xffcae3ec), //
    Color(0xffe9e1ff), Color(0xffe9e1ff), Color(0xffedfff5), Color(0xfffff1f9),
    Color(0xfffff1f9), //
    Color(0xffe9e1ff), Color(0xfeefe8ff), Color(0xfeefe8ff), Color(0xfeefe8ff),
    Color(0xfffff1f9), //
    Color(0xff003e48), Color(0xff00495b), Color(0xff004e5b), Color(0xff004e5b),
    Color(0xff004e5b), //
    Color(0xf5000000), null, null, null, Color(0xff025352), //
  ],
);

final gistWaves2 = OMeshRect(
  width: 5,
  height: 5,
  backgroundColor: const Color(0xff000000),
  vertices: [
    (0.0, 0.0).v, (0.217, 0.0).v, (0.614, 0.0).v, (0.85, 0.0).v,
    (1.0, 0.0).v, //
    (0.0, 0.148).v, (0.218, 0.187).v, (0.558, 0.199).v, (0.867, 0.348).v,
    (1.0, 0.332).v, //
    (0.0, 0.523).v, (0.199, 0.521).v, (0.471, 0.515).v, (0.803, 0.551).v,
    (1.0, 0.544).v, //
    (0.0, 0.613).v, (0.218, 0.608).v, (0.466, 0.608).v, (0.796, 0.64).v,
    (1.0, 0.659).v, //
    (0.0, 1.0).v, (0.25, 1.0).v, (0.5, 1.0).v, (0.75, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0xffe2f5ff), null, null, null, Color(0xffcae3ec), //
    Color(0xffe9e1ff), Color(0xffe9e1ff), Color(0xffedfff5), Color(0xfffff1f9),
    Color(0xfffff1f9), //
    Color(0xffe9e1ff), Color(0xfeefe8ff), Color(0xfeefe8ff), Color(0xfeefe8ff),
    Color(0xfffff1f9), //
    Color(0xff003e48), Color(0xff00495b), Color(0xff004e5b), Color(0xff004e5b),
    Color(0xff004e5b), //
    Color(0xf5000000), null, null, null, Color(0xff025352), //
  ],
);

/// https://gist.github.com/renancaraujo/8f68253c7fc16fe377837660c1e3ccb9
final gistSupermesh = OMeshRect(
  width: 4,
  height: 4,
  colorSpace: OMeshColorSpace.xyY,
  fallbackColor: const Color(0xff070709),
  backgroundColor: const Color(0xff070709),
  vertices: [
    (-0.05, -0.03).v,
    (0.33, 0).v,
    (0.67, 0).v,
    (1.01, -0.01).v.bezier(west: (0.81, 0).v), //

    (-0.03, 0.33).v,
    (0.3, 0.46).v,
    (0.38, 0.44).v.bezier(
          north: (0.36, 0.31).v,
          east: (0.47, 0.3).v,
          south: (0.39, 0.58).v,
        ),
    (1, 0.16).v.bezier(west: (0.85, 0.15).v), //

    (-0.05, 0.54).v,
    (0.54, 0.62).v.bezier(north: (0.53, 0.53).v, south: (0.57, 0.75).v),
    (0.63, 0.53).v.bezier(
          north: (0.57, 0.5).v,
          east: (0.66, 0.48).v,
          south: (0.67, 0.56).v,
          west: (0.6, 0.56).v,
        ),
    (1.01, 0.72).v.bezier(west: (0.96, 0.48).v), //

    (-0.1, 1.06).v,
    (0.32, 1.02).v,
    (0.63, 1.03).v.bezier(north: (0.83, 0.61).v),
    (1.03, 1.02).v, //
  ],
  colors: const [
    Color(0xfff7f0ff), null, Color(0xfff009ad), Color(0xff7a0061), //
    Color(0xffffffff), Color(0xffdfbfff), Color(0xffba1e8a),
    Color(0xff450038), //
    Color(0xfffcf2ff), Color(0xffd9edff), Color(0xffba1e8a),
    Color(0xff450038), //
    Color(0xfff9ffec), Color(0xffe0f7fb), Color(0xff6a0146),
    Color(0xff450038), //
  ],
);

const _auroraColors = <Color?>[
  null, null, null, null, null, null, //
  Color(0xff11091a), Color(0xff11091a), Color(0xff11091a), //
  Color(0xff11091a), Color(0xff11091a), Color(0xff11091a), //
  Color(0xff475a9f), Color(0xff6067bb), Color(0xffb99bfd), //
  Color(0xffd984ed), Color(0xffd089e6), Color(0xfff1d1fd), //
];

/// https://gist.github.com/renancaraujo/4d49d8d7d676c8cdd0d8fdc5f191547e
final gistAuroraLow = OMeshRect(
  width: 6,
  height: 3,
  colorSpace: OMeshColorSpace.xyY,
  fallbackColor: const Color(0xff090f1a),
  vertices: [
    (0.0, 0.0).v, (0.2, 0.0).v, (0.4, 0.0).v, //
    (0.6, 0.0).v, (0.8, 0.0).v, (1.0, 0.0).v, //

    (-0.03, 0.38).v, (0.24, 0.55).v, (0.42, 0.63).v, //
    (0.59, 0.57).v, (0.82, 0.49).v, (1.03, 0.36).v, //

    (-0.02, 1.06).v, (0.22, 1.08).v, (0.43, 1.05).v, //
    (0.63, 1.02).v, (0.82, 1.05).v, (1.02, 1.06).v, //
  ],
  colors: _auroraColors,
);

final gistAuroraHigh = OMeshRect(
  width: 6,
  height: 3,
  colorSpace: OMeshColorSpace.xyY,
  fallbackColor: const Color(0xff090f1a),
  vertices: [
    (0.0, 0.0).v, (0.19, 0.0).v, (0.4, 0.0).v, //
    (0.6, 0.0).v, (0.8, 0.0).v, (1.0, 0.0).v, //

    (-0.06, 0.43).v, (0.19, 0.16).v, (0.44, 0.08).v, //
    (0.63, 0.11).v, (0.83, 0.16).v, (1.03, 0.37).v, //

    (-0.02, 1.06).v, (0.12, 1.07).v, (0.44, 1.04).v, //
    (0.63, 1.03).v, (0.8, 1.05).v, (1.02, 1.06).v, //
  ],
  colors: _auroraColors,
);

/// `albumcover.dart` from
/// https://gist.github.com/renancaraujo/61e326ff054fc1c9da2637843adea199
final gistAlbumCover = OMeshRect(
  width: 3,
  height: 4,
  vertices: [
    (-0.06, -0.17).v,
    (0.49, -0.03).v,
    (1.03, -0.12).v, // Row 1

    (-0.13, 0.19).v,
    (0.5, 0.63).v,
    (1.08, 0.18).v, // Row 2

    (-0.09, 0.68).v,
    (0.5, 0.8).v,
    (1.04, 0.68).v, // Row 3

    (-0.11, 1.27).v,
    (0.5, 0.97).v,
    (1.05, 1.2).v, // Row 4
  ],
  colors: const [
    null,
    null,
    null, // Row 1

    Color(0xdcffa136),
    Color(0xffffe7bf),
    Color(0xcbd59244), // Row 2

    Color(0xffe60000),
    Color(0xffff0080),
    Color(0xffe60000), // Row 3

    null,
    null,
    null, // Row 4
  ],
);

/// `colgate.dart` from
/// https://gist.github.com/renancaraujo/61e326ff054fc1c9da2637843adea199
final gistColgate = OMeshRect(
  width: 4,
  height: 8,
  colorSpace: OMeshColorSpace.xyY,
  backgroundColor: Color(0xff000001),
  vertices: [
    (-0.16, -0.05).v,
    (-0.06, -0.14).v,
    (1.05, -0.04).v,
    (1.25, 0.1).v, // Row 1

    (-0.16, 0.1).v,
    (-0.05, 0.13).v.bezier(
          east: (0.19, 0.12).v,
        ),
    (1.08, 0.3).v.bezier(
          west: (0.77, 0.19).v,
        ),
    (1.25, 0.25).v, // Row 2

    (-0.16, 0.24).v,
    (-0.03, 0.31).v.bezier(
          east: (0.38, 0.28).v,
        ),
    (1.08, 0.4).v.bezier(
          west: (0.59, 0.38).v,
        ),
    (1.25, 0.39).v, // Row 3

    (-0.16, 0.38).v,
    (-0.03, 0.59).v.bezier(
          east: (0.38, 0.57).v,
        ),
    (1.09, 0.69).v.bezier(
          west: (0.76, 0.55).v,
        ),
    (1.25, 0.53).v, // Row 4

    (-0.16, 0.52).v,
    (-0.02, 0.81).v.bezier(
          east: (0.49, 0.81).v,
        ),
    (1.08, 0.81).v.bezier(
          west: (0.8, 0.69).v,
        ),
    (1.25, 0.68).v, // Row 5

    (-0.16, 0.67).v,
    (-0.03, 0.92).v.bezier(
          east: (0.49, 0.92).v,
        ),
    (1.07, 0.94).v.bezier(
          west: (0.58, 0.9).v,
        ),
    (1.25, 0.82).v, // Row 6

    (-0.16, 0.81).v,
    (-0.03, 0.95).v.bezier(
          east: (0.43, 0.92).v,
        ),
    (1.06, 0.97).v.bezier(
          west: (0.74, 0.95).v,
        ),
    (1.25, 0.96).v, // Row 7

    (-0.16, 0.97).v,
    (-0.03, 1.04).v,
    (0.99, 1.1).v,
    (1.25, 1.1).v, // Row 8
  ],
  colors: [
    null,
    Color(0xff000505),
    Color(0xff000505),
    null, // Row 1

    null,
    Color(0xff00131a),
    Color(0xff00131a),
    null, // Row 2

    null,
    Color(0xff0077a0),
    Color(0xff0077a0),
    null, // Row 3

    null,
    Color(0xffd8d2ba),
    Color(0xffd8d2ba),
    null, // Row 4

    null,
    Color(0xfff3572a),
    Color(0xffef1400),
    null, // Row 5

    null,
    Color(0xffef1400),
    Color(0xffef1400),
    null, // Row 6

    null,
    Color(0xff170101),
    Color(0xff170101),
    null, // Row 7

    null,
    Color(0xff170101),
    Color(0xff170101),
    null, // Row 8
  ],
);

/// `first.dart` from
/// https://gist.github.com/renancaraujo/61e326ff054fc1c9da2637843adea199
final gistFirst = OMeshRect(
  width: 3,
  height: 4,
  backgroundColor: Color(0xff000000),
  vertices: [
    (-0.02, -0.16).v, (0.74, 0.08).v, (1.02, 0.33).v, // Row 1
    (-0.11, 0.18).v, (0.54, 0.36).v, (1.02, 0.45).v, // Row 2
    (-0.06, 0.79).v, (0.54, 0.68).v, (1.02, 0.48).v, // Row 3
    (0.05, 1.19).v, (0.8, 0.85).v, (1.02, 0.59).v, // Row 4
  ],
  colors: const [
    null, null, null, // Row 1

    Color(0xffffa228),
    Color(0xffcb468f),
    Color(0xff3a9bff), // Row 2

    Color(0xffe60004),
    Color(0xff8d004d),
    Color(0xff1f98ff), // Row 3

    null, null, Color(0xff030303), // Row 4
  ],
);

/// `galactic_tube.dart` from
/// https://gist.github.com/renancaraujo/61e326ff054fc1c9da2637843adea199
final gistGalacticTube = OMeshRect(
  width: 3,
  height: 4,
  colorSpace: OMeshColorSpace.xyY,
  fallbackColor: Color(0xff0e0e0e),
  backgroundColor: Color(0xff000000),
  vertices: [
    (-0.06, 0.03).v.bezier(
          east: (0.01, 0.2).v,
          south: (-0.13, 0.34).v,
        ),
    (0.56, 0.51).v.bezier(
          east: (0.91, 0.56).v,
          west: (0.34, 0.46).v,
        ),
    (1.19, 0.3).v.bezier(
          west: (1.06, 0.36).v,
        ), // Row 1
    (-0.06, 0.48).v.bezier(
          north: (-0.06, 0.33).v,
        ),
    (0.56, 0.55).v.bezier(
          east: (0.86, 0.55).v,
          west: (0.33, 0.53).v,
        ),
    (1.19, 0.35).v.bezier(
          west: (1.08, 0.51).v,
        ), // Row 2
    (-0.05, 0.62).v.bezier(
          east: (0.1, 0.59).v,
          south: (-0.19, 0.66).v,
        ),
    (0.56, 0.62).v.bezier(
          east: (0.74, 0.62).v,
          south: (0.51, 0.63).v,
          west: (0.37, 0.61).v,
        ),
    (1.1, 0.6).v.bezier(
          north: (1.13, 0.53).v,
          south: (1.04, 0.59).v,
          west: (0.97, 0.59).v,
        ), // Row 3
    (-0.02, 1.06).v.bezier(
          north: (-0.3, 0.74).v,
          east: (0.16, 1.01).v,
        ),
    (0.53, 1.08).v.bezier(
          north: (0.44, 0.59).v,
          east: (0.74, 1.11).v,
          west: (0.41, 1.07).v,
        ),
    (1.11, 1.11).v.bezier(
          north: (1.05, 0.61).v,
          west: (1.04, 1.09).v,
        ), // Row 4
  ],
  colors: const [
    Color(0xff0f0606), Color(0xff070404), Color(0xff090c12), // Row 1
    Color(0xffff902f), Color(0xffffe7bf), Color(0xff9b2f5f), // Row 2
    Color(0xffff902f), Color(0xffb11a43), Color(0xff9b4f97), // Row 3
    Color(0xff0a0404), Color(0xff060207), Color(0xff0c0c12), // Row 4
  ],
);

/// `pink.dart` from
/// https://gist.github.com/renancaraujo/61e326ff054fc1c9da2637843adea199
final gistPink = OMeshRect(
  width: 3,
  height: 4,
  colorSpace: OMeshColorSpace.xyY,
  fallbackColor: Color(0xff0e0e0e),
  backgroundColor: Color(0xff0e0e0e),
  vertices: [
    (-0.06, 0.03).v.bezier(
          east: (0.01, 0.2).v,
          south: (-0.15, 0.21).v,
        ),
    (0.41, 0.57).v.bezier(
          east: (0.79, 0.59).v,
          west: (0.21, 0.55).v,
        ),
    (1.06, -0.01).v.bezier(
          west: (1, 0.09).v,
        ), // Row 1
    (-0.12, 0.55).v,
    (0.44, 0.63).v.bezier(
          east: (0.95, 0.65).v,
        ),
    (1.21, 0.32).v, // Row 2
    (-0.12, 0.67).v,
    (0.53, 0.71).v.bezier(
          east: (0.89, 0.69).v,
          south: (0.56, 0.74).v,
        ),
    (1.07, 0.68).v.bezier(
          west: (0.89, 0.64).v,
        ), // Row 3
    (-0.11, 0.85).v.bezier(
          east: (0.08, 0.76).v,
        ),
    (0.52, 0.75).v.bezier(
          east: (0.69, 0.75).v,
          west: (0.28, 0.75).v,
        ),
    (1.07, 0.91).v, // Row 4
  ],
  colors: const [
    null, null, null, // Row 1
    Color(0xffff902f), Color(0xffffe7bf), Color(0xff9b2f38), // Row 2
    Color(0xffff902f), Color(0xffb11a43), Color(0xffb13753), // Row 3
    null, null, null, // Row 4
  ],
);

/// `seascape.dart` from
/// https://gist.github.com/renancaraujo/61e326ff054fc1c9da2637843adea199
final gistSeascape = OMeshRect(
  width: 5,
  height: 5,
  fallbackColor: Color(0xffcae3ec),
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
    (0.15, 0.61).v.bezier(
          east: (0.25, 0.57).v,
          west: (0.05, 0.65).v,
        ),
    (0.48, 0.44).v.bezier(
          east: (0.66, 0.43).v,
          west: (0.3, 0.47).v,
        ),
    (0.81, 0.51).v.bezier(
          east: (0.89, 0.51).v,
          west: (0.68, 0.48).v,
        ),
    (1.03, 0.4).v, // Row 3

    (-0.06, 0.67).v,
    (0.15, 0.65).v.bezier(
          east: (0.25, 0.61).v,
          west: (0.07, 0.68).v,
        ),
    (0.48, 0.54).v.bezier(
          east: (0.69, 0.55).v,
          west: (0.28, 0.56).v,
        ),
    (0.92, 0.67).v.bezier(
          north: (0.92, 0.6).v,
        ),
    (1.03, 0.7).v, // Row 4

    (-0.03, 1.04).v,
    (0.35, 1.02).v,
    (0.65, 1.06).v,
    (0.93, 1.02).v,
    (1.07, 1.03).v, // Row 5
  ],
  colors: [
    Color(0xffade3fa),
    Color(0xffade3fa),
    Color(0xffade3fa),
    Color(0xffade3fa),
    Color(0xffade3fa), // Row 1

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

/// `tube.dart` from
/// https://gist.github.com/renancaraujo/61e326ff054fc1c9da2637843adea199
final gistTube = OMeshRect(
  width: 3,
  height: 4,
  colorSpace: OMeshColorSpace.xyY,
  backgroundColor: Color(0xff070709),
  fallbackColor: Color(0xff070709),
  vertices: [
    (-0.05, -0.03).v,
    (0.72, 0.36).v,
    (1.06, -0.01).v, // Row 1

    (-0.03, 0.27).v,
    (0.58, 0.51).v,
    (1.04, 0.3).v, // Row 2

    (-0.04, 0.84).v,
    (0.54, 0.72).v,
    (1.03, 0.86).v, // Row 3

    (-0.02, 1.06).v,
    (0.54, 0.88).v,
    (1.03, 1.03).v, // Row 4
  ],
  colors: const [
    null,
    null,
    null, // Row 1

    Color(0xdcffa136),
    Color(0xffffe7bf),
    Color(0xcbd59244), // Row 2

    Color(0xffe60000),
    Color(0xffff0080),
    Color(0xffe60000), // Row 3

    null,
    null,
    null, // Row 4
  ],
);
