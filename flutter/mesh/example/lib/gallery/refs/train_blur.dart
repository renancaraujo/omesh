import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// How far the smear drops for each step across the picture.
const _slope = 0.26;

/// The smear before the glare and before any streak is lit: for each offset
/// across the streaks, five colours along them, from the left edge to the
/// right.
const _field = <(double, List<int>)>[
  (-0.36, [0xe8efff, 0xe8efff, 0xeaecfa, 0xe3ebff, 0xb3c2d7]),
  (-0.11, [0xd2dbec, 0xdde2f0, 0xe9e9f6, 0xe5e4f2, 0xbfcadb]),
  (-0.06, [0xa4b2cc, 0xbfcbe0, 0xe3dee6, 0xdcd9e8, 0xb2b9cd]),
  (-0.02, [0x7088b0, 0x7f96b8, 0x9ea9ca, 0xdcc5dc, 0xcfc7d9]),
  (0.01, [0x5a74aa, 0x4862a0, 0x7478a8, 0xc9a7c6, 0xd6cedf]),
  (0.04, [0x404f80, 0x384a78, 0x62537e, 0xb299be, 0xd4d4e2]),
  (0.07, [0x262b40, 0x2a354c, 0x5d496d, 0xa68db7, 0xcacada]),
  (0.10, [0x161c2a, 0x21232f, 0x5c3e56, 0xa69eb0, 0xc4c2d0]),
  (0.13, [0x090c14, 0x1e1216, 0x7a2a34, 0xb09ca8, 0xc2bec8]),
  (0.16, [0x07080c, 0x4a1218, 0xa4302e, 0xb89aa2, 0xc0bac4]),
  (0.19, [0x1e0a0c, 0x821e1f, 0x8e3634, 0xbca0a8, 0xc0b6c0]),
  (0.22, [0x2e0e10, 0x6e1e20, 0x7e4646, 0xbca6b0, 0xbcb0bc]),
  (0.25, [0x2a1012, 0x4c2428, 0x7a6470, 0xb6a6b2, 0xb8a8b6]),
  (0.28, [0x18161a, 0x363036, 0x726c80, 0xaea4b8, 0xb4a4b6]),
  (0.31, [0x121c22, 0x2f3a46, 0x656c8e, 0xb4b0c4, 0xc8bcd8]),
  (0.34, [0x11232a, 0x17314c, 0x487aa6, 0xbcbed6, 0xd4aed0]),
  (0.37, [0x182a39, 0x133859, 0x6a94bc, 0xd0d2ee, 0xae7c9e]),
  (0.40, [0x061624, 0x153c62, 0x91b3d7, 0xd6c9ef, 0x885a7e]),
  (0.43, [0x031630, 0x224a74, 0xacc6e4, 0xd5b0d1, 0x784866]),
  (0.46, [0x011432, 0x2a527a, 0xa0bad8, 0xb4a5b9, 0x65475d]),
  (0.49, [0x031c3e, 0x385a80, 0x98acca, 0x736e89, 0x2e2b44]),
  (0.52, [0x021a42, 0x375880, 0x8189a5, 0x83788f, 0x3b3d5b]),
  (0.55, [0x112c54, 0x4a6486, 0x968594, 0x685e6f, 0x191c33]),
  (0.58, [0x163054, 0x56687f, 0xbc8c90, 0x544e61, 0x121125]),
  (0.61, [0x192c4c, 0x687588, 0xb8969e, 0x403c50, 0x0a0a20]),
  (0.64, [0x253854, 0x687286, 0x746d7e, 0x333a58, 0x090d26]),
  (0.67, [0x2d405a, 0x58667e, 0x40445a, 0x090c20, 0x030416]),
  (0.70, [0x1a293f, 0x434a62, 0x212439, 0x020718, 0x010416]),
  (0.73, [0x1c2b42, 0x2b324d, 0x121528, 0x020518, 0x000116]),
  (0.76, [0x26407a, 0x2a3a62, 0x111429, 0x000417, 0x000116]),
  (0.79, [0x284684, 0x22386a, 0x060a1c, 0x000314, 0x000114]),
  (0.82, [0x20293e, 0x14182b, 0x030412, 0x00020f, 0x00020f]),
  (0.85, [0x171c2f, 0x090e1d, 0x010310, 0x02020f, 0x02020f]),
  (0.88, [0x0a1027, 0x050a1b, 0x02020f, 0x02020f, 0x02020f]),
  (0.92, [0x020513, 0x02020f, 0x02020f, 0x02020f, 0x02020f]),
  (1.10, [0x02020f, 0x02020f, 0x02020f, 0x02020f, 0x02020f]),
];

