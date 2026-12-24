import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const petrolGrain = OMeshGrain(
  amount: 0.03,
  scatter: 1.6,
  shadows: 0.8,
  midtones: 1,
  highlights: 0.6,
);

/// The cream at the bottom, which fills the box under the first mesh.
const _ground = C(0xffffe99f);

/// The distance between two rows below which their blend is squeezed less.
const _close = 0.01;

/// How much of the squeeze varies from vertex to vertex.
const _uneven = 0.2;

/// One mesh of the picture, row by row, with [width] vertices in a row.
///
/// A vertex is x and y in ten-thousandths of the picture, the direction of
/// the row there in degrees (0 points right, 90 down) and its color.
class _Sheet {
  const _Sheet(this.width, this.vertices, {this.corners = const {}});

  final int width;

  /// The columns where every row turns a sharp corner. Their directions are
  /// not used.
  final Set<int> corners;
  final List<(int, int, int, int)> vertices;

  int get height => vertices.length ~/ width;

  Offset _point(int i) => Offset(vertices[i].$1 / 1e4, vertices[i].$2 / 1e4);

  bool _clear(int i) => vertices[i].$4 >>> 24 == 0;

  /// Draws the sheet with every point moved by [warp].
  ///
  /// Rows curve along their directions. [crisp] squeezes the blend between two
  /// rows into a thin edge, up to 1, and widens it below 0.
  OMeshRect mesh(
    Offset Function(Offset p) warp, {
    double crisp = 0,
    Color? bg,
  }) {
    OVertex at(Offset p) {
      final q = warp(p);
      return OVertex(q.dx, q.dy);
    }

    OVertex handles(int i) {
      final col = i % width;
      final p = _point(i);
      final along = Offset.fromDirection(vertices[i].$3 * math.pi / 180);

      // A third of the way to the vertex [to], along the row. A corner takes
      // the direction that bends evenly into the one at [to].
      OVertex side(int to) {
        final way = _point(to) - p;
        if (!corners.contains(col)) {
          return at(p + along * (to > i ? way.distance : -way.distance) / 3);
        }
        if (corners.contains(to % width)) return at(p + way / 3);
        final turn = way.direction * 2 - vertices[to].$3 * math.pi / 180;
        final sign = to > i ? 1 : -1;
        return at(p + Offset.fromDirection(turn, sign * way.distance / 3));
      }

      // Straight towards the vertex [to] in the next row. The longer the
      // handle, the longer the color of this vertex holds on that side. Rows
      // closer than [_close] and steps to a clear row keep a wider blend, and
      // a stable random part makes the edge differ from vertex to vertex.
      OVertex across(int to) {
        final way = _point(to) - p;
        final room = math.min(1, way.distance / _close);
        final lean = 1 - _uneven * hash(to > i ? 3 : 8, i);
        final hold = _clear(i) || _clear(to) ? 0.0 : crisp * room * lean;
        return at(p + way * (1 + 2 * hold) / 3);
      }

      final q = at(p);
      return BezierOVertex(
        q.x,
        q.y,
        north: i < width ? null : across(i - width),
        east: col == width - 1 ? null : side(i + 1),
        south: i + width < vertices.length ? across(i + width) : null,
        west: col == 0 ? null : side(i - 1),
      );
    }

    return OMeshRect(
      width: width,
      height: height,
      backgroundColor: bg,
      colorSpace: OMeshColorSpace.linear,
      vertices: [for (var i = 0; i < vertices.length; i++) handles(i)],
      colors: [for (final vertex in vertices) C(vertex.$4)],
    );
  }
}

