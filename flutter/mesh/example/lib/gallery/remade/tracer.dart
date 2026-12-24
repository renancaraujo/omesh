import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const tracerGrain = OMeshGrain(
  amount: 0.035,
  scatter: 0,
  shadows: 0.35,
);

/// Where the columns stand, left to right: closest together where the red
/// edge runs into the lens.
const _columns = [
  -0.01,
  0.16,
  0.26,
  0.36,
  0.45,
  0.54,
  0.63,
  0.7,
  0.77,
  0.85,
  0.94,
  1.01,
];

/// How far each row above the beam is from it, as a share of the way to the
/// top of the picture: at the left end, then at the right end.
const List<(double, double)> _aboveAt = [
  (0, 0),
  (0.024, 0.045),
  (0.055, 0.095),
  (0.1, 0.14),
  (0.145, 0.185),
  (0.2, 0.25),
  (0.265, 0.35),
  (0.355, 0.48),
  (0.51, 0.63),
  (0.745, 0.81),
  (1.02, 1.02),
];

/// The same for the rows below the beam, on the way to the bottom.
const List<(double, double)> _belowAt = [
  (0, 0),
  (0.048, 0.09),
  (0.11, 0.17),
  (0.185, 0.25),
  (0.255, 0.34),
  (0.32, 0.425),
  (0.4, 0.5),
  (0.5, 0.595),
  (0.68, 0.77),
  (1.02, 1.02),
];

/// The colors of the rows above the beam, from the beam up, left to right.
const _above = [
  [
    C(0xfff4a16e),
    C(0xfff6b18c),
    C(0xfff4baa1),
    C(0xfff5bcb6),
    C(0xfff4afc1),
    C(0xffe592cc),
    C(0xffe06ea2),
    C(0xffa24e84),
    C(0xff412d59),
    C(0xff111e50),
    C(0xff091f52),
    C(0xff092669),
  ],
  [
    C(0xfff56e4a),
    C(0xfff57d57),
    C(0xfff48866),
    C(0xfff88a7a),
    C(0xfff48d94),
    C(0xffeb87b7),
    C(0xffc971b8),
    C(0xff895ab2),
    C(0xff4a43a1),
    C(0xff20379b),
    C(0xff14379f),
    C(0xff173fad),
  ],
  [
    C(0xffe64a3c),
    C(0xffec5140),
    C(0xfff05848),
    C(0xffed5c5d),
    C(0xffe36789),
    C(0xffc877c7),
    C(0xff997de4),
    C(0xff757aea),
    C(0xff5972e8),
    C(0xff4665e2),
    C(0xff3b62e0),
    C(0xff3a66df),
  ],
  [
    C(0xffc4352e),
    C(0xffcd3831),
    C(0xffcf3b3c),
    C(0xffc9445e),
    C(0xffb25999),
    C(0xff9a77dd),
    C(0xff7e8af4),
    C(0xff7392f8),
    C(0xff6892f8),
    C(0xff5c8bf5),
    C(0xff5684f4),
    C(0xff5687f1),
  ],
  [
    C(0xff912826),
    C(0xff96282b),
    C(0xff942c38),
    C(0xff8c3865),
    C(0xff7f54b0),
    C(0xff7571e5),
    C(0xff708bf6),
    C(0xff6e96fa),
    C(0xff6c9afa),
    C(0xff6798f9),
    C(0xff6496f8),
    C(0xff6498f4),
  ],
  [
    C(0xff4d1919),
    C(0xff4d1a1c),
    C(0xff4e1d2f),
    C(0xff4f2f71),
    C(0xff5048b2),
    C(0xff5868e3),
    C(0xff6083f1),
    C(0xff638ef7),
    C(0xff6597f8),
    C(0xff6597f8),
    C(0xff6698f9),
    C(0xff6b9ef8),
  ],
  [
    C(0xff241010),
    C(0xff200f12),
    C(0xff25162d),
    C(0xff25276a),
    C(0xff2b3ca5),
    C(0xff3854cf),
    C(0xff466ae4),
    C(0xff4a73eb),
    C(0xff4c7aee),
    C(0xff507ef0),
    C(0xff5584f3),
    C(0xff5c8cf4),
  ],
  [
    C(0xff0c0a0b),
    C(0xff0e0c16),
    C(0xff0f142f),
    C(0xff10215b),
    C(0xff112d86),
    C(0xff193ba7),
    C(0xff2347bf),
    C(0xff284fcc),
    C(0xff2c55d1),
    C(0xff315cdb),
    C(0xff3764e2),
    C(0xff4271e6),
  ],
  [
    C(0xff05090c),
    C(0xff050811),
    C(0xff050a1e),
    C(0xff030e27),
    C(0xff07153d),
    C(0xff081e56),
    C(0xff092975),
    C(0xff092e87),
    C(0xff0c3397),
    C(0xff1339a8),
    C(0xff1842b7),
    C(0xff224ec5),
  ],
  [
    C(0xff04080b),
    C(0xff04080b),
    C(0xff04070f),
    C(0xff04090f),
    C(0xff020a17),
    C(0xff030d1e),
    C(0xff031224),
    C(0xff051532),
    C(0xff051a44),
    C(0xff06205a),
    C(0xff062975),
    C(0xff09308a),
  ],
  [
    C(0xff04080c),
    C(0xff04080b),
    C(0xff04080b),
    C(0xff03070d),
    C(0xff03080e),
    C(0xff04080c),
    C(0xff030818),
    C(0xff02071a),
    C(0xff020c18),
    C(0xff041228),
    C(0xff031940),
    C(0xff081f50),
  ],
];

