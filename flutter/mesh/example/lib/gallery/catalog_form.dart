import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';

/// Shapes, cloth, and things that move.
final formEntries = <GalleryEntry>[
  _shadeshift,
  _crest,
  _incense,
];

final GalleryEntry _shadeshift = still(
  'Shadeshift',
  'Dark folds: three arcs, each bright along its top edge, and one thin red '
      'row tucked under the second.',
  (k) {
    const deep = C(0xff05090f);
    final bend = k[0];
    double fold0(double x) => 0.22 + bend * 0.5 * (x - 0.2) * (x - 0.2);
    double fold1(double x) =>
        0.48 + 0.1 * x - bend * 0.35 * (x - 0.7) * (x - 0.7);
    double fold2(double x) => 0.76 + bend * 0.3 * (x - 0.4) * (x - 0.4);

    return bands(
      [
        Edge.flat(-0.3, const C(0xff101c2c)),
        ...hard(fold0, (_) => deep, (_) => const C(0xff5c7896)),
        Edge((x) => fold1(x) - 0.035, (_) => deep),
        Edge(
          (x) => fold1(x) - 0.014,
          (_) => mix(deep, const C(0xffff3020), k[1]),
        ),
        ...hard(
          fold1,
          (_) => const C(0xff1a0806),
          (_) => const C(0xff3a5470),
        ),
        ...hard(fold2, (_) => deep, (_) => const C(0xff2a3e56)),
        Edge.flat(1.3, black),
      ],
      bg: black,
    );
  },
  knobs: const [Knob('Bend', 0.6), Knob('Streak', 1)],
);

final GalleryEntry _crest = still(
  'Crest',
  'One bump on black. A thin bright row follows its outline, blue on one '
      'slope and red on the other.',
  (k) {
    double crest(double x) =>
        0.68 +
        0.05 * x -
        (0.15 + k[0] * 0.35) * bell(x - (0.3 + k[1] * 0.4), 0.2);
    Color rim(double x) => mix(
          const C(0xff3a6bff),
          const C(0xffff4a2a),
          smooth((x - 0.25) / 0.5),
        );

    return bands(
      [
        Edge.flat(-0.3, black),
        Edge((x) => crest(x) - 0.04, (_) => black),
        Edge((x) => crest(x) - 0.004, rim),
        Edge(crest, (x) => mix(rim(x), black, 0.45)),
        Edge((x) => crest(x) + 0.13, (_) => const C(0xff05060a)),
        Edge.flat(1.3, black),
      ],
      cols: 11,
      bg: black,
    );
  },
  knobs: const [Knob('Height', 0.6), Knob('Lean', 0.55)],
);

final GalleryEntry _incense = animated(
  'Incense',
  'Three columns that leave an ember together and drift apart as they rise, '
      'bent by a wave that climbs with them.',
  (t, k) {
    const bg = C(0xff0b0c10);
    // 0 at the ember, 1 near the top.
    double rise(double y) => (0.94 - y).clamp(0.0, 1.0);
    double path(double y) =>
        0.5 +
        rise(y) *
            (k[0] * 0.2 * math.sin(tau * y * 1.4 + t * 0.9) +
                0.06 * math.sin(tau * y * 3.1 + t * 1.7));
    double half(double y) => 0.006 + 0.1 * rise(y) * rise(y);
    Color smoke(double y) {
      if (y > 0.97) return const C(0xff5a4028);
      if (y > 0.93) return const C(0xffff7a2a);
      return mix(bg, const C(0xffcfd6e2), 0.75 * (1 - rise(y) * 0.85));
    }

    return vbands(
      [
        Edge.flat(-0.05, bg),
        Edge((y) => path(y) - half(y), (_) => bg),
        Edge(path, smoke),
        Edge((y) => path(y) + half(y), (_) => bg),
        Edge.flat(1.05, bg),
      ],
      rows: 12,
      bg: bg,
    );
  },
  knobs: const [Knob('Drift', 0.7)],
);
