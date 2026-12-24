import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mesh/mesh.dart';

/// The colors of the card.
class RecapPalette {
  const RecapPalette({required this.text, required this.ramp});

  /// The colors between [a] and [b].
  RecapPalette.lerp(RecapPalette a, RecapPalette b, double t)
      : text = Color.lerp(a.text, b.text, t)!,
        ramp = [
          for (var i = 0; i < a.ramp.length; i++)
            Color.lerp(a.ramp[i], b.ramp[i], t)!,
        ];

  /// The color of everything written on the card.
  final Color text;

  /// The colors of the art, from the faintest to the hottest.
  final List<Color> ramp;

  static const lilac = RecapPalette(
    text: Color(0xFF968EF1),
    ramp: [
      Color(0xFF2B234B),
      Color(0xFF5138C7),
      Color(0xFF6A82DF),
      Color(0xFF6BA584),
      Color(0xFF568320),
      Color(0xFF6F9B41),
      Color(0xFFBDEFE8),
      Color(0xFFE3C976),
    ],
  );

  static const coral = RecapPalette(
    text: Color(0xFFEB7D81),
    ramp: [
      Color(0xFF4F262A),
      Color(0xFFA03936),
      Color(0xFFB76038),
      Color(0xFF849B3D),
      Color(0xFF3AD457),
      Color(0xFF2EAF9B),
      Color(0xFF4891EE),
      Color(0xFFA9FFFA),
    ],
  );

  static const lime = RecapPalette(
    text: Color(0xFFC9F56C),
    ramp: [
      Color(0xFF2C4423),
      Color(0xFF4E792A),
      Color(0xFF856A3D),
      Color(0xFFC34D5F),
      Color(0xFFA85597),
      Color(0xFF7E69F0),
      Color(0xFFA1BCF8),
      Color(0xFFB5E4FB),
    ],
  );

  static const List<RecapPalette> all = [lilac, coral, lime];
}

/// The color behind the art and the text.
const _ground = Color(0xFF1C1C1C);

/// The intensity at which each color of a ramp shows. The ground shows at 0.
const _stops = [0.1, 0.24, 0.38, 0.48, 0.58, 0.72, 0.88, 1.0];

/// The color of the art at [intensity], which runs from 0, the ground, to 1,
/// the last color of [ramp].
Color _rampColor(List<Color> ramp, double intensity) {
  var stop = 0;
  while (stop < _stops.length - 1 && intensity > _stops[stop]) {
    stop++;
  }
  final from = stop == 0 ? 0.0 : _stops[stop - 1];
  return Color.lerp(
    stop == 0 ? _ground : ramp[stop - 1],
    ramp[stop],
    ((intensity - from) / (_stops[stop] - from)).clamp(0, 1),
  )!;
}