/// The colour of the smear at [d] across the streaks and [x] along them.
C _sample(double d, double x) {
  var i = 0;
  while (i < _field.length - 2 && _field[i + 1].$1 < d) {
    i++;
  }
  final (d0, above) = _field[i];
  final (d1, below) = _field[i + 1];
  C along(List<int> row) => ramp([for (final c in row) C(0xff000000 | c)], x);
  return mix(along(above), along(below), (d - d0) / (d1 - d0));
}

/// The offset across the streaks of the middle of the white on the right.
const _glareD = 0.19;

/// Where along the streaks the white starts to burn out.
double _reach(double glare) => lerpD(0.8, 0.1, glare);

/// How burnt out the picture is at [d], [x]: 1 in a long swath along the
/// streaks that is widest at the right edge and narrows as it runs left.
double _burn(double d, double x, double glare) {
  final along = smooth((x - _reach(glare)) / 0.7);
  final half = 0.11 * math.pow(along, 1.5);
  return along * (1 - smooth(((d - _glareD).abs() - half) / 0.07 + 0.5));
}

/// A pale lilac haze around the white, longer and wider than it.
double _haze(double d, double x, double glare) =>
    0.35 * smooth((x - _reach(glare) + 0.3) / 0.8) * bell(d - _glareD, 0.1);

/// The pink flare under the white: a hot core at the right edge that thins
/// and fades as it trails off to the left.
double _flare(double d, double x) {
  final along = math.pow(smooth((x - 0.3) / 0.7), 2).toDouble();
  final width = 0.008 + 0.01 * smooth((x - 0.8) / 0.2);
  return along * bell(d - 0.335, width);
}

/// The smear with the glare on it.
C _under(double d, double x, double glare) {
  final hazy = mix(_sample(d, x), const C(0xffe4e2f4), _haze(d, x, glare));
  final burnt = mix(hazy, const C(0xfffafbff), _burn(d, x, glare));
  return mix(burnt, const C(0xffff86c2), 0.95 * _flare(d, x));
}

double _lightness(C c) => (c.r + c.g + c.b) / 3;

/// [c] with every channel multiplied by [gain], plus [add].
C _scale(C c, double gain, [double add = 0]) => C.from(
      alpha: c.a,
      red: (c.r * gain + add).clamp(0.0, 1.0),
      green: (c.g * gain + add).clamp(0.0, 1.0),
      blue: (c.b * gain + add).clamp(0.0, 1.0),
    );

/// [a] and [b] joined channel by channel with [f].
C _each(C a, C b, double Function(double, double) f) => C.from(
      alpha: a.a,
      red: f(a.r, b.r),
      green: f(a.g, b.g),
      blue: f(a.b, b.b),
    );

/// How tightly the rows of streaks pack at [d] across the smear: most in
/// the grey under the red and in the peach-grey of the lower third, and a
/// little more through the red and the warm streaks under the pale top.
double _density(double d) =>
    0.3 +
    0.6 * bell(d + 0.1, 0.035) +
    2.4 * bell(d - 0.31, 0.045) +
    2.2 * bell(d - 0.6, 0.05) +
    1.1 * bell(d - 0.19, 0.045);

/// How strongly the smear at [d], [x] is streaked: most in the same two
/// bands, through the red and in the warm streaks under the pale top, and
/// fading out in the black at the bottom.
double _busy(double d, double x) {
  final y = d + _slope * x;
  final grey = bell(d - 0.31, 0.05);
  final peach = bell(d - 0.6, 0.06);
  final red = bell(d - 0.19, 0.045) * smooth((0.75 - x) / 0.3);
  final warm = 0.8 * bell(d + 0.1, 0.05);
  return smooth((0.97 - y) / 0.15) *
      (0.4 + 0.6 * math.max(math.max(grey, warm), math.max(peach, red)));
}

/// One streak, on a row at `d` across the smear: it starts at `xs[0]`,
/// is brightest at `xs[1]` and has faded out again by `xs[2]`, so it may
/// be a short dash, a comet with a long tail, or cross the picture. A
/// positive `lift` brightens what is under it, a negative one darkens it
/// and zero leaves the row clear. The streak carries the colours from
/// `smear` further along, as if dragged from there. Rows of a low `rank`
/// are the first to show as the Streaks knob turns. Where a streak
/// crosses the white it shows only if it has a `tint`: pink (1), lilac
/// (-1) or none (0).
typedef _Row = ({
  double d,
  List<double> xs,
  double lift,
  double smear,
  double rank,
  int tint,
});

