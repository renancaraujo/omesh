import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';

/// Things in the night sky.
final spaceEntries = <GalleryEntry>[
  _galaxy,
];

final GalleryEntry _galaxy = animated(
  'Galaxy',
  'A flattened polar mesh. Two directions are bright, and every ring is '
      'turned a little further than the one inside it, so they wind into arms.',
  (t, k) {
    const bg = C(0xff03040c);
    final spin = t * 0.12;

    double arm(int s) {
      double near(int at) {
        final d = (s - at).abs();
        return bell(math.min(d, 16 - d).toDouble(), 1.4);
      }

      return math.max(near(0), near(8));
    }

    return polar(
      segments: 16,
      rings: 7,
      flow: true,
      bg: bg,
      squash: 0.45 + k[0] * 0.55,
      tilt: -0.5,
      center: (_) => const Offset(0.5, 0.5),
      twist: (ring) => spin + ring * (0.3 + k[1] * 0.8),
      radius: (ring, _) => const [0.0, 0.05, 0.12, 0.21, 0.32, 0.46, 0.8][ring],
      color: (ring, s, _) => switch (ring) {
        0 => const C(0xfffff6dc),
        1 => const C(0xffffe9bd),
        2 =>
          mix(const C(0xff2a1f3d), const C(0xffffd9a0), 0.35 + 0.65 * arm(s)),
        3 => mix(const C(0xff0c0a1e), const C(0xffc9b8ff), arm(s)),
        4 => mix(bg, const C(0xff8aa8ff), arm(s) * 0.9),
        5 => mix(bg, const C(0xff5a78d6), arm(s) * 0.5),
        _ => bg,
      },
    );
  },
  knobs: const [Knob('Face on', 0.25), Knob('Winding', 0.55)],
);