/// The soft paint under everything: the green eye and the peach at the top
/// left, the black, the navy, the pale channel with its blue side, and the
/// olive, teal and rust to the right of it.
const _base = _Sheet(10, [
  (-100, 300, 61, 0xffb9c794),
  (650, 1200, 39, 0xffe8b48c),
  (1650, 1750, 17, 0xfff29965),
  (2150, 1850, 15, 0xff77c2ba),
  (4400, 3600, 36, 0xffc1b3a4),
  (5400, 4300, 36, 0xff90686a),
  (6080, 4800, 34, 0xff776281),
  (6230, 4900, 33, 0xff816b88),
  (8000, 5950, 11, 0xff8e506c),
  (10100, 5600, -30, 0xffd84d31),
  (-100, 2050, 35, 0xffffd98e),
  (800, 2430, 11, 0xff2c5a48),
  (1550, 2450, 4, 0xff9aac7b),
  (2480, 2550, 23, 0xffe6dfa6),
  (3300, 3350, 42, 0xffc9e6c4),
  (5500, 5000, 27, 0xffb9e2cd),
  (6180, 5300, 36, 0xff1d97bf),
  (6340, 5430, 38, 0xffc3c184),
  (7900, 6200, 14, 0xff3f6a6c),
  (10100, 6100, -19, 0xffb24b28),
  (-100, 3050, -26, 0xff35c29c),
  (950, 2900, 10, 0xfffcd3a0),
  (1800, 3300, 27, 0xffac7f76),
  (3000, 4000, 23, 0xff0b1f5f),
  (4300, 4350, 26, 0xffc8e6cf),
  (5750, 5700, 36, 0xffcfe8cb),
  (6360, 6100, 7, 0xff42a6b8),
  (6560, 6100, 2, 0xffada453),
  (7950, 6620, 15, 0xff5a7f74),
  (10100, 6900, 0, 0xffc14a2a),
  (-100, 3850, -10, 0xfff6b056),
  (900, 3900, 16, 0xffce8647),
  (2000, 4600, 25, 0xff8f5457),
  (3500, 5050, 12, 0xff111d56),
  (4800, 5250, 26, 0xffc9ebcd),
  (5950, 6550, 31, 0xffd6e2cb),
  (6490, 6800, 6, 0xff749ba7),
  (6690, 6800, 1, 0xffb79a5a),
  (8200, 7100, 6, 0xff75685c),
  (10100, 7100, -6, 0xffb4482a),
  (-100, 4300, -13, 0xff9d6626),
  (900, 4400, 25, 0xff93562e),
  (1780, 5500, 37, 0xffb0563b),
  (4350, 6000, 9, 0xff10235f),
  (5050, 6100, 20, 0xffc8e4c8),
  (6150, 7350, 25, 0xffdcd8bc),
  (6620, 7500, 5, 0xffa9a6b4),
  (7050, 7450, -4, 0xffd2794a),
  (8250, 7520, 1, 0xff8a9a86),
  (10100, 7420, -7, 0xff5f8472),
  (-100, 4700, -13, 0xff07041f),
  (900, 4900, 35, 0xff07041f),
  (1430, 6000, 52, 0xff07041f),
  (4600, 6900, 15, 0xff122c66),
  (5750, 7200, 37, 0xffd2dcb8),
  (6300, 7950, 38, 0xffe3b9a4),
  (6750, 8200, 19, 0xffc6a5a4),
  (7600, 8250, 0, 0xfff2b574),
  (8500, 8200, -6, 0xffb9c69a),
  (10100, 7900, -15, 0xffbb9468),
  (-100, 10100, 1, 0xff07041f),
  (1500, 10100, -1, 0xff07041f),
  (3800, 10000, -15, 0xff07041f),
  (5000, 9500, -9, 0xffffe99f),
  (5800, 9500, 0, 0xffffe99f),
  (6500, 9500, 0, 0xffffe99f),
  (7200, 9500, 0, 0xffffe99f),
  (8000, 9500, 2, 0xffffe99f),
  (9200, 9600, 6, 0xffb8604f),
  (10100, 9700, 7, 0xffb8604f),
]);

