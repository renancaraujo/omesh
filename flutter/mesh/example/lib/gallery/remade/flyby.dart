import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const flybyGrain = OMeshGrain(
  amount: 0.09,
  scatter: 2.5,
  shadows: 0.33,
  midtones: 0.29,
  highlights: 0,
);

final GalleryEntry flybyEntry = stillLayers(
  'Flyby',
  'Two meshes over black: one bunches its rows along the horizon, the other '
      'follows the ribbon as it curls back from the flare.',
  (k) => [_ground, _sky(k[0], k[1]), _ribbon(k[1])],
  knobs: const [
    Knob('Glow', 1, min: 0.5, max: 1.3),
    Knob('Curl', 1, min: 0.55, max: 1.25),
  ],
  aspect: 992 / 1200,
);

final OMeshRect _ground = grid(
  2,
  2,
  at: (c, r) => (c * 1.0, r * 1.0),
  color: (_, __) => black,
);

/// A smooth curve through [points], evenly spaced in `u` from 0 to 1 and
/// carried on straight past both ends.
Offset _through(List<Offset> points, double u) {
  final last = points.length - 1;
  final s = u * last;
  final i = s.floor().clamp(0, last - 1);
  final t = s - i;
  final a = points[i];
  final b = points[i + 1];
  final ta = i > 0 ? (b - points[i - 1]) / 2 : b - a;
  final tb = i + 2 <= last ? (points[i + 2] - a) / 2 : b - a;
  if (t < 0) return a + ta * t;
  if (t > 1) return b + tb * (t - 1);
  final t2 = t * t;
  final t3 = t2 * t;
  return a * (2 * t3 - 3 * t2 + 1) +
      ta * (t3 - 2 * t2 + t) +
      b * (3 * t2 - 2 * t3) +
      tb * (t3 - t2);
}

/// Points are written in this frame and scaled down to the picture.
const _w = 992.0;
const _h = 1200.0;

Offset _scaled(Offset p) => Offset(p.dx / _w, p.dy / _h);

/// Where the ribbon leaves the horizon.
const _flareY = 597.0;

/// Squeezes or stretches everything below the flare.
Offset _lower(Offset p, double curl) =>
    Offset(p.dx, p.dy > _flareY ? lerpD(_flareY, p.dy, curl) : p.dy);

/// One column of the sky: where the horizon line is, how far above it the
/// thin bright ridge, the dip, the crest and the end of the glow are, and how
/// far below it the violet underside has its five heights.
///
/// More rows run halfway between the crest, the dip, the ridge and the line,
/// and between the second and the third height below.
typedef _Column = ({Offset line, List<double> above, List<double> below});

const List<_Column> _columns = [
  (
    line: Offset(-0.02 * _w, 578),
    above: [14, 30, 60, 245],
    below: [8, 20, 36, 60, 85],
  ),
  (
    line: Offset(0.15 * _w, 589),
    above: [14, 34, 64, 290],
    below: [10, 22, 42, 66, 95],
  ),
  (
    line: Offset(0.235 * _w, 596),
    above: [12, 40, 72, 340],
    below: [9, 22, 44, 70, 120],
  ),
  (
    line: Offset(0.275 * _w, 598),
    above: [12, 44, 78, 355],
    below: [9, 22, 46, 76, 140],
  ),
  (
    line: Offset(0.33 * _w, 602),
    above: [12, 44, 80, 370],
    below: [9, 22, 46, 80, 165],
  ),
  (
    line: Offset(0.4 * _w, 609),
    above: [11, 44, 82, 395],
    below: [9, 22, 46, 80, 175],
  ),
  (
    line: Offset(0.48 * _w, 617),
    above: [10, 44, 84, 425],
    below: [8, 20, 44, 78, 140],
  ),
  (
    line: Offset(0.57 * _w, 627),
    above: [11, 42, 84, 445],
    below: [8, 18, 40, 64, 118],
  ),
  (
    line: Offset(0.67 * _w, 643),
    above: [9, 40, 90, 460],
    below: [6, 14, 30, 52, 150],
  ),
  (
    line: Offset(0.78 * _w, 669),
    above: [12, 40, 106, 475],
    below: [5, 13, 27, 46, 100],
  ),
  (
    line: Offset(0.9 * _w, 705),
    above: [14, 48, 135, 500],
    below: [7, 17, 32, 50, 80],
  ),
  (
    line: Offset(1.02 * _w, 746),
    above: [16, 66, 172, 520],
    below: [9, 22, 42, 64, 95],
  ),
];