/// [n] rows of streaks from [top] to [bottom] across the smear, packed as
/// tightly as [_density] says and irregularly spaced. The first and last
/// rows are clear.
List<_Row> _rows(
  int seed, {
  required int n,
  required double top,
  required double bottom,
  required double strength,
}) {
  // Place rows evenly in a stretched coordinate where dense parts of the
  // smear take more room, with irregular steps.
  const samples = 200;
  final room = <double>[0];
  for (var j = 0; j < samples; j++) {
    room.add(room.last + _density(lerpD(top, bottom, (j + 0.5) / samples)));
  }
  double place(double s) {
    final want = s * room.last;
    var j = 0;
    while (j < samples - 1 && room[j + 1] < want) {
      j++;
    }
    final f = (want - room[j]) / (room[j + 1] - room[j]);
    return lerpD(top, bottom, (j + f) / samples);
  }

  final steps = [
    for (var i = 0; i < n - 1; i++)
      lerpD(0.4, 1, math.pow(hash(seed, i), 1.3).toDouble()),
  ];
  final total = steps.fold<double>(0, (a, g) => a + g);
  final ds = <double>[];
  var s = 0.0;
  for (var i = 0; i < n; i++) {
    ds.add(place(s / total));
    if (i < n - 1) s += steps[i];
  }

  final rows = <_Row>[];
  for (var i = 0; i < n; i++) {
    double h(int slot) => hash(seed + 10 + slot, i);
    final d = ds[i];

    // Where the streak is brightest and how far it reaches back and
    // ahead: mostly a slow wander from row to row, so neighbours are much
    // alike and the patches between them are not sheared (which would
    // pinch the streaks to wires), and partly the row's own chance, so
    // their ends never line up.
    double wander(int slot) =>
        0.8 * noise(i * 0.2, seed + 20 + slot) + 0.2 * h(slot);
    final peak = lerpD(-0.15, 1.1, wander(0));
    final xs = [
      peak - lerpD(0.18, 0.8, wander(1)),
      peak,
      peak + lerpD(0.18, 0.8, wander(2)),
    ];

    // Dark streaks only go where there is room around the row, so they
    // are always soft; the rest are light.
    final up = i > 0 ? d - ds[i - 1] : 0.0;
    final down = i < n - 1 ? ds[i + 1] - d : 0.0;
    final dark = math.min(up, down) > 0.012 && h(3) < 0.25;

    // Whether the row is lit at all: most are where the smear is busy.
    final busy = _busy(d, peak);
    final lit = h(4) < 0.55 + 0.45 * busy;

    // How bright: mostly the row's own chance, skewed faint so most rows
    // are a shade lighter and a few are bright, and a little of a slow
    // wave across the rows so bright rows gather loosely.
    final group = noise(d * 12, seed + 1);
    final level = (0.15 + 0.85 * math.pow(h(5), 1.8)) * (0.6 + 0.8 * group);
    // Dark streaks are weaker than light ones.
    final sign = dark ? -0.6 : 1.0;
    final edge = i == 0 || i == n - 1;
    rows.add(
      (
        d: d,
        xs: xs,
        lift: edge || !lit ? 0 : sign * strength * level * busy,
        smear: (h(6) - 0.5) * 0.4,
        // Rows where the smear is busy show first, so the bands and the
        // red keep a few streaks with the knob all the way down.
        rank: h(7) * (1.2 - 0.6 * busy),
        tint: h(8) < 0.2 ? 1 : (h(8) < 0.4 ? -1 : 0),
      ),
    );
  }
  return rows;
}

/// What [row] puts down at its brightest point, at [shown] strength.
///
/// A light streak is a paler, greyer copy of the colour there and of the
/// colour dragged from further along (a red keeps its colour), warm under
/// the pale top, and it never darkens what it crosses. In the white it is
/// a faint pink or lilac line if the row has a tint, and nothing if not;
/// light dragged out of the white shows a little. A dark streak is a
/// dimmer copy that never lightens what it crosses and fades out on light
/// ground.
C _streak(_Row row, double glare, double shown) {
  final x = row.xs[1];
  final here = _under(row.d, x, glare);
  final there = _under(row.d, x + row.smear, glare);
  if (row.lift < 0) {
    return fade(
      _each(here, _scale(there, 0.55), math.min),
      -shown * row.lift * (1 - _lightness(here)),
    );
  }
  final red = smooth((here.r - math.max(here.g, here.b)) / 0.15);
  final bright = mix(
    _scale(here, 1.3, 0.03),
    _scale(there, 1.3, 0.03),
    0.6 * (1 - red),
  );
  final grey = _lightness(bright);
  final pale = mix(
    bright,
    C.from(alpha: 1, red: grey, green: grey, blue: grey),
    0.35 * (1 - red),
  );
  final warmth = smooth((-0.02 - row.d) / 0.08);
  final lifted = _each(
    here,
    mix(pale, const C(0xfffff0d6), 0.8 * warmth),
    math.max,
  );
  final white = _burn(row.d, x, glare);
  final colour = switch (row.tint) {
    1 => mix(lifted, const C(0xffffb8d8), white),
    -1 => mix(lifted, const C(0xffcfc6f6), white),
    _ => lifted,
  };
  final crossing = row.tint == 0 ? 0 : 0.25 * white;
  final dragged = 0.15 * _burn(row.d, x + row.smear, glare);
  // At most half opaque, and less on dark ground, where a light streak
  // stands out most.
  final most = 0.3 + 0.2 * _lightness(here);
  return fade(colour, math.min(most, shown * (row.lift + dragged + crossing)));
}