/// Two parts in one mesh: the pale striations at the bottom left, then the
/// bends in the top right corner. Two clear rows join them.
const _left = _Sheet(4, [
  (-121, 5983, -17, 0x00263351),
  (783, 6068, 28, 0x00202946),
  (1398, 7010, 55, 0x0008092c),
  (2799, 8781, 45, 0x00c4b887),
  (-100, 6050, -17, 0xff263351),
  (750, 6130, 28, 0xff202946),
  (1340, 7050, 55, 0xff08092c),
  (2750, 8830, 45, 0xffc4b887),
  (-100, 6450, -18, 0xff19294b),
  (650, 6500, 26, 0xff8fa39c),
  (1200, 7200, 51, 0xffd8dcb0),
  (2600, 8880, 49, 0xff3c4a66),
  (-100, 6800, -2, 0xff1a2d4f),
  (550, 6950, 28, 0xff2c3e59),
  (1150, 7600, 46, 0xff0d1236),
  (2500, 8930, 43, 0xff0a0a2c),
  (-100, 7400, 5, 0xffc7cfa2),
  (500, 7550, 23, 0xff546b6b),
  (1030, 7880, 34, 0xff3b5064),
  (2400, 8980, 44, 0xff07041f),
  (-100, 7980, -28, 0xffd2d38d),
  (700, 7880, 13, 0xffe8e9a6),
  (1400, 8380, 36, 0xffeef0a6),
  (2440, 9000, 26, 0xff201a2c),
  (-100, 8220, -15, 0xff6f8488),
  (750, 8260, 20, 0xff5d7580),
  (1240, 8570, 24, 0xffe0cf92),
  (2360, 9160, 30, 0xff140a1c),
  (-100, 8670, -5, 0xffbdc188),
  (600, 8660, 4, 0xff899079),
  (1200, 8740, 18, 0xff140c20),
  (2500, 9440, 34, 0xff07041f),
  (-100, 8860, 1, 0xff6e8177),
  (600, 8900, 5, 0xff5c6d72),
  (1350, 9000, 11, 0xff5f7c84),
  (3400, 9720, 28, 0xff07041f),
  (-100, 9120, 6, 0xfff3cd92),
  (600, 9200, 7, 0xffe8b98a),
  (1450, 9330, 10, 0xffffd79a),
  (4400, 10020, 17, 0xff9a3a30),
  (-100, 9240, 2, 0xff5d7f88),
  (600, 9310, 9, 0xff33566e),
  (1380, 9500, 14, 0xff14203e),
  (4600, 10240, 12, 0xff100a22),
  (-100, 9550, 12, 0xffdfd098),
  (550, 9700, 14, 0xffb8bc92),
  (1300, 9900, 14, 0xff5d7a80),
  (4800, 10500, 5, 0xff0a0a28),
  (-100, 11000, 0, 0x0007041f),
  (500, 11000, 0, 0x0007041f),
  (1100, 11000, 0, 0x0007041f),
  (3300, 11000, 0, 0x0007041f),
  (4940, 2660, 21, 0x009b635e),
  (7200, 3900, 37, 0x00c84f22),
  (8240, 4800, 23, 0x00cb5223),
  (10100, 4760, -26, 0x00d17643),
  (4940, 2060, 21, 0xff9b635e),
  (7200, 3300, 37, 0xffc84f22),
  (8240, 4200, 23, 0xffcb5223),
  (10100, 4160, -26, 0xffd17643),
  (5500, 1550, 30, 0xff9c736b),
  (7630, 2730, 58, 0xffa08c8c),
  (8550, 3630, 20, 0xff9f6b88),
  (10100, 3480, -33, 0xffb16667),
  (6900, 1100, 45, 0xff5a8ab0),
  (7920, 2500, 68, 0xff4d82a8),
  (8660, 3070, 16, 0xff5c70a4),
  (10100, 2860, -37, 0xff6a6a9c),
  (7600, 1050, 50, 0xff6f9aa0),
  (8130, 2040, 74, 0xff4c86a0),
  (8830, 2300, 6, 0xff5a948e),
  (10100, 2180, -22, 0xff68a48c),
  (8000, 850, 40, 0xff5c5c88),
  (8660, 1560, 62, 0xff5f628f),
  (9300, 1860, 8, 0xff425e94),
  (10100, 1780, -22, 0xff3f6498),
  (7800, -200, 35, 0xff5a7898),
  (9220, 900, 56, 0xff7c7088),
  (9640, 1340, 28, 0xff83788a),
  (10100, 1460, 1, 0xff887888),
  (8800, -130, 52, 0xff23407a),
  (9320, 540, 46, 0xff37265a),
  (9740, 980, 38, 0xff5a143c),
  (10100, 1200, 25, 0xff5f2a4c),
  (9750, -150, 30, 0xff0a7a90),
  (9930, -60, 35, 0xff147a8c),
  (10080, 80, 45, 0xff1a7888),
  (10160, 200, 55, 0xff207484),
]);

/// The rust and cream that run down to the bottom edge, with the thin coral
/// thread above them. The rows start clear at the top, and only the thread
/// reaches all the way up.
const _flames = _Sheet(7, [
  (1671, 5685, 101, 0x0089493b),
  (1560, 6850, 90, 0x00b04a36),
  (1602, 7569, 76, 0x00e07850),
  (1912, 8243, 58, 0x00f2b08a),
  (2383, 8749, 105, 0x00e8a888),
  (2007, 9149, 52, 0x00c9503c),
  (4681, 10318, 14, 0x00e05a40),
  (1750, 5700, 101, 0x0089493b),
  (1640, 6850, 90, 0xffb04a36),
  (1680, 7550, 76, 0xffe07850),
  (1980, 8200, 58, 0xfff2b08a),
  (2460, 8770, 105, 0xffe8a888),
  (2070, 9100, 52, 0xffc9503c),
  (4700, 10240, 14, 0xffe05a40),
  (2050, 5700, 85, 0x00a0483a),
  (2050, 6700, 95, 0xff9c4236),
  (1960, 7360, 86, 0xfff9a26c),
  (2220, 8150, 65, 0xffffdc98),
  (2640, 8840, 90, 0xffffe3a0),
  (2550, 9200, 50, 0xffffc890),
  (5000, 10240, 17, 0xffffc890),
  (2350, 5500, 61, 0x00784649),
  (2600, 6500, 91, 0xffc05340),
  (2340, 7480, 83, 0xffffe296),
  (2500, 7960, 69, 0xfff0603f),
  (2900, 8830, 58, 0xff8f9c88),
  (3250, 9300, 48, 0xffffeaa4),
  (5300, 10240, 20, 0xffffb890),
  (2160, 4040, 62, 0x00e07055),
  (3300, 6540, 98, 0xffb8503f),
  (2760, 7380, 102, 0xffffc27e),
  (2800, 8100, 76, 0xffe9482e),
  (3060, 8700, 58, 0xfff89a72),
  (3800, 9440, 38, 0xfff77f5a),
  (5460, 10240, 23, 0xffffe9a2),
  (2220, 3980, 62, 0xd2e07055),
  (3590, 6430, 92, 0xffdc563a),
  (3120, 7400, 101, 0xfff0623f),
  (3100, 8100, 80, 0xfff6ad78),
  (3350, 8730, 53, 0xfff4805c),
  (4150, 9220, 31, 0xffffeaa2),
  (5950, 10240, 25, 0xffffa888),
  (2240, 3960, 62, 0x00e07055),
  (3710, 6420, 90, 0x00a85048),
  (3340, 7200, 105, 0xffdfa382),
  (3270, 8000, 79, 0xff9aa492),
  (3480, 8520, 57, 0xff35545f),
  (4320, 9120, 33, 0xfff4704e),
  (6350, 10240, 27, 0xffffeca6),
  (3300, 5350, 17, 0x001e2654),
  (4000, 6600, 105, 0x000f275b),
  (3640, 7150, 111, 0xffc4ab90),
  (3560, 8000, 82, 0xfff0d5a2),
  (3820, 8700, 52, 0xffe8d3a4),
  (4580, 9140, 29, 0xffffeda4),
  (6740, 10240, 28, 0xffffeca6),
  (3500, 5250, 31, 0x00152156),
  (4200, 6650, 96, 0x000a2b63),
  (3940, 7350, 102, 0xff8c6a58),
  (3880, 8050, 75, 0xffea5a40),
  (4300, 8630, 48, 0xfff0694c),
  (4960, 9180, 36, 0xfff0805c),
  (7450, 10240, 27, 0xffffc8a0),
  (3700, 5150, 34, 0x001f3064),
  (4400, 6700, 97, 0x000e3b77),
  (4200, 7300, 102, 0x00564245),
  (4140, 8000, 73, 0x005a3038),
  (4600, 8550, 45, 0x00544648),
  (5300, 9120, 35, 0x00d87858),
  (8000, 10240, 24, 0x00ffe8a0),
]);