/// The colors of the rows below the beam, from the beam down.
const _below = [
  [
    C(0xfff6a676),
    C(0xfff4b592),
    C(0xfff5bea6),
    C(0xfff3bdb8),
    C(0xfff4a9c9),
    C(0xffc786d9),
    C(0xff625fd6),
    C(0xff2737a2),
    C(0xff112974),
    C(0xff0a193c),
    C(0xff081737),
    C(0xff051b45),
  ],
  [
    C(0xfff8764f),
    C(0xfff7855e),
    C(0xfff68d70),
    C(0xfff48c8b),
    C(0xffea89b7),
    C(0xffbd81de),
    C(0xff756de5),
    C(0xff3b4ece),
    C(0xff1538a7),
    C(0xff082263),
    C(0xff061a3c),
    C(0xff051c4a),
  ],
  [
    C(0xffec4f3b),
    C(0xffef5642),
    C(0xffee5a4b),
    C(0xffe56275),
    C(0xffd272b3),
    C(0xffa47fe8),
    C(0xff7982f4),
    C(0xff546eec),
    C(0xff2e51d1),
    C(0xff0d37a4),
    C(0xff092879),
    C(0xff082d86),
  ],
  [
    C(0xffcb3a2f),
    C(0xffd23b34),
    C(0xffd14042),
    C(0xffc75075),
    C(0xffaf65b9),
    C(0xff887cea),
    C(0xff778dfa),
    C(0xff688bf7),
    C(0xff4f76ee),
    C(0xff2d58d7),
    C(0xff1743b9),
    C(0xff1c48be),
  ],
  [
    C(0xff9f2c25),
    C(0xffa62e2c),
    C(0xffa73440),
    C(0xff9d4271),
    C(0xff8755b5),
    C(0xff6f71e8),
    C(0xff6c8bf8),
    C(0xff6f97f9),
    C(0xff6797f8),
    C(0xff5686f2),
    C(0xff4372e8),
    C(0xff4877eb),
  ],
  [
    C(0xff702023),
    C(0xff7a2427),
    C(0xff7b293a),
    C(0xff76366c),
    C(0xff6247a9),
    C(0xff5762dc),
    C(0xff5e7ef2),
    C(0xff6691f8),
    C(0xff6b9cf9),
    C(0xff6a9df8),
    C(0xff6297f7),
    C(0xff6397f4),
  ],
  [
    C(0xff461915),
    C(0xff4d1c1d),
    C(0xff522033),
    C(0xff502c5f),
    C(0xff413a94),
    C(0xff3f51c9),
    C(0xff4c6ce7),
    C(0xff5680f1),
    C(0xff5f90f6),
    C(0xff679cf8),
    C(0xff699ff8),
    C(0xff6aa0f6),
  ],
  [
    C(0xff281210),
    C(0xff2d1519),
    C(0xff2d1a26),
    C(0xff2d214b),
    C(0xff252e78),
    C(0xff273fa9),
    C(0xff3253ce),
    C(0xff3e65e3),
    C(0xff4978ec),
    C(0xff5588f4),
    C(0xff5b90f4),
    C(0xff6195f5),
  ],
  [
    C(0xff120e09),
    C(0xff110f0a),
    C(0xff121318),
    C(0xff13192f),
    C(0xff0e1f43),
    C(0xff0f2a6c),
    C(0xff11348f),
    C(0xff163ea8),
    C(0xff1e47bc),
    C(0xff2853ce),
    C(0xff2f5ddb),
    C(0xff3765e1),
  ],
  [
    C(0xff090b08),
    C(0xff090a08),
    C(0xff0a0b0c),
    C(0xff0b0d10),
    C(0xff091217),
    C(0xff091422),
    C(0xff09182f),
    C(0xff091d43),
    C(0xff03245e),
    C(0xff042571),
    C(0xff02297f),
    C(0xff032c87),
  ],
];