final GalleryEntry trainBlurEntry = stillLayers(
  'Express',
  'Thirty-six slanted rows lay down the colours of the smear. Over them, '
      '134 rows a hair apart each hold one streak or none, fading in and '
      'out at its own place, packed tightest in the grey and peach-grey '
      'bands.',
  (k) {
    final glare = k[1];
    C under(double d, double x) => _under(d, x, glare);

    // The colours of the smear, on rows straight along it, with a column
    // under each colour of [_field], blurred a little along the streaks.
    // The inner columns sit a little differently on each row so nothing
    // lines up down the picture. Colours blend linearly between rows
    // (smoothColors off): a smooth blend would hold each colour flat
    // around its row, and rows this close would show as plateaus.
    double xAt(int c, int r) => switch (c) {
          0 => -0.05,
          4 => 1.05,
          _ => c / 4 + 0.06 * (hash(3, r * 5 + c) - 0.5),
        };

    final base = grid(
      5,
      _field.length,
      straight: true,
      smoothColors: false,
      at: (c, r) => (xAt(c, r), _field[r].$1 + _slope * xAt(c, r)),
      color: (c, r) {
        final d = _field[r].$1;
        final x = xAt(c, r);
        final colour = c == 0 || c == 4
            ? under(d, x)
            : mix(
                mix(under(d, x - 0.14), under(d, x + 0.14), 0.5),
                under(d, x),
                1 / 2,
              );
        // Each row swells and dims slowly along its length, so the smear
        // is made of long soft streaks of uneven strength; not in the
        // white, which stays burnt out, nor in the pale top, whose rows
        // are too far apart to make streaks.
        final swell = 0.12 *
            (2 * noise(x * 0.7 + r * 5.1, 7) - 1) *
            (1 - _burn(d, x, glare)) *
            smooth((d + 0.08) / 0.08);
        return _scale(colour, 1 + swell);
      },
    );

    // How much a row of [rank] shows. Rows ranked under 0.3 always do;
    // the Streaks knob lets in the rest, up to rank 1.1, each fading in
    // over 0.15, and takes all of them from 0.75 to 1.2 times as strong.
    double shown(double rank) =>
        smooth((0.3 + 0.8 * k[0] - rank) / 0.15) * (0.75 + 0.45 * k[0]);

    OMeshRect layer(List<_Row> rows) => grid(
          3,
          rows.length,
          straight: true,
          // The overlay colours reach the shader premultiplied; a linear
          // blend keeps a fading streak from darkening at its edges.
          space: OMeshColorSpace.linear,
          at: (c, r) => (rows[r].xs[c], rows[r].d + _slope * rows[r].xs[c]),
          color: (c, r) {
            // Only the middle of a streak shows: its ends fade to the same
            // colour at no opacity, and so does all of the first and last
            // rows, so the mesh has no edge.
            final row = rows[r];
            final edge = r == 0 || r == rows.length - 1;
            final streak = _streak(row, glare, edge ? 0 : shown(row.rank));
            return c == 1 ? streak : fade(streak, 0);
          },
        );

    // The streaks, in four meshes of 35 rows (a mesh holds at most 40).
    // Each shares two rows with the next: the first is lit in one and
    // clear in the other, the second the other way round, so every lit
    // row fades out towards its real neighbours and the seams vanish.
    final rows = _rows(40, n: 134, top: -0.24, bottom: 0.95, strength: 0.75);
    return [
      base,
      for (var i = 0; i < 4; i++) layer(rows.sublist(33 * i, 33 * i + 35)),
    ];
  },
  knobs: const [
    Knob('Streaks', 0.6),
    Knob('Glare', 0.8, min: 0.25),
  ],
  tessellation: 4,
  aspect: 0.5,
);