/// The dark folds and the mauve lobe under the channel, the rust ridge below
/// them and the lobe in the corner. The first row is clear, just outside the
/// rim, and the last row fades into the cream.
const _lower = _Sheet(
  9,
  [
    (3840, 7110, -12, 0x0015285a),
    (5637, 6936, 40, 0x00694a53),
    (6168, 7873, 40, 0x007e5253),
    (6843, 8181, 70, 0x00958076),
    (7455, 8875, 22, 0x00806a68),
    (8995, 9330, 45, 0x00985f5a),
    (8925, 8700, -70, 0x00695b7b),
    (9362, 8236, -42, 0x005c557c),
    (10122, 7982, -10, 0x00525f9b),
    (3850, 7140, -12, 0xff15285a),
    (5625, 6950, 40, 0xff694a53),
    (6156, 7888, 40, 0xff7e5253),
    (6825, 8188, 70, 0xff958076),
    (7440, 8900, 22, 0xff806a68),
    (9000, 9375, 45, 0xff985f5a),
    (8962, 8719, -70, 0xff695b7b),
    (9375, 8250, -42, 0xff5c557c),
    (10125, 8000, -10, 0xff525f9b),
    (3750, 7550, -40, 0xffa8462e),
    (5150, 7300, 20, 0xff10265c),
    (5890, 7900, 35, 0xff94504e),
    (6550, 8300, 34, 0xffb08a84),
    (7430, 8990, 17, 0xff5f7478),
    (9070, 9620, -65, 0xff7a5652),
    (9050, 8740, -65, 0xff676395),
    (9425, 8310, -36, 0xff626fa6),
    (10120, 8070, -2, 0xff6174aa),
    (3800, 8000, -31, 0xff2a2c3c),
    (5000, 7830, 15, 0xff96482f),
    (5760, 8300, 29, 0xffa05c58),
    (6550, 8700, 23, 0xffe6cba4),
    (7420, 9070, 15, 0xff6a4650),
    (9100, 10100, -55, 0xffb8604f),
    (9170, 8930, -63, 0xffb0594b),
    (9570, 8450, -35, 0xffb45942),
    (10120, 8240, -7, 0xffb85d46),
    (4150, 8550, -38, 0xff2a2830),
    (5340, 8450, 28, 0xff14245f),
    (5780, 8880, 30, 0xffc49a80),
    (6670, 9000, 5, 0xfff2dcaa),
    (7450, 9140, 14, 0xffb0543c),
    (8900, 10500, -36, 0xffa86064),
    (9250, 9220, -56, 0xff3a6a9c),
    (9560, 8860, -26, 0xff4c5c80),
    (10120, 8870, 28, 0xffa55d49),
    (4550, 9000, 3, 0xff3a2e38),
    (5150, 9020, 1, 0xffb8502f),
    (5750, 9020, 4, 0xffb14932),
    (6650, 9160, 5, 0xffac5139),
    (7600, 9250, 13, 0xffa85143),
    (8650, 10700, -21, 0xffa06070),
    (9260, 9700, -44, 0xff136abc),
    (9740, 9350, -19, 0xffb8583f),
    (10120, 9300, 4, 0xffa76558),
    (4800, 9350, -24, 0xff4a4a58),
    (5300, 9200, -9, 0xff4c5a6c),
    (5800, 9180, 1, 0xff4a4a62),
    (6650, 9280, 5, 0xff5d7088),
    (7800, 9380, 16, 0xff78988f),
    (8350, 10700, 23, 0xff9a7478),
    (9640, 10300, -38, 0xff1366b8),
    (9860, 10100, -36, 0xff4a4c74),
    (10160, 9940, -20, 0xffc36c52),
    (5000, 9600, -30, 0x00ffe8a0),
    (5400, 9440, -14, 0x00ffe8a0),
    (5850, 9400, 0, 0x00ffe8a0),
    (6600, 9500, 6, 0x00ffe8a0),
    (7750, 9550, 34, 0x00e8e8b0),
    (8200, 10700, 40, 0x00e8c8a0),
    (9700, 10800, -40, 0x001366b8),
    (9950, 10500, -50, 0x007a4a58),
    (10200, 10200, -50, 0x00c16c54),
  ],
  corners: {5},
);