/// The column at the flare.
const _flare = 3;

/// Rows of the glow past its crest, as fractions of the way to its end.
const _far = [1.0, 0.67, 0.49, 0.33, 0.16];

/// The horizon, the glow above it and the violet that fades out below it.
///
/// [glow] stretches everything above the ridge. [curl] scales how much higher
/// the glow stands at the right than at the flare, so the glow keeps to the
/// horizon. The first and the last row are see-through.
OMeshRect _sky(double glow, double curl) {
  // How high each row stands over the horizon line at a column, top down.
  List<double> heights(_Column column) {
    final [ridge, dip, crest, end] = column.above;
    final [first, second, third, fourth, last] = column.below;
    return [
      for (final t in _far) lerpD(crest, end, t),
      crest,
      (crest + dip) / 2,
      dip,
      (dip + ridge) / 2,
      ridge,
      ridge / 2,
      0,
      -first,
      -second,
      -(second + third) / 2,
      -third,
      -fourth,
      -last,
    ];
  }

  final atFlare = heights(_columns[_flare]);
  final rows = atFlare.length;

  Offset point(_Column column, int row, double height) {
    final base = atFlare[row];
    final ridge = column.above.first;
    var h = height;
    if (h < 0) {
      h *= curl;
    } else if (h > base) {
      h = lerpD(base, h, curl);
    }
    if (h > ridge) h = lerpD(ridge, h, glow);
    return _scaled(_lower(column.line, curl).translate(0, -h));
  }

  final points = [
    for (final column in _columns)
      [
        for (final (row, height) in heights(column).indexed)
          point(column, row, height),
      ],
  ];

  return surface(
    cols: _columns.length,
    rows: rows,
    at: (row, u) => _through([for (final column in points) column[row]], u),
    color: (row, col, _) => fade(
      C(_skyColors[row][col]),
      row == 0 || row == rows - 1 ? 0 : 1,
    ),
    space: OMeshColorSpace.linear,
  );
}

/// One station of the ribbon: the dark inside the curl, the pink core, the
/// dark outside, and how wide the core is on either side.
typedef _Station = ({
  Offset inner,
  Offset core,
  Offset outer,
  double before,
  double after,
});

/// The ribbon, station by station from the flare on.
const List<_Station> _stations = [
  (
    inner: Offset(272, 680),
    core: Offset(276, 600),
    outer: Offset(277, 597),
    before: 8.0,
    after: 1.0,
  ),
  (
    inner: Offset(306, 686),
    core: Offset(314, 606),
    outer: Offset(316, 599),
    before: 8.0,
    after: 2.0,
  ),
  (
    inner: Offset(333, 696),
    core: Offset(353, 618),
    outer: Offset(357, 605),
    before: 5.0,
    after: 2.5,
  ),
  (
    inner: Offset(347, 708),
    core: Offset(392, 626),
    outer: Offset(400, 611),
    before: 5.0,
    after: 2.5,
  ),
  (
    inner: Offset(347, 720),
    core: Offset(432, 638.5),
    outer: Offset(442, 621),
    before: 5.0,
    after: 4.5,
  ),
  (
    inner: Offset(324, 729),
    core: Offset(473.5, 655),
    outer: Offset(488, 636),
    before: 7.0,
    after: 6.0,
  ),
  (
    inner: Offset(302, 733),
    core: Offset(514.7, 678.5),
    outer: Offset(550, 648),
    before: 7.0,
    after: 7.0,
  ),
  (
    inner: Offset(280, 742),
    core: Offset(541, 711),
    outer: Offset(660, 697),
    before: 9.0,
    after: 6.5,
  ),
  (
    inner: Offset(264, 750),
    core: Offset(540, 747),
    outer: Offset(731, 838),
    before: 14.0,
    after: 8.0,
  ),
  (
    inner: Offset(242, 761),
    core: Offset(507, 794),
    outer: Offset(690, 1040),
    before: 20.0,
    after: 11.0,
  ),
  (
    inner: Offset(222, 780),
    core: Offset(436, 848),
    outer: Offset(618, 1165),
    before: 22.0,
    after: 13.0,
  ),
  (
    inner: Offset(165, 826),
    core: Offset(335, 905),
    outer: Offset(510, 1310),
    before: 24.0,
    after: 17.0,
  ),
  (
    inner: Offset(85, 868),
    core: Offset(207, 968),
    outer: Offset(330, 1430),
    before: 26.0,
    after: 22.0,
  ),
  (
    inner: Offset(-95, 932),
    core: Offset(-5, 1063),
    outer: Offset(-20, 1535),
    before: 28.0,
    after: 27.0,
  ),
];

