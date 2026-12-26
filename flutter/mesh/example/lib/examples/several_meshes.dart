import 'package:material_ui/material_ui.dart';
import 'package:mesh/mesh.dart';

class SeveralMeshesUsage extends StatelessWidget {
  const SeveralMeshesUsage({super.key});

  static const String code = '''
OMeshGradient(
  meshes: [
    // The first mesh is at the bottom.
    night,
    ember.copyWith(blendMode: OMeshBlendMode.screen),
    haze.copyWith(blendMode: OMeshBlendMode.hardLight, opacity: 0.6),
  ],
);

/// A night sky with a violet horizon.
final night = OMeshRect(
  width: 3,
  height: 3,
  vertices: [
    (0.0, 0.0).v, (0.5, 0.0).v, (1.0, 0.0).v, // Row 1

    (0.0, 0.62).v,
    (0.52, 0.54).v.bezier(east: (0.74, 0.44).v, west: (0.3, 0.66).v),
    (1.0, 0.44).v, // Row 2

    (0.0, 1.0).v, (0.5, 1.0).v, (1.0, 1.0).v, // Row 3
  ],
  colors: const [
    Color(0xff07060f), Color(0xff0a0a20), Color(0xff080818), // Row 1
    Color(0xff3a1d8f), Color(0xff5a33d6), Color(0xff1b2f8c), // Row 2
    Color(0xff120a2a), Color(0xff2a1046), Color(0xff0a0b22), // Row 3
  ],
);

/// A warm glow that fades out at the edges.
final ember = OMeshRect(
  width: 3,
  height: 3,
  vertices: [
    (0.0, 0.0).v, (0.55, 0.0).v, (1.0, 0.0).v, // Row 1

    (0.0, 0.86).v,
    (0.66, 0.56).v.bezier(east: (0.86, 0.38).v, west: (0.44, 0.76).v),
    (1.0, 0.24).v, // Row 2

    (0.0, 1.0).v, (0.6, 1.0).v, (1.0, 1.0).v, // Row 3
  ],
  colors: const [
    Color(0x00ff5fa2), Color(0x00ff5fa2), Color(0x00ff5fa2), // Row 1
    Color(0x00ff5fa2), Color(0xffffa64d), Color(0x99ff5fa2), // Row 2
    Color(0x00ff5fa2), Color(0x40e2552b), Color(0x00ff5fa2), // Row 3
  ],
);

/// A cold light from the upper left.
final haze = OMeshRect(
  width: 3,
  height: 3,
  vertices: [
    (0.0, 0.0).v, (0.38, 0.0).v, (1.0, 0.0).v, // Row 1

    (0.0, 0.5).v, (0.34, 0.46).v, (1.0, 0.6).v, // Row 2

    (0.0, 1.0).v, (0.3, 1.0).v, (1.0, 1.0).v, // Row 3
  ],
  colors: const [
    Color(0xff8fe9ff), Color(0xffd8fbff), Color(0x008fe9ff), // Row 1
    Color(0x808fe9ff), Color(0xcc8fe9ff), Color(0x008fe9ff), // Row 2
    Color(0x008fe9ff), Color(0x008fe9ff), Color(0x008fe9ff), // Row 3
  ],
);
''';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 500,
      child: OMeshGradient(
        tessellation: 30,
        meshes: [
          _night,
          _ember.copyWith(blendMode: OMeshBlendMode.screen),
          _haze.copyWith(blendMode: OMeshBlendMode.hardLight, opacity: 0.6),
        ],
      ),
    );
  }
}

/// A night sky with a violet horizon.
final _night = OMeshRect(
  width: 3,
  height: 3,
  vertices: [
    (0.0, 0.0).v, (0.5, 0.0).v, (1.0, 0.0).v, // Row 1

    (0.0, 0.62).v,
    (0.52, 0.54).v.bezier(east: (0.74, 0.44).v, west: (0.3, 0.66).v),
    (1.0, 0.44).v, // Row 2

    (0.0, 1.0).v, (0.5, 1.0).v, (1.0, 1.0).v, // Row 3
  ],
  colors: const [
    Color(0xff07060f), Color(0xff0a0a20), Color(0xff080818), // Row 1
    Color(0xff3a1d8f), Color(0xff5a33d6), Color(0xff1b2f8c), // Row 2
    Color(0xff120a2a), Color(0xff2a1046), Color(0xff0a0b22), // Row 3
  ],
);

/// A warm glow that fades out at the edges.
final _ember = OMeshRect(
  width: 3,
  height: 3,
  vertices: [
    (0.0, 0.0).v, (0.55, 0.0).v, (1.0, 0.0).v, // Row 1

    (0.0, 0.86).v,
    (0.66, 0.56).v.bezier(east: (0.86, 0.38).v, west: (0.44, 0.76).v),
    (1.0, 0.24).v, // Row 2

    (0.0, 1.0).v, (0.6, 1.0).v, (1.0, 1.0).v, // Row 3
  ],
  colors: const [
    Color(0x00ff5fa2), Color(0x00ff5fa2), Color(0x00ff5fa2), // Row 1
    Color(0x00ff5fa2), Color(0xffffa64d), Color(0x99ff5fa2), // Row 2
    Color(0x00ff5fa2), Color(0x40e2552b), Color(0x00ff5fa2), // Row 3
  ],
);

/// A cold light from the upper left.
final _haze = OMeshRect(
  width: 3,
  height: 3,
  vertices: [
    (0.0, 0.0).v, (0.38, 0.0).v, (1.0, 0.0).v, // Row 1

    (0.0, 0.5).v, (0.34, 0.46).v, (1.0, 0.6).v, // Row 2

    (0.0, 1.0).v, (0.3, 1.0).v, (1.0, 1.0).v, // Row 3
  ],
  colors: const [
    Color(0xff8fe9ff), Color(0xffd8fbff), Color(0x008fe9ff), // Row 1
    Color(0x808fe9ff), Color(0xcc8fe9ff), Color(0x008fe9ff), // Row 2
    Color(0x008fe9ff), Color(0x008fe9ff), Color(0x008fe9ff), // Row 3
  ],
);