/// The scallops and folds of the shore. The first row is clear, just outside
/// the dark rim, and the last row fades into the navy.
const _shore = _Sheet(
  19,
  [
    (1690, 2895, -78, 0x0017607b),
    (1989, 2306, 5, 0x0017607b),
    (2198, 2610, 35, 0x00728084),
    (2529, 2716, 60, 0x007a646d),
    (2680, 2957, 15, 0x0064717d),
    (3018, 3337, 70, 0x003a4664),
    (3312, 3488, 0, 0x001f5072),
    (3765, 3514, 55, 0x002e82a9),
    (3662, 4002, 95, 0x0026618f),
    (4112, 4295, 75, 0x001e4f8a),
    (4310, 4675, 10, 0x005f6c72),
    (4848, 4942, 43, 0x00646a72),
    (5147, 5423, 88, 0x004c5560),
    (4827, 5720, 112, 0x005a4c58),
    (4555, 5925, 87, 0x007a4a44),
    (4958, 5995, -12, 0x0054565e),
    (5440, 6172, 52, 0x0048606c),
    (5554, 6588, 104, 0x004f6468),
    (4970, 6850, -153, 0x0094504a),
    (1720, 2870, -78, 0xff17607b),
    (1988, 2325, 5, 0xff17607b),
    (2188, 2625, 35, 0xff728084),
    (2513, 2725, 60, 0xff7a646d),
    (2675, 2975, 15, 0xff64717d),
    (3000, 3344, 70, 0xff3a4664),
    (3312, 3506, 0, 0xff1f5072),
    (3750, 3525, 55, 0xff2e82a9),
    (3644, 4000, 95, 0xff26618f),
    (4094, 4300, 75, 0xff1e4f8a),
    (4310, 4700, 10, 0xff5f6c72),
    (4830, 4960, 43, 0xff646a72),
    (5120, 5420, 88, 0xff4c5560),
    (4800, 5710, 112, 0xff5a4c58),
    (4560, 5930, 87, 0xff7a4a44),
    (4960, 6020, -12, 0xff54565e),
    (5420, 6190, 52, 0xff48606c),
    (5530, 6570, 104, 0xff4f6468),
    (4980, 6820, -153, 0x0094504a),
    (1760, 2830, -78, 0x0015677d),
    (1960, 2500, 10, 0xff1d6a78),
    (2112, 2700, 30, 0xff71878a),
    (2406, 2825, 50, 0xff8e6672),
    (2575, 3075, 30, 0xff816b76),
    (2875, 3406, 60, 0xff3d768e),
    (3250, 3656, 0, 0xff2b7c98),
    (3594, 3700, 70, 0xffa0d6d9),
    (3500, 4062, 90, 0xff1a6a9f),
    (3950, 4450, 70, 0xff2674a5),
    (4310, 4940, 16, 0xff9cc0bc),
    (4680, 5130, 39, 0xff7c5a62),
    (4920, 5400, 85, 0xff5a5a6c),
    (4650, 5660, 115, 0xff8a5a5c),
    (4440, 5970, 82, 0xffa85a50),
    (4900, 6140, 5, 0xff7a4a50),
    (5290, 6290, 45, 0xff34365a),
    (5370, 6510, 90, 0xff6b8a88),
    (4760, 6720, -128, 0x00a85a50),
    (1810, 2820, -78, 0x00257784),
    (2030, 2800, 10, 0x003f8f86),
    (2188, 3000, 30, 0x004b8597),
    (2438, 3188, 50, 0x00587187),
    (2688, 3406, 30, 0x0038819d),
    (2906, 3750, 60, 0x001c316d),
    (3250, 3875, 0, 0x001c6094),
    (3375, 3938, 70, 0x00166fa9),
    (3344, 4250, 90, 0x00265582),
    (3656, 4688, 40, 0x00294874),
    (4130, 5200, 44, 0x004a9a9c),
    (4350, 5400, 40, 0x008a5058),
    (4500, 5520, 76, 0x005a5070),
    (4420, 5700, 115, 0x009a5a58),
    (4260, 6050, 91, 0x007a4a60),
    (4550, 6500, 35, 0x007a4a58),
    (4750, 6600, 55, 0x008a4e50),
    (4780, 6660, 79, 0x009a5550),
    (4600, 6800, -154, 0x007a4a58),
  ],
  corners: {10, 14, 17},
);