/// The height of the beam: level on the left, rising by [rise] on the right.
double _beam(double x, double rise) => 0.672 - rise * smooth((x - 0.55) / 0.42);

/// How far a column moves to bring the edge [reach] to the right. The left
/// end stays put; the right end stays or runs out of the picture.
double _slide(double x, double reach) =>
    reach * math.sin(math.pi * x) + math.max(0, reach) * x * x;

final GalleryEntry tracerEntry = stillLayers(
  'Tracer',
  'One mesh whose rows fan out from a beam; two rows a hair apart make the '
      'crisp edge where red meets blue.',
  (k) {
    final reach = 0.22 * (k[0] - 0.5);
    final rise = 0.15 * k[2];
    // Above 0 pushes the rows away from the beam, under 0 pulls them in.
    final open = 1.15 * (k[1] - 0.5);

    final rows = _above.length + _below.length;
    final left = _columns.first;
    final span = _columns.last - left;
    return [
      surface(
        cols: _columns.length,
        rows: rows,
        us: [for (final x in _columns) (x - left) / span],
        smoothColors: false,
        at: (row, u) {
          final x = left + span * u;
          final beam = _beam(x, rise);
          final up = row < _above.length;
          final (near, far) = up
              ? _aboveAt[_above.length - 1 - row]
              : _belowAt[row - _above.length];
          final right = smooth((x - 0.15) / 0.8);
          final even = lerpD(near, far, right);
          final share = even + open * right * even * (1 - even) * (1 - even);
          // Half the width of the edge, which softens to the right.
          final soft = 0.002 + 0.0085 * smooth((x - 0.5) / 0.45);
          final y = up
              ? beam - soft - beam * share
              : beam + soft + (1 - beam) * share;
          return Offset(x + _slide(x, reach), y);
        },
        color: (row, col, _) => row < _above.length
            ? _above[_above.length - 1 - row][col]
            : _below[row - _above.length][col],
      ),
    ];
  },
  aspect: 1232 / 928,
  knobs: const [Knob('Reach', 0.5), Knob('Opening', 0.5), Knob('Lift', 0.4)],
);