/// Rows inside the curl, as fractions of the way from the rim of the core.
const _inside = [1.0, 0.6, 0.335, 0.175, 0.068, 0.0];

/// Rows outside the curl, counted the same way.
const _outside = [0.08, 0.27, 0.42, 0.58, 1.0];

/// The ribbon, which is see-through at its first station, where it takes over
/// the colors of the horizon, and along both of its outer rows.
OMeshRect _ribbon(double curl) {
  final rows = _inside.length + 1 + _outside.length;

  // The point [t] of the way from the rim of the core to [end].
  Offset past(Offset core, Offset end, double width, double t) {
    final rim = width / (end - core).distance;
    return Offset.lerp(core, end, rim + (1 - rim) * t)!;
  }

  return surface(
    cols: _stations.length,
    rows: rows,
    space: OMeshColorSpace.linear,
    at: (row, u) => _through(
      [
        for (final (:inner, :core, :outer, :before, :after) in _stations)
          _scaled(
            _lower(
              switch (row - _inside.length) {
                < 0 => past(core, inner, before, _inside[row]),
                0 => core,
                final r => past(core, outer, after, _outside[r - 1]),
              },
              curl,
            ),
          ),
      ],
      u,
    ),
    color: (row, col, _) => fade(
      C(_ribbonColors[row][col]),
      col == 0 || row == 0 || row == rows - 1 ? 0 : 1,
    ),
  );
}

