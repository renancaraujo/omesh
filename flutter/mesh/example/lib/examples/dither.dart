import 'package:material_ui/material_ui.dart';
import 'package:mesh/mesh.dart';

class DitherUsage extends StatefulWidget {
  const DitherUsage({super.key});

  static const String code = '''
OMeshGradient(
  // Dither is on by default and removes the bands of slow, dark
  // gradients. Set it to false to turn it off.
  dither: false,
  meshes: [
    OMeshRect(
      width: 3,
      height: 2,
      colorSpace: OMeshColorSpace.linear,
      vertices: [
        (0.0, 0.0).v, (0.5, 0.0).v, (1.0, 0.0).v, // Row 1

        (0.0, 1.0).v, (0.5, 1.0).v, (1.0, 1.0).v, // Row 2
      ],
      colors: const [
        Color(0xff0c0c14), Color(0xff0c0c14), Color(0xff0c0c14), // Row 1

        Color(0xff0c0c14), Color(0xff202028), Color(0xff0c0c14), // Row 2
      ],
    ),
  ],
);
''';

  @override
  State<DitherUsage> createState() => _DitherUsageState();
}

class _DitherUsageState extends State<DitherUsage> {
  double comparatorPosition = 0.5;
  bool boost = true;

  @override
  Widget build(BuildContext context) {
    final comparison = LayoutBuilder(
      builder: (context, constraints) {
        void moveSplit(Offset position) {
          setState(() {
            comparatorPosition =
                (position.dx / constraints.maxWidth).clamp(0.0, 1.0);
          });
        }

        return GestureDetector(
          onTapDown: (details) => moveSplit(details.localPosition),
          onHorizontalDragUpdate: (details) => moveSplit(details.localPosition),
          child: MouseRegion(
            cursor: SystemMouseCursors.resizeColumn,
            child: Stack(
              fit: StackFit.expand,
              children: [
                OMeshGradient(
                  tessellation: 20,
                  dither: false,
                  meshes: [ditherExampleMesh],
                ),
                ClipRect(
                  clipper: _RightClipper(comparatorPosition),
                  child: OMeshGradient(
                    tessellation: 20,
                    meshes: [ditherExampleMesh],
                  ),
                ),
                Align(
                  alignment: Alignment(comparatorPosition * 2 - 1, 0),
                  child: Container(width: 2, color: Colors.white),
                ),
                const Positioned(
                  left: 12,
                  top: 12,
                  child: _Label('dither: false'),
                ),
                const Positioned(
                  right: 12,
                  top: 12,
                  child: _Label('dither: true'),
                ),
              ],
            ),
          ),
        );
      },
    );

    return SizedBox(
      height: 500,
      child: Column(
        children: [
          Expanded(
            child: boost
                ? ColorFiltered(
                    colorFilter: const ColorFilter.matrix(_boost4x),
                    child: comparison,
                  )
                : comparison,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Switch(
                  value: boost,
                  onChanged: (value) => setState(() => boost = value),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Brighten 4× to show the bands (not part of the API). '
                    'Drag across the image to compare.',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Multiplies red, green and blue by 4, so steps of one color level
/// become steps of four and the bands are easy to see.
const _boost4x = <double>[
  4, 0, 0, 0, 0, //
  0, 4, 0, 0, 0, //
  0, 0, 4, 0, 0, //
  0, 0, 0, 1, 0, //
];

final ditherExampleMesh = OMeshRect(
  width: 3,
  height: 2,
  colorSpace: OMeshColorSpace.linear,
  vertices: [
    (0.0, 0.0).v, (0.5, 0.0).v, (1.0, 0.0).v, // Row 1

    (0.0, 1.0).v, (0.5, 1.0).v, (1.0, 1.0).v, // Row 2
  ],
  colors: const [
    Color(0xff0c0c14), Color(0xff0c0c14), Color(0xff0c0c14), // Row 1

    Color(0xff0c0c14), Color(0xff202028), Color(0xff0c0c14), // Row 2
  ],
);

class _RightClipper extends CustomClipper<Rect> {
  const _RightClipper(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(size.width * fraction, 0, size.width, size.height);

  @override
  bool shouldReclip(_RightClipper oldClipper) =>
      oldClipper.fraction != fraction;
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(150),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          text,
          style: const TextStyle(color: Colors.white, fontSize: 13),
        ),
      ),
    );
  }
}