/// The soft paint at the top and the rust, navy and cream lines that run from
/// the top edge to the right. The last row is clear.
const _outer = _Sheet(6, [
  (1200, -120, 50, 0xffd5381a),
  (2060, 1870, 3, 0xff75c2b7),
  (3560, 3000, 41, 0xff60bcbe),
  (6000, 4820, 34, 0xff4570aa),
  (7510, 5840, 27, 0xff8c6d86),
  (10100, 5670, -11, 0xffd6473d),
  (1550, -120, 52, 0xffcf2618),
  (2440, 1280, 38, 0xffd9443a),
  (3760, 2790, 46, 0xffe8c8a2),
  (6120, 4640, 44, 0xff4a7cb8),
  (7560, 5710, 27, 0xff87567a),
  (10100, 5580, -11, 0xffe24c27),
  (1932, -120, 51, 0xff8e2f74),
  (2795, 1240, 39, 0xff8c3c78),
  (3864, 2722, 49, 0xff4fb8c2),
  (6170, 4520, 47, 0xff9a6478),
  (7540, 5635, 26, 0xffb0484c),
  (10100, 5530, -10, 0xffe04e28),
  (2400, -120, 50, 0xff44508e),
  (3150, 1200, 40, 0xff7cc0ba),
  (4020, 2620, 54, 0xff9ad6cc),
  (6220, 4400, 50, 0xff5a72b2),
  (7520, 5560, 25, 0xff7a5a98),
  (10100, 5480, -9, 0xffdc4e2e),
  (2900, -120, 42, 0xffa42a1a),
  (4020, 1200, 72, 0xff7a3630),
  (4530, 2820, 52, 0xff49307a),
  (6200, 4120, 50, 0xff45388a),
  (7460, 5400, 24, 0xff6a4a92),
  (10100, 5400, -6, 0xffcf5038),
  (3162, -120, 45, 0xffc63218),
  (4153, 1173, 72, 0xff8f9088),
  (4630, 2768, 50, 0xffb44c4e),
  (6256, 4057, 50, 0xffc65a50),
  (7491, 5328, 22, 0xffce5046),
  (10100, 5300, -6, 0xffd9502e),
  (3500, -120, 48, 0xffda4414),
  (4272, 1150, 72, 0xffd2562e),
  (4730, 2716, 49, 0xffdccb94),
  (6336, 3967, 50, 0xffd84c22),
  (7519, 5264, 21, 0xffd64c26),
  (10100, 5200, -5, 0xffd44e34),
  (3688, -120, 51, 0xffb84a2c),
  (4393, 1122, 72, 0xffdccb90),
  (4809, 2670, 48, 0xffc8683e),
  (6380, 3908, 50, 0xffa87cac),
  (7540, 5214, 20, 0xffa470aa),
  (10100, 5125, -5, 0xffc85450),
  (3862, -120, 54, 0xff7a4a50),
  (4485, 1090, 74, 0xff7a7680),
  (4876, 2622, 47, 0xff7e868e),
  (6436, 3818, 51, 0xff8a7480),
  (7570, 5136, 20, 0xffb06058),
  (10100, 5050, -5, 0xffb85a5c),
  (4050, -120, 57, 0xff8a3c58),
  (4566, 1062, 75, 0xff4c3e9a),
  (4960, 2562, 46, 0xff584aa8),
  (6504, 3711, 52, 0xff4562bc),
  (7610, 5032, 20, 0xff6a58a8),
  (10100, 4950, -5, 0xffb05c68),
  (4200, -120, 58, 0xff161c54),
  (4677, 1040, 76, 0xff0e1e68),
  (5083, 2471, 43, 0xff18225e),
  (6596, 3604, 52, 0xff2c4258),
  (7670, 4876, 18, 0xff5f7884),
  (10100, 4812, -6, 0xffb4626c),
  (4320, -120, 58, 0xff44264c),
  (4820, 1020, 77, 0xff502848),
  (5200, 2380, 38, 0xff42203c),
  (6720, 3480, 52, 0xff4a2824),
  (7730, 4720, 16, 0xff5a3230),
  (10100, 4680, -8, 0xffbc6c64),
  (4440, -120, 59, 0xff9a5048),
  (4918, 1013, 78, 0xff8a5850),
  (5280, 2296, 35, 0xff74949c),
  (6792, 3444, 53, 0xffc6bc92),
  (7781, 4603, 15, 0xffb89c78),
  (10100, 4530, -9, 0xffcc8c68),
  (4540, -120, 60, 0xffa04a30),
  (4994, 1008, 78, 0xff6c7478),
  (5330, 2244, 33, 0xff84604f),
  (6852, 3414, 54, 0xffa0583c),
  (7815, 4525, 14, 0xffac7656),
  (10100, 4430, -9, 0xffd09868),
  (4720, -120, 62, 0xffd8c88c),
  (5100, 1000, 79, 0xffccae78),
  (5390, 2180, 30, 0xff9aa09c),
  (6936, 3372, 56, 0xffcfc49a),
  (7883, 4369, 12, 0xffccbc8e),
  (10100, 4180, -10, 0xffcbb286),
  (4918, -120, 70, 0xffa8846a),
  (5256, 1000, 81, 0xffa8684c),
  (5592, 2076, 23, 0xffb8563c),
  (7077, 3282, 57, 0xffb85428),
  (7970, 4180, 11, 0xffba6232),
  (10100, 4020, -9, 0xffc88c60),
  (5050, -120, 75, 0x004a8a9a),
  (5360, 1000, 82, 0x005a6a70),
  (5750, 2000, 18, 0x009a7068),
  (7350, 3100, 58, 0x00c04e26),
  (8100, 3900, 10, 0x00bc5630),
  (10100, 3860, -8, 0x00c07054),
]);