/// 0 below [from], 1 above [to], and a soft step between them.
double _step(double from, double to, double value) {
  final t = ((value - from) / (to - from)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// A point of the art is an [Offset]: how far right of the middle of the
/// card it is, in widths of the card, and how far from the middle towards
/// the top or the bottom, in heights of the card.
///
/// The arcs are ripples that travel from the middle of the card to its top
/// and to its bottom. A ripple is at its level in the middle of the card and
/// bends down at the sides, by this much for each width, squared.
const _curve = 0.5;

/// The level at which the ripples start.
const _birth = 0.28;

/// The level at which the ripples end, past the top and the bottom of the
/// card.
const _end = 0.56;

/// The distance between two ripples, in levels.
const _pitch = 0.07;

/// How far the blur of the art spreads, in levels.
const _blur = 0.007;

/// The intensity of the art in the middle of the card at [level].
///
/// [turn] runs from 0 to 1 while each ripple takes the place of the next one
/// out.
double _arcs(double level, double turn) {
  final wave = 0.5 + 0.5 * math.cos(2 * math.pi * (level / _pitch - turn));
  // The arcs fade in as they start and out as they end, and their crests get
  // hotter as they travel.
  final strength =
      _step(_birth, _birth + 0.07, level) * (1 - _step(0.5, _end, level));
  final heat = _step(_birth, 0.5, level);
  return strength * (0.3 + 0.7 * wave * (0.8 + 0.2 * heat));
}

/// The blurred color of the art in the middle of the card at [level].
Color _blurred(List<Color> ramp, double level, double turn) {
  const weights = [1, 4, 6, 4, 1];
  var red = 0.0;
  var green = 0.0;
  var blue = 0.0;
  for (var i = 0; i < weights.length; i++) {
    final color = _rampColor(ramp, _arcs(level + (i - 2) * _blur, turn));
    red += weights[i] * color.r / 16;
    green += weights[i] * color.g / 16;
    blue += weights[i] * color.b / 16;
  }
  return Color.from(alpha: 1, red: red, green: green, blue: blue);
}

/// Where the rows of the mesh are on each ripple, in pitches from its crest:
/// in the trough before it, on the crest and on two rings on each side of
/// the crest.
const _rings = [-0.5, -0.28, -0.125, 0.0, 0.125, 0.28];

/// The rows of the mesh, from the middle of the card out to the level
/// [last]: the level of each row in the middle of the card, and the level at
/// which it ends on both sides.
///
/// The rows travel with the ripples. The rows on the crest of a ripple and
/// on the rings around it all end where the crest ends, which gives each arc
/// its two tips.
List<({double level, double tips})> _rows(double turn, double last) {
  final rows = [(level: _birth, tips: _birth)];
  for (var ripple = (_birth / _pitch - turn).floor();; ripple++) {
    // The crest of a ripple is a whole number of pitches, plus [turn], from
    // level 0.
    final crest = _pitch * (ripple + turn);
    for (final ring in _rings) {
      final level = crest + _pitch * ring;
      if (level >= last) return rows..add((level: last, tips: last));
      if (level > _birth) {
        rows.add((level: level, tips: ring == _rings.first ? level : crest));
      }
    }
  }
}

/// The art of half of the card: arcs that ripple from the middle of the card
/// to its top, or to its bottom. The mesh covers the arcs and no more.
OMeshRect recapArcs(List<Color> ramp, double turn, {required bool top}) {
  // The place in the mesh of a point of the art.
  OVertex vertex(Offset point) =>
      (0.5 + point.dx, top ? 1 - 2 * point.dy : 2 * point.dy).v;

  // Each row has a vertex in the middle of the card and one at each of its
  // tips. The ripples of the bottom half leave the card through its bottom
  // edge.
  final rows = [
    for (final (:level, :tips) in _rows(turn, top ? _end : 0.5))
      (
        middle: Offset(0, level),
        // The arcs get wider as they travel. In the top half of the card the
        // tips bend towards the middle of the card, and in the bottom half
        // away from it.
        tip: Offset(
          2 * (tips - 0.2),
          tips + (top ? -_curve : _curve) * 4 * (tips - 0.2) * (tips - 0.2),
        ),
      ),
  ];
  if (top) rows.setAll(0, rows.reversed.toList());

  final vertices = <OVertex>[];
  final colors = <Color>[];
  for (var row = 0; row < rows.length; row++) {
    final (:middle, :tip) = rows[row];
    final before = row == 0 ? null : rows[row - 1];
    final after = row == rows.length - 1 ? null : rows[row + 1];

    // A handle a third of the way from one point to another.
    OVertex? towards(Offset from, Offset? to) =>
        to == null ? null : vertex(Offset.lerp(from, to, 1 / 3)!);

    // With these handles the row is flat in the middle of the card, where it
    // keeps its color, and bends more and more on the way to its tips.
    final flat = Offset(tip.dx * 0.45, middle.dy);
    final bent = Offset(tip.dx * 0.8, middle.dy + (tip.dy - middle.dy) * 0.35);
    Offset left(Offset point) => Offset(-point.dx, point.dy);

    vertices.addAll([
      vertex(left(tip)).bezier(
        north: towards(left(tip), before == null ? null : left(before.tip)),
        south: towards(left(tip), after == null ? null : left(after.tip)),
        east: vertex(left(bent)),
      ),
      vertex(middle).bezier(
        north: towards(middle, before?.middle),
        south: towards(middle, after?.middle),
        west: vertex(left(flat)),
        east: vertex(flat),
      ),
      vertex(tip).bezier(
        north: towards(tip, before?.tip),
        south: towards(tip, after?.tip),
        west: vertex(bent),
      ),
    ]);
    // The color of the arcs in the middle of the card, and the ground at the
    // tips.
    colors.addAll([_ground, _blurred(ramp, middle.dy, turn), _ground]);
  }

  return OMeshRect(
    width: 3,
    height: rows.length,
    vertices: vertices,
    colors: colors,
  );
}

/// A mesh of the color of the ground.
final _groundMesh = OMeshRect(
  width: 2,
  height: 2,
  vertices: [(0, 0).v, (1, 0).v, (0, 1).v, (1, 1).v],
  colors: const [_ground, _ground, _ground, _ground],
);

/// The art of the card: the ground, then one mesh of arcs for its top half
/// and one for its bottom half.
class RecapArt extends StatelessWidget {
  const RecapArt({
    required this.ramp,
    required this.turn,
    this.grain,
    super.key,
  });

  final List<Color> ramp;

  /// Runs from 0 to 1 while each ripple takes the place of the next one out.
  final double turn;

  final OMeshGrain? grain;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        OMeshGradient(grain: grain, mesh: _groundMesh),
        Column(
          children: [
            for (final top in const [true, false])
              Expanded(
                child: OMeshGradient(
                  grain: grain,
                  mesh: recapArcs(ramp, turn, top: top),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// The size the card is drawn for.
const _card = Size(402, 874);

/// A story card from a year in review: arcs of color ripple from the middle
/// of a dark card to its top and to its bottom.
class RecapUsage extends StatelessWidget {
  const RecapUsage({super.key});

  static const String description = '''
A story card from a year in review: arcs of color ripple from the middle of a dark card to its top and to its bottom, hotter as they go. Scatter makes the edges between the colors sandy and grain covers the card. Tap the card to change its colors.''';

  static const String code = '''
/// The color behind the art and the text.
const _ground = Color(0xFF1C1C1C);

/// The intensity at which each color of a ramp shows. The ground shows at 0.
const _stops = [0.1, 0.24, 0.38, 0.48, 0.58, 0.72, 0.88, 1.0];

/// The color of the art at [intensity], which runs from 0, the ground, to 1,
/// the last color of [ramp].
Color _rampColor(List<Color> ramp, double intensity) {
  var stop = 0;
  while (stop < _stops.length - 1 && intensity > _stops[stop]) {
    stop++;
  }
  final from = stop == 0 ? 0.0 : _stops[stop - 1];
  return Color.lerp(
    stop == 0 ? _ground : ramp[stop - 1],
    ramp[stop],
    ((intensity - from) / (_stops[stop] - from)).clamp(0, 1),
  )!;
}

/// 0 below [from], 1 above [to], and a soft step between them.
double _step(double from, double to, double value) {
  final t = ((value - from) / (to - from)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// A point of the art is an [Offset]: how far right of the middle of the
/// card it is, in widths of the card, and how far from the middle towards
/// the top or the bottom, in heights of the card.
///
/// The arcs are ripples that travel from the middle of the card to its top
/// and to its bottom. A ripple is at its level in the middle of the card and
/// bends down at the sides, by this much for each width, squared.
const _curve = 0.5;

/// The level at which the ripples start.
const _birth = 0.28;

/// The level at which the ripples end, past the top and the bottom of the
/// card.
const _end = 0.56;

/// The distance between two ripples, in levels.
const _pitch = 0.07;

/// How far the blur of the art spreads, in levels.
const _blur = 0.007;

/// The intensity of the art in the middle of the card at [level].
///
/// [turn] runs from 0 to 1 while each ripple takes the place of the next one
/// out.
double _arcs(double level, double turn) {
  final wave = 0.5 + 0.5 * math.cos(2 * math.pi * (level / _pitch - turn));
  // The arcs fade in as they start and out as they end, and their crests get
  // hotter as they travel.
  final strength =
      _step(_birth, _birth + 0.07, level) * (1 - _step(0.5, _end, level));
  final heat = _step(_birth, 0.5, level);
  return strength * (0.3 + 0.7 * wave * (0.8 + 0.2 * heat));
}

/// The blurred color of the art in the middle of the card at [level].
Color _blurred(List<Color> ramp, double level, double turn) {
  const weights = [1, 4, 6, 4, 1];
  var red = 0.0;
  var green = 0.0;
  var blue = 0.0;
  for (var i = 0; i < weights.length; i++) {
    final color = _rampColor(ramp, _arcs(level + (i - 2) * _blur, turn));
    red += weights[i] * color.r / 16;
    green += weights[i] * color.g / 16;
    blue += weights[i] * color.b / 16;
  }
  return Color.from(alpha: 1, red: red, green: green, blue: blue);
}

/// Where the rows of the mesh are on each ripple, in pitches from its crest:
/// in the trough before it, on the crest and on two rings on each side of
/// the crest.
const _rings = [-0.5, -0.28, -0.125, 0.0, 0.125, 0.28];

/// The rows of the mesh, from the middle of the card out to the level
/// [last]: the level of each row in the middle of the card, and the level at
/// which it ends on both sides.
///
/// The rows travel with the ripples. The rows on the crest of a ripple and
/// on the rings around it all end where the crest ends, which gives each arc
/// its two tips.
List<({double level, double tips})> _rows(double turn, double last) {
  final rows = [(level: _birth, tips: _birth)];
  for (var ripple = (_birth / _pitch - turn).floor();; ripple++) {
    // The crest of a ripple is a whole number of pitches, plus [turn], from
    // level 0.
    final crest = _pitch * (ripple + turn);
    for (final ring in _rings) {
      final level = crest + _pitch * ring;
      if (level >= last) return rows..add((level: last, tips: last));
      if (level > _birth) {
        rows.add((level: level, tips: ring == _rings.first ? level : crest));
      }
    }
  }
}

/// The art of half of the card: arcs that ripple from the middle of the card
/// to its top, or to its bottom. The mesh covers the arcs and no more.
OMeshRect recapArcs(List<Color> ramp, double turn, {required bool top}) {
  // The place in the mesh of a point of the art.
  OVertex vertex(Offset point) =>
      (0.5 + point.dx, top ? 1 - 2 * point.dy : 2 * point.dy).v;

  // Each row has a vertex in the middle of the card and one at each of its
  // tips. The ripples of the bottom half leave the card through its bottom
  // edge.
  final rows = [
    for (final (:level, :tips) in _rows(turn, top ? _end : 0.5))
      (
        middle: Offset(0, level),
        // The arcs get wider as they travel. In the top half of the card the
        // tips bend towards the middle of the card, and in the bottom half
        // away from it.
        tip: Offset(
          2 * (tips - 0.2),
          tips + (top ? -_curve : _curve) * 4 * (tips - 0.2) * (tips - 0.2),
        ),
      ),
  ];
  if (top) rows.setAll(0, rows.reversed.toList());

  final vertices = <OVertex>[];
  final colors = <Color>[];
  for (var row = 0; row < rows.length; row++) {
    final (:middle, :tip) = rows[row];
    final before = row == 0 ? null : rows[row - 1];
    final after = row == rows.length - 1 ? null : rows[row + 1];

    // A handle a third of the way from one point to another.
    OVertex? towards(Offset from, Offset? to) =>
        to == null ? null : vertex(Offset.lerp(from, to, 1 / 3)!);

    // With these handles the row is flat in the middle of the card, where it
    // keeps its color, and bends more and more on the way to its tips.
    final flat = Offset(tip.dx * 0.45, middle.dy);
    final bent = Offset(tip.dx * 0.8, middle.dy + (tip.dy - middle.dy) * 0.35);
    Offset left(Offset point) => Offset(-point.dx, point.dy);

    vertices.addAll([
      vertex(left(tip)).bezier(
        north: towards(left(tip), before == null ? null : left(before.tip)),
        south: towards(left(tip), after == null ? null : left(after.tip)),
        east: vertex(left(bent)),
      ),
      vertex(middle).bezier(
        north: towards(middle, before?.middle),
        south: towards(middle, after?.middle),
        west: vertex(left(flat)),
        east: vertex(flat),
      ),
      vertex(tip).bezier(
        north: towards(tip, before?.tip),
        south: towards(tip, after?.tip),
        west: vertex(bent),
      ),
    ]);
    // The color of the arcs in the middle of the card, and the ground at the
    // tips.
    colors.addAll([_ground, _blurred(ramp, middle.dy, turn), _ground]);
  }

  return OMeshRect(
    width: 3,
    height: rows.length,
    vertices: vertices,
    colors: colors,
  );
}

/// A mesh of the color of the ground.
final _groundMesh = OMeshRect(
  width: 2,
  height: 2,
  vertices: [(0, 0).v, (1, 0).v, (0, 1).v, (1, 1).v],
  colors: const [_ground, _ground, _ground, _ground],
);

/// The art of the card: the ground, then one mesh of arcs for its top half
/// and one for its bottom half.
class RecapArt extends StatelessWidget {
  const RecapArt({
    required this.ramp,
    required this.turn,
    this.grain,
    super.key,
  });

  final List<Color> ramp;

  /// Runs from 0 to 1 while each ripple takes the place of the next one out.
  final double turn;

  final OMeshGrain? grain;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        OMeshGradient(grain: grain, mesh: _groundMesh),
        Column(
          children: [
            for (final top in const [true, false])
              Expanded(
                child: OMeshGradient(
                  grain: grain,
                  mesh: recapArcs(ramp, turn, top: top),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
''';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 640,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: AspectRatio(
            aspectRatio: _card.aspectRatio,
            child: const RecapCard(),
          ),
        ),
      ),
    );
  }
}

class RecapCard extends StatefulWidget {
  const RecapCard({super.key});

  @override
  State<RecapCard> createState() => _RecapCardState();
}

class _RecapCardState extends State<RecapCard> with TickerProviderStateMixin {
  /// Moves the ripples by one ripple each time it runs.
  late final AnimationController flow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5400),
  )..repeat();

  /// Runs once each time the colors change.
  late final AnimationController change = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 330),
    value: 1,
  );

  RecapPalette from = RecapPalette.all.first;
  int next = 0;

  RecapPalette get palette => RecapPalette.lerp(
        from,
        RecapPalette.all[next],
        Curves.easeInOut.transform(change.value),
      );

  void changeColors() {
    from = palette;
    next = (next + 1) % RecapPalette.all.length;
    change.forward(from: 0);
  }

  @override
  void dispose() {
    flow.dispose();
    change.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: changeColors,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // The card is drawn for a phone and scaled from there.
          final scale = constraints.maxWidth / _card.width;
          return ClipRRect(
            borderRadius: BorderRadius.all(Radius.circular(40 * scale)),
            child: AnimatedBuilder(
              animation: Listenable.merge([flow, change]),
              builder: (context, _) {
                final palette = this.palette;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    RecapArt(
                      ramp: palette.ramp,
                      turn: flow.value,
                      grain: OMeshGrain(
                        scatter: 6 * scale,
                        // A new pattern of grain 12 times a second.
                        seed: (flow.value * 5.4 * 12).floor(),
                      ),
                    ),
                    Positioned(
                      top: 322 * scale,
                      left: 0,
                      right: 0,
                      child: Column(
                        children: [
                          Text(
                            'Your year, in colors',
                            style: TextStyle(
                              color: palette.text,
                              fontSize: 20 * scale,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            '${palette.ramp.length}',
                            style: TextStyle(
                              color: palette.text,
                              fontSize: 230 * scale,
                              height: 1.1,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}