/// The colors of the sky, row by row, top down.
const _skyColors = [
  // The end of the glow, see-through.
  [
    0xff010101,
    0xff000000,
    0xff000000,
    0xff000000,
    0xff000000,
    0xff010101,
    0xff010101,
    0xff000002,
    0xff010103,
    0xff010103,
    0xff010103,
    0xff020202,
  ],
  // The glow, 0.67 of the way from the crest to its end.
  [
    0xff010101,
    0xff000002,
    0xff020109,
    0xff02000d,
    0xff010217,
    0xff010221,
    0xff040224,
    0xff040329,
    0xff04032d,
    0xff05052b,
    0xff050529,
    0xff00011e,
  ],
  // The glow, 0.49 of the way.
  [
    0xff000000,
    0xff02000d,
    0xff010220,
    0xff01052a,
    0xff040c4a,
    0xff0a126a,
    0xff0d167b,
    0xff0f1989,
    0xff141d95,
    0xff151c8e,
    0xff161974,
    0xff151260,
  ],
  // The glow, 0.33 of the way.
  [
    0xff010103,
    0xff020322,
    0xff070a4d,
    0xff070d6b,
    0xff0c1ca7,
    0xff192ed7,
    0xff2538ea,
    0xff2a3ff4,
    0xff243ced,
    0xff203aec,
    0xff1c36e6,
    0xff2034de,
  ],
  // The glow, 0.16 of the way.
  [
    0xff01000e,
    0xff0a0947,
    0xff1920a5,
    0xff1d32d9,
    0xff354ffe,
    0xff4f6efd,
    0xff5676fd,
    0xff4d70fd,
    0xff466ffd,
    0xff506ffe,
    0xff5464fe,
    0xff3e53fd,
  ],
  // The crest.
  [
    0xff03022a,
    0xff1c1893,
    0xff4c4dfd,
    0xff6271fe,
    0xff73a1ff,
    0xff86afff,
    0xff80adfe,
    0xff8cb4fe,
    0xff92b9fe,
    0xff84adff,
    0xff699dff,
    0xff5988ff,
  ],
  // Between the crest and the dip.
  [
    0xff050448,
    0xff2720bc,
    0xff6964ff,
    0xff808dff,
    0xff8fbaff,
    0xffa3c1ff,
    0xffb2c5ff,
    0xffbcc5fe,
    0xffa7b5fe,
    0xff7f96ff,
    0xff5e7aff,
    0xff4a7bfe,
  ],
  // The dip.
  [
    0xff08077e,
    0xff3331ec,
    0xff867bfd,
    0xff98abff,
    0xffa3ccfd,
    0xffd2d5ff,
    0xffe4cefd,
    0xffd1b7ff,
    0xff9b8afc,
    0xff595bfe,
    0xff3745fd,
    0xff2f39f2,
  ],
  // Between the dip and the ridge.
  [
    0xff0b15ab,
    0xff4243fd,
    0xffa199fe,
    0xffc0caff,
    0xffd9defe,
    0xfffbe1fc,
    0xfff4c5fb,
    0xffcaa3ff,
    0xff8377ff,
    0xff4f67fd,
    0xff376efe,
    0xff295fff,
  ],
  // The ridge.
  [
    0xff2032ee,
    0xff5a76fd,
    0xffc9d1ff,
    0xfff6f5fa,
    0xfffdf8fc,
    0xfffceefd,
    0xfff3dbff,
    0xffbbbfff,
    0xff8eb2ff,
    0xff70acfd,
    0xff75abff,
    0xff5ea3fc,
  ],
  // Between the ridge and the line.
  [
    0xff2c4cfd,
    0xff75a7fe,
    0xffe5eafe,
    0xfffefefc,
    0xfffefcfb,
    0xfffee3ef,
    0xfffac4e6,
    0xffe8b5f2,
    0xffbda8f7,
    0xff9f8cf2,
    0xff7480fb,
    0xff5a80ff,
  ],
  // The horizon line.
  [
    0xff3e67fd,
    0xff90afff,
    0xfff7effe,
    0xfffefefc,
    0xfffaeff7,
    0xfffbbedf,
    0xfff997ca,
    0xfff578b0,
    0xffd672be,
    0xff9b53a9,
    0xff664ac7,
    0xff485cfb,
  ],
  // Under the line, the first height.
  [
    0xff333ded,
    0xff9079fd,
    0xffd5b7ff,
    0xffe4daff,
    0xffeadcfd,
    0xffe1aafd,
    0xffb871da,
    0xff7e4ba2,
    0xff783570,
    0xff6e2a5c,
    0xff4b267a,
    0xff3436c7,
  ],
  // Under the line, the second height.
  [
    0xff1f0f62,
    0xff6241ac,
    0xff9169e6,
    0xff9675f7,
    0xff8f79ff,
    0xffb09cfd,
    0xff7259ea,
    0xff493496,
    0xff2f1b5a,
    0xff1c0a34,
    0xff1c0a39,
    0xff1c1c88,
  ],
  // Under the line, between the second and the third height.
  [
    0xff170a4c,
    0xff3c267a,
    0xff6040aa,
    0xff6445be,
    0xff6044d1,
    0xff6858e4,
    0xff503ab8,
    0xff34238a,
    0xff161049,
    0xff08052f,
    0xff090427,
    0xff0f0e54,
  ],
  // Under the line, the third height.
  [
    0xff0f0633,
    0xff221353,
    0xff36206e,
    0xff382380,
    0xff3c2799,
    0xff3b2bb6,
    0xff372797,
    0xff1e176a,
    0xff0b073b,
    0xff010220,
    0xff00021b,
    0xff06052c,
  ],
  // Under the line, the fourth height.
  [
    0xff02020a,
    0xff05021a,
    0xff080422,
    0xff080424,
    0xff090430,
    0xff0b0549,
    0xff12107a,
    0xff0e0a50,
    0xff05032a,
    0xff010013,
    0xff01010d,
    0xff020109,
  ],
  // Under the line, the fifth height, see-through.
  [
    0xff000006,
    0xff01000a,
    0xff010012,
    0xff010018,
    0xff000018,
    0xff000020,
    0xff060a60,
    0xff04042a,
    0xff00000e,
    0xff00000c,
    0xff00000a,
    0xff010108,
  ],
];

