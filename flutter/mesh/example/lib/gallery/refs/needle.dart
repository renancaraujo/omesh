import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

final GalleryEntry needleEntry = interactiveLayers(
  'Needle',
  'A hairline of two bright columns between two see-through ones: blue at '
      'the top, yellow where the glow begins and warm white below it. Under '
      'it, six stacked fans, each narrower and brighter than the one below, '
      'fade in down the line; the pointer moves where they begin and opens '
      'the side it is on.',
  (p, k) {
    final pointer = p ?? const Offset(0.5, 0.5);
    final onset = lerpD(_highest, _lowest, pointer.dy.clamp(0.0, 1.0));
    // -1 with the pointer at the left edge, 1 at the right, easing into both
    // ends so there is no dead zone and no crease in the middle.
    final x = ((pointer.dx - 0.5) * 2).clamp(-1.0, 1.0);
    final lean = x * (1.5 - 0.5 * x * x);
    // How wide the body of the glow is at the bottom, on each side of the
    // line: three quarters wider with the pointer all the way over on that
    // side, a little over half as wide with it on the other.
    double opening(double toward) => 1 + toward * (0.6 + 0.15 * toward);
    final body = 0.145 * lerpD(0.7, 1.35, k[0]);
    final left = body * opening(-lean);
    final right = body * opening(lean);
    // The haze is the dim light past the body: how far it reaches, how
    // strong it is and how high up the line it starts.
    final haze = k[1];

    // Above the halo, each fan starts a little lower and is narrower and
    // brighter than the one under it, so the top of the glow is only the
    // wide, dim ones and it thins out upward instead of ending in a bright
    // point.
    return [
      // The halo: a broad veil under the lower part, rust on one side and
      // blue on the other, barely there.
      _fan(
        tip: onset + lerpD(0.12, -0.02, haze),
        left: left + lerpD(0.19, 0.32, haze),
        right: right + lerpD(0.22, 0.42, haze),
        leftColors: const [C(0xff4a3a24), C(0xff7a4426), C(0xff9a3030)],
        rightColors: const [C(0xff2a2a50), C(0xff34388a), C(0xff32449c)],
        strength: lerpD(0.15, 0.45, haze),
        early: 0.08,
        lean: lean,
        swing: 0.45,
      ),
      // The last of the light: dust on one side, violet on the other.
      _fan(
        tip: onset - 0.14,
        left: left + 0.16,
        right: right + 0.18,
        leftColors: const [C(0xff4c4634), C(0xff6a4c30), C(0xff8a3034)],
        rightColors: const [C(0xff2a1830), C(0xff3c2a74), C(0xff383a8c)],
        strength: 0.4,
        early: 0.5,
        lean: lean,
        swing: 0.4,
      ),
      // Just past the body: amber on one side, magenta on the other.
      _fan(
        tip: onset - 0.1,
        left: left + 0.075,
        right: right + 0.085,
        leftColors: const [C(0xff6a5c32), C(0xffa06a2c), C(0xffd0462e)],
        rightColors: const [C(0xff72321c), C(0xff9c2c5c), C(0xff8a2c74)],
        strength: 0.7,
        early: 0.24,
        lean: lean,
        swing: 0.3,
      ),
      // The body: gold on one side, red on the other.
      _fan(
        tip: onset - 0.06,
        left: left,
        right: right,
        leftColors: const [C(0xff9a8432), C(0xffe09a2c), C(0xfff47a34)],
        rightColors: const [C(0xffc4521c), C(0xffda3a30), C(0xffc8344c)],
        strength: 0.95,
        early: 0.1,
        lean: lean,
        swing: 0.1,
      ),
      // A narrower, hotter core against the line.
      _fan(
        tip: onset - 0.02,
        left: 0.48 * left,
        right: 0.7 * right,
        leftColors: const [C(0xffc4a634), C(0xfff6c032), C(0xffffa23c)],
        rightColors: const [C(0xffe8702a), C(0xfff0543a), C(0xffea4652)],
        strength: 0.95,
        early: 0.05,
        lean: lean,
        swing: 0.05,
      ),
      // The line's own bloom, a few hairs wide on either side. It stays
      // with the line whatever the pointer does.
      _fan(
        tip: onset,
        left: 0.045,
        right: 0.045,
        leftColors: const [C(0xffe8d070), C(0xffffd452), C(0xffffb848)],
        rightColors: const [C(0xffe89a48), C(0xffffa040), C(0xffff7048)],
        strength: 0.8,
        early: 0.45,
      ),
      _line(onset),
    ];
  },
  knobs: const [Knob('Spread', 0.5), Knob('Haze', 0.5)],
  aspect: 9 / 16,
);