/// The lines from the top left corner that run over the scallops and end at
/// the right. The first and the last row are clear.
const _inner = _Sheet(9, [
  (-127, 854, 3, 0x001fa19a),
  (622, 1290, 72, 0x00128089),
  (1243, 2166, 8, 0x00efd08a),
  (2095, 1974, 22, 0x00c1c29c),
  (2837, 2528, 14, 0x00d68a70),
  (3648, 3434, 16, 0x00669cab),
  (5870, 4935, 9, 0x007a628b),
  (7463, 5997, 28, 0x00625e86),
  (10130, 5766, -12, 0x00c7484e),
  (-125, 825, 3, 0xff019e9e),
  (650, 1281, 72, 0xff007588),
  (1250, 2138, 8, 0xfff7d48b),
  (2112, 1950, 22, 0xffcdc298),
  (2844, 2500, 14, 0xffd38269),
  (3656, 3406, 16, 0xff5a96ab),
  (5875, 4906, 9, 0xff866084),
  (7469, 5969, 28, 0xff615e85),
  (10125, 5738, -12, 0xffc7484f),
  (-125, 710, 8, 0xffffc084),
  (770, 1180, 66, 0xffffdd98),
  (1318, 2067, 9, 0xffe8cf92),
  (2143, 1878, 20, 0xff5fc0bd),
  (2870, 2466, 9, 0xfff9c7a1),
  (3764, 3278, 29, 0xffcec8a0),
  (5924, 4857, 13, 0xff146ebe),
  (7478, 5946, 28, 0xff63628b),
  (10125, 5728, -12, 0xffcb4748),
  (-125, 550, 15, 0xffb0664f),
  (880, 1090, 59, 0xffc88064),
  (1358, 2024, 10, 0xffa8a890),
  (2158, 1842, 18, 0xff7cc7bf),
  (2921, 2398, 6, 0xff6eb5ae),
  (3816, 3217, 35, 0xff56c4c5),
  (5957, 4825, 18, 0xff7984b2),
  (7489, 5918, 28, 0xff7f5580),
  (10125, 5723, -12, 0xffcc4747),
  (-125, 380, 27, 0xfff0b492),
  (1050, 940, 61, 0xfff2c49c),
  (1429, 1949, 14, 0xfff2d49a),
  (2219, 1697, 14, 0xffddb98e),
  (3022, 2265, 18, 0xffaeb6b1),
  (3935, 3075, 53, 0xff92ceca),
  (6019, 4762, 33, 0xff616c9c),
  (7502, 5886, 28, 0xff7c5c8a),
  (10125, 5698, -12, 0xffd44642),
  (-125, 160, 19, 0xff3f6490),
  (1150, 860, 65, 0xff7d7a96),
  (1493, 1882, 18, 0xff8b9ca6),
  (2283, 1573, 16, 0xffa9827e),
  (3044, 2236, 21, 0xff61b4b1),
  (3964, 3041, 55, 0xff53b6c2),
  (6038, 4744, 37, 0xff466ba9),
  (7509, 5868, 28, 0xff8e6274),
  (10125, 5684, -12, 0xffd5473f),
  (80, -180, 24, 0xffb8604e),
  (1290, 750, 64, 0xffe86a48),
  (1581, 1776, 62, 0xffffc488),
  (2325, 1531, 23, 0xffc8827b),
  (3082, 2188, 24, 0xffdbc9ae),
  (3993, 3006, 56, 0xff7ed9d7),
  (6078, 4703, 42, 0xff8c667e),
  (7514, 5854, 28, 0xff8b586e),
  (10125, 5669, -12, 0xffd7483d),
  (1238, -125, 34, 0xffcd3a15),
  (1434, 688, 66, 0xffd3551e),
  (2200, 1320, 42, 0xffd73f3c),
  (2480, 1490, 42, 0xffe39c77),
  (3255, 1958, 36, 0xffe4c897),
  (4095, 2884, 57, 0xffeebe9a),
  (6160, 4623, 43, 0xff6f7fb1),
  (7533, 5809, 28, 0xff955e6d),
  (10125, 5640, -12, 0xffdb4835),
  (2000, -125, 64, 0x008b295a),
  (2125, 375, 60, 0x00912959),
  (2300, 1160, 42, 0x00c83848),
  (2620, 1400, 42, 0x00a69b9c),
  (3289, 1914, 36, 0x00c3cfa9),
  (4129, 2844, 57, 0x00c5d2ba),
  (6200, 4581, 44, 0x004c75b3),
  (7544, 5781, 28, 0x008b5771),
  (10125, 5625, -12, 0x00db4a33),
]);