/// The colors of the ribbon, row by row, from inside the curl out.
const _ribbonColors = [
  // The end inside the curl, see-through.
  [
    0xff070420,
    0xff070325,
    0xff040324,
    0xff010120,
    0xff00021b,
    0xff010010,
    0xff02000d,
    0xff02010b,
    0xff010005,
    0xff010103,
    0xff010101,
    0xff000002,
    0xff010007,
    0xff010103,
  ],
  // Inside, 0.6 of the way from the rim of the core to the end.
  [
    0xff2b1a68,
    0xff241563,
    0xff190e5c,
    0xff100b55,
    0xff0a0849,
    0xff060539,
    0xff060435,
    0xff010126,
    0xff010124,
    0xff000018,
    0xff020217,
    0xff020122,
    0xff000a3b,
    0xff07106a,
  ],
  // Inside, 0.335 of the way.
  [
    0xff5b3dad,
    0xff553ab8,
    0xff462dac,
    0xff36249b,
    0xff231a93,
    0xff160f7e,
    0xff09086a,
    0xff050962,
    0xff020753,
    0xff02084a,
    0xff010b54,
    0xff04127c,
    0xff0f1e9e,
    0xff111c9c,
  ],
  // Inside, 0.175 of the way.
  [
    0xff8b6aec,
    0xff7c60f6,
    0xff674ce6,
    0xff5944e8,
    0xff4139e2,
    0xff2b2cd6,
    0xff1820c8,
    0xff0e1fcb,
    0xff0a1cc4,
    0xff081dc4,
    0xff1023c8,
    0xff1d2ad0,
    0xff2630cd,
    0xff1f28ba,
  ],
  // Inside, 0.068 of the way.
  [
    0xffbaa7fe,
    0xff9f8fff,
    0xff8d77fd,
    0xff7870ff,
    0xff6262ff,
    0xff4b56fe,
    0xff334dfd,
    0xff3254fe,
    0xff3350fd,
    0xff3748fe,
    0xff3c40fc,
    0xff453deb,
    0xff3d3cdb,
    0xff292dce,
  ],
  // The inner rim of the core.
  [
    0xffe4daff,
    0xffcec6ff,
    0xffb1a2ff,
    0xffafa3fe,
    0xffaa9bfe,
    0xff9189fe,
    0xff887bfc,
    0xffa57bfb,
    0xff9f74fb,
    0xff8664fb,
    0xff7659fa,
    0xff6449eb,
    0xff4f41de,
    0xff2e30d1,
  ],
  // The core.
  [
    0xfffdfcfd,
    0xfff4e8fe,
    0xffdbcbff,
    0xffd1c7fd,
    0xffccb9fe,
    0xffdb9be9,
    0xffeb8fda,
    0xfff192ca,
    0xffef9bdd,
    0xffd190ea,
    0xffab7cf2,
    0xff8860f6,
    0xff6a54f6,
    0xff3837e8,
  ],
  // Outside, 0.08 of the way from the rim of the core to the end.
  [
    0xfffefefc,
    0xfffaf0fb,
    0xffe6cffd,
    0xffcfbefe,
    0xffaba5fe,
    0xff859bff,
    0xff6ea3ff,
    0xff90c4fe,
    0xffa2ccfe,
    0xff8ebcfe,
    0xff80a3fd,
    0xff6c89ff,
    0xff505ffe,
    0xff2b33f8,
  ],
  // Outside, 0.27 of the way.
  [
    0xfffdfcfc,
    0xfffbf3fc,
    0xfff0d2fb,
    0xffdbb4fd,
    0xffa995fe,
    0xff777ffe,
    0xff4f6afd,
    0xff5672fe,
    0xff5a75fe,
    0xff4a50fb,
    0xff413af0,
    0xff3b33ec,
    0xff3e3af2,
    0xff1f2be3,
  ],
  // Outside, 0.42 of the way.
  [
    0xfffdfcfc,
    0xfffbf3fc,
    0xfff2d3f8,
    0xffe3affa,
    0xffac89fe,
    0xff7875fe,
    0xff3b3ede,
    0xff3338c8,
    0xff302fbc,
    0xff1c1484,
    0xff140b6e,
    0xff100b70,
    0xff1e16aa,
    0xff2118aa,
  ],
  // Outside, 0.58 of the way.
  [
    0xfffefdfc,
    0xfffdf7fc,
    0xfff8d6f6,
    0xffedaef6,
    0xffaf83fd,
    0xff756bfc,
    0xff3630b0,
    0xff121266,
    0xff09083e,
    0xff020026,
    0xff04042b,
    0xff03032f,
    0xff0e0854,
    0xff110b60,
  ],
  // The end outside the curl, see-through.
  [
    0xfffdfdfc,
    0xfffdf8fc,
    0xfffdddf0,
    0xfffab7e8,
    0xffd186ee,
    0xff7a57e0,
    0xff483299,
    0xff0b083c,
    0xff000002,
    0xff000002,
    0xff010005,
    0xff010005,
    0xff010005,
    0xff010005,
  ],
];