/// How high and how low the pointer can take the start of the fans. The top
/// fifth of the line stays blue even at the highest.
const _highest = 0.29;
const _lowest = 0.51;

/// Where the fans end, just below the picture.
const _bottom = 1.02;

/// One layer of glow around the line, [left] and [right] wide at the bottom
/// and see-through along its outer edges.
///
/// It has four rows and straight sides. The top row, at [tip], is nearly a
/// point and see-through. The second is lit to [early], a fraction of the
/// [strength] that the third and fourth get to: the smaller it is, the
/// further down the line this layer starts to show. Each side has a dim
/// color for the top two rows, then one for the body and one for the foot.
/// The side the pointer [lean]s toward is brighter by up to [swing], the
/// other side dimmer.
OMeshRect _fan({
  required double tip,
  required double left,
  required double right,
  required List<Color> leftColors,
  required List<Color> rightColors,
  required double strength,
  required double early,
  double lean = 0,
  double swing = 0,
}) {
  const down = [0.0, 0.18, 0.66, 1.0];
  final lit = [0.0, early, 0.92, 1.0];
  // How wide the top row is, as a fraction of the bottom one.
  const point = 0.06;
  // Each row runs from the left rim to the right rim. Two columns sit a hair
  // either side of the line, so each side can have its own color; the line
  // covers the seam between them.
  const hair = 0.0015;
  final width = left + right;

  return surface(
    cols: 4,
    rows: 4,
    us: [0, (left - hair) / width, (left + hair) / width, 1],
    round: false,
    // Linear, not the default lab: in lab a color fades out much sooner on
    // its way to see-through, and the glow shrinks to a sliver.
    space: OMeshColorSpace.linear,
    at: (row, u) => Offset(
      0.5 + lerpD(-left, right, u) * lerpD(point, 1, down[row]),
      lerpD(tip, _bottom, down[row]),
    ),
    color: (row, col, _) {
      final rim = col == 0 || col == 3;
      final side = col < 2 ? -lean : lean;
      final color = (col < 2 ? leftColors : rightColors)[row < 2 ? 0 : row - 1];
      return fade(color, rim ? 0 : strength * lit[row] * (1 + swing * side));
    },
  );
}

/// The line: a dim steel blue at the top that lightens on its way down,
/// turns through pale green around [onset], where the fans start, to yellow,
/// then pales to a warm white where the glow is brightest and to peach at
/// the foot, wherever the onset is.
OMeshRect _line(double onset) {
  const core = 0.0023;
  const skirt = 0.0052;
  const xs = [0.5 - skirt, 0.5 - core, 0.5 + core, 0.5 + skirt];
  final stops = <(double, Color)>[
    (-0.05, const C(0xff2e668c)),
    (onset - 0.12, const C(0xff6399c2)),
    (onset - 0.07, const C(0xff8ab5ce)),
    (onset - 0.025, const C(0xffaad2cc)),
    (onset + 0.015, const C(0xffd0dcae)),
    (onset + 0.06, const C(0xffecdc84)),
    (onset + 0.115, const C(0xfff8d960)),
    (onset + 0.2, const C(0xffffe68c)),
    (lerpD(onset, _bottom, 0.55), const C(0xfffff2c8)),
    (lerpD(onset, _bottom, 0.85), const C(0xfffff0cc)),
    (_bottom, const C(0xffffd8b0)),
  ];

  return grid(
    4,
    stops.length,
    straight: true,
    // Linear for the same reason as the fans: the see-through columns would
    // eat into the line otherwise.
    space: OMeshColorSpace.linear,
    at: (c, r) => (xs[c], stops[r].$1),
    color: (c, r) => fade(stops[r].$2, c == 0 || c == 3 ? 0 : 1),
  );
}