/// The cyan pool and the black ink at the top. The first row is clear, just
/// outside the rim.
const _ink = _Sheet(7, [
  (5050, -130, 82, 0x00319ea0),
  (5445, 1845, 52, 0x00c5f3c5),
  (6360, 2090, -5, 0x00d9c9a8),
  (7148, 1438, -42, 0x006a4a44),
  (8350, 1075, 0, 0x000a0612),
  (9115, 920, -95, 0x00080616),
  (8220, -140, -135, 0x00080616),
  (5110, -130, 82, 0xff319ea0),
  (5480, 1820, 52, 0xffc5f3c5),
  (6360, 2060, -5, 0xffd9c9a8),
  (7130, 1420, -42, 0xff6a4a44),
  (8350, 1050, 0, 0xff0a0612),
  (9090, 920, -95, 0xff080616),
  (8200, -130, -135, 0xff080616),
  (5280, -130, 82, 0xff0a90cc),
  (5610, 1710, 48, 0xff0b9ad8),
  (6380, 1930, -20, 0xff3a3038),
  (7100, 1240, -32, 0xff0c0810),
  (8100, 840, -8, 0xff080614),
  (8750, 660, -110, 0xff0a0818),
  (8000, -130, -125, 0xff0a0818),
  (5700, -130, 128, 0xff0a8ccc),
  (6000, 1340, 20, 0xff3a62a8),
  (6550, 1460, -20, 0xff3c5a74),
  (7140, 1090, -25, 0xffc4a88c),
  (7950, 700, -15, 0xff27445c),
  (8300, 420, -120, 0xff1c2c44),
  (7830, -130, -125, 0xff5a5a5c),
  (6200, -130, 0, 0xff1f6e98),
  (6500, -130, 0, 0xff245874),
  (6760, -130, 0, 0xff2f5a70),
  (7100, -130, 0, 0xff7a7468),
  (7440, -130, 0, 0xfffdcb95),
  (7580, -130, 0, 0xfffdcf94),
  (7700, -130, 0, 0xffe9b98a),
]);

final GalleryEntry petrolEntry = stillLayers(
  'Petrol',
  'Eight stacked meshes whose rows follow the flow of the paint, with handles '
      'that squeeze most blends into thin edges.',
  (k) {
    // How far the blend between two rows is squeezed. Below zero it is
    // stretched.
    final crisp = lerpD(-0.5, 1, k[0]);
    // The turn in the middle of the picture, in radians.
    final turn = (k[1] - 0.5) * 0.7;

    // Turns the paint around the middle of the picture. The turn dies out
    // towards the edges, so the picture stays covered.
    Offset warp(Offset p) {
      const middle = Offset(0.5, 0.5);
      final d = p - middle;
      final a = turn * smooth(1 - d.distance / 0.5);
      return middle + Offset.fromDirection(d.direction + a, d.distance);
    }

    return [
      _base.mesh(warp, crisp: crisp * 0.7, bg: _ground),
      _left.mesh(warp, crisp: crisp * 0.8),
      _lower.mesh(warp, crisp: crisp * 0.65),
      _flames.mesh(warp, crisp: crisp * 0.8),
      _shore.mesh(warp, crisp: crisp),
      _outer.mesh(warp, crisp: crisp * 0.85),
      _inner.mesh(warp, crisp: crisp),
      _ink.mesh(warp, crisp: crisp),
    ];
  },
  knobs: const [
    Knob('Crisp', 0.93),
    Knob('Swirl', 0.5),
  ],
);
