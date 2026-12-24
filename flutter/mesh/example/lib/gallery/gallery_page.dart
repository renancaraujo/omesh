import 'dart:async';
import 'dart:math' as math;

import 'package:example/gallery/catalog.dart';
import 'package:example/gallery/entry.dart';
import 'package:example/gallery/expanded.dart';
import 'package:example/gallery/gist_meshes.dart';
import 'package:example/gallery/grains.dart';
import 'package:example/gallery/mesh_thumb.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const _white = Color(0xffffffff);
const _dimText = Color(0xb3ffffff);
const _hairline = Color(0x1fffffff);

class GalleryPage extends StatefulWidget {
  const GalleryPage({super.key});

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  static const _gridTop = 20.0;
  static const _gap = 14.0;
  static const _rowGap = 8.0;

  Mode? filter;

  final GlobalKey<State<StatefulWidget>> _view = GlobalKey();
  final GlobalKey<State<StatefulWidget>> _grid = GlobalKey();

  /// The entries in the grid, and how the grid is laid out: its columns, the
  /// side of a tile, and the room to the left of the first column.
  List<GalleryEntry> _entries = const [];
  int _columns = 2;
  double _tile = 0;
  double _left = 0;

  /// The room the page has, and the entry that is open over it, if any.
  Size _room = Size.zero;
  GalleryEntry? _showing;

  /// How far the grid is scrolled.
  ScrollPosition? get _position {
    final grid = _grid.currentContext;
    return grid == null ? null : Scrollable.maybeOf(grid)?.position;
  }

  /// How far down the scroll view the row of the tile at [index] starts.
  double _rowTop(int index) {
    final grid = _grid.currentContext?.findRenderObject();
    final before =
        grid is RenderSliver ? grid.constraints.precedingScrollExtent : 0.0;
    final row = _tile + GalleryTile.captionHeight + _rowGap;
    return before + _gridTop + (index ~/ _columns) * row;
  }

  /// Where the mesh of the tile of [entry] is on the screen, scrolled into
  /// view or not.
  Rect _place(GalleryEntry entry) {
    final index = math.max(0, _entries.indexOf(entry));
    final view = _view.currentContext?.findRenderObject();
    final corner = view is RenderBox && view.attached
        ? view.localToGlobal(Offset.zero)
        : Offset.zero;
    final scrolled = _position?.pixels ?? 0.0;
    return Rect.fromLTWH(
      corner.dx + _left + (index % _columns) * (_tile + _gap),
      corner.dy + _rowTop(index) - scrolled,
      _tile,
      _tile,
    );
  }

  /// Scrolls the grid until the whole tile of [entry] is in view.
  void _reveal(GalleryEntry entry) {
    final position = _position;
    if (position == null) return;
    final top = _rowTop(math.max(0, _entries.indexOf(entry)));
    final height = _tile + GalleryTile.captionHeight;
    final room = position.viewportDimension;
    if (top >= position.pixels && top + height <= position.pixels + room) {
      return;
    }
    position.jumpTo(
      (top - (room - height) / 2).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
    );
  }

  void _open(int index) {
    _showing = _entries[index];
    unawaited(
      openExpanded(
        context,
        entries: _entries,
        index: index,
        origin: _place,
        onShown: (entry) {
          _showing = entry;
          _reveal(entry);
        },
      ).whenComplete(() => _showing = null),
    );
  }

  static final GalleryEntry _hero = animated(
    'hero',
    '',
    (t, _) {
      // The aurora card from the playground, with its ridge left to wander.
      final wave = 0.04 * math.sin(t * 0.5);
      return OMeshRect.lerp(gistAuroraLow, gistAuroraHigh, 0.12 + wave);
    },
  );

  @override
  Widget build(BuildContext context) {
    final entries = filter == null
        ? galleryEntries
        : [
            for (final e in galleryEntries)
              if (e.mode == filter) e,
          ];
    _entries = entries;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Leaves room for the examples menu that floats on the left.
        final left = constraints.maxWidth >= 760 ? 164.0 : 16.0;
        const right = 20.0;
        _left = left;
        // The grid is laid out anew in a room of another size, and the tile
        // of the open entry may have left the view.
        if (_showing != null && constraints.biggest != _room) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final entry = _showing;
            if (mounted && entry != null) _reveal(entry);
          });
        }
        _room = constraints.biggest;

        return CustomScrollView(
          key: _view,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(left, 20, right, 0),
              sliver: SliverToBoxAdapter(
                child: _Hero(entry: _hero, count: galleryEntries.length),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(left, 20, right, 0),
              sliver: SliverToBoxAdapter(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterChip(
                      label: 'All',
                      count: galleryEntries.length,
                      selected: filter == null,
                      onTap: () => setState(() => filter = null),
                    ),
                    for (final mode in Mode.values)
                      _FilterChip(
                        label: mode.label,
                        count:
                            galleryEntries.where((e) => e.mode == mode).length,
                        selected: filter == mode,
                        onTap: () => setState(() => filter = mode),
                      ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              key: _grid,
              padding: EdgeInsets.fromLTRB(left, _gridTop, right, 48),
              sliver: SliverLayoutBuilder(
                builder: (context, sliver) {
                  final width = sliver.crossAxisExtent;
                  final columns = math.max(2, (width / 220).floor());
                  final tile = (width - _gap * (columns - 1)) / columns;
                  _columns = columns;
                  _tile = tile;

                  return SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: _gap,
                      mainAxisSpacing: _rowGap,
                      mainAxisExtent: tile + GalleryTile.captionHeight,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, i) => GalleryTile(
                        key: ValueKey(entries[i].name),
                        entry: entries[i],
                        onOpen: () => _open(i),
                      ),
                      childCount: entries.length,
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.entry, required this.count});

  final GalleryEntry entry;
  final int count;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: 280,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xff090f1a)),
            // Not in a CoverBox: this mesh has no aspect of its own, it is
            // stretched to whatever shape the banner takes.
            MeshStage(entry: entry),
            Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "O'MESH GALLERY",
                    style: TextStyle(
                      color: _dimText,
                      fontSize: 12,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$count mesh gradients',
                    style: const TextStyle(
                      color: _white,
                      fontSize: 38,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Some hold still, some never stop, some wait for your '
                    'pointer.\nOpen one to turn its knobs, or select its name '
                    'to copy its hash.',
                    style: TextStyle(
                      color: _dimText,
                      fontSize: 14,
                      height: 1.4,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? const Color(0xff000000) : _white;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? _white : const Color(0x14ffffff),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: _hairline),
          ),
          child: Text.rich(
            TextSpan(
              text: label,
              children: [
                TextSpan(
                  text: '  $count',
                  style: TextStyle(color: foreground.withValues(alpha: 0.55)),
                ),
              ],
            ),
            style: TextStyle(
              color: foreground,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class GalleryTile extends StatefulWidget {
  const GalleryTile({required this.entry, required this.onOpen, super.key});

  static const captionHeight = 38.0;

  final GalleryEntry entry;

  /// Called when the viewer selects the mesh.
  final VoidCallback onOpen;

  @override
  State<GalleryTile> createState() => _GalleryTileState();
}

class _GalleryTileState extends State<GalleryTile> {
  Timer? _noticeTimer;
  String? notice;

  Future<void> _copyHash() async {
    final entry = widget.entry;
    final ok = await copyHashes(entry.layers(Frame(k: entry.defaults)));
    if (!mounted) return;
    setState(() => notice = ok ? 'Hash copied' : "Couldn't copy");
    _noticeTimer?.cancel();
    _noticeTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => notice = null);
    });
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final hint = switch (entry.mode) {
      Mode.still => null,
      Mode.animated => 'animated',
      Mode.interactive => 'hover',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: widget.onOpen,
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: const Color(0xff000000),
                  borderRadius: BorderRadius.circular(16),
                ),
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _hairline),
                ),
                child: MeshThumb(entry: entry),
              ),
            ),
          ),
        ),
        SizedBox(
          height: GalleryTile.captionHeight,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _copyHash,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        notice ?? entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: notice != null ? _white : _dimText,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                    if (hint != null)
                      Text(
                        hint,
                        style: const TextStyle(
                          color: Color(0x73ffffff),
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Copies the hash of each mesh, one per line; false when the clipboard
/// refuses.
Future<bool> copyHashes(List<OMeshRect> meshes) async {
  try {
    await Clipboard.setData(
      ClipboardData(text: [for (final m in meshes) m.getHash()].join('\n')),
    );
    return true;
  } on Object {
    // Browsers can refuse clipboard access.
    return false;
  }
}

/// Lays [child] out at [aspect] in the smallest size that covers the box it
/// is given, centered, and crops what hangs over the edges: what
/// [BoxFit.cover] does, but with layout instead of a transform, so the child
/// really has the size it is drawn at.
class CoverBox extends StatelessWidget {
  const CoverBox({
    required this.aspect,
    required this.child,
    this.clip = true,
    super.key,
  }) : assert(aspect > 0, 'The aspect is width over height, above zero.');

  /// Width over height.
  final double aspect;
  final Widget child;

  /// Whether what hangs over the edges is cropped. Off while the child
  /// paints outside itself on purpose.
  final bool clip;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final box = constraints.biggest;
        // One side is the side of the box, the other at least as long.
        final size = box.height * aspect > box.width
            ? Size(box.height * aspect, box.height)
            : Size(box.width, box.width / aspect);
        // A box that already has the aspect, give or take a rounding error,
        // has nothing to crop, and paints as if this widget were not here.
        final crops =
            size.width - box.width > 0.01 || size.height - box.height > 0.01;

        return ClipRect(
          clipBehavior: crops && clip ? Clip.hardEdge : Clip.none,
          child: OverflowBox(
            minWidth: size.width,
            maxWidth: size.width,
            minHeight: size.height,
            maxHeight: size.height,
            child: child,
          ),
        );
      },
    );
  }
}

/// How a [MeshStage] renders: the knob values and everything else the
/// expanded view lets the viewer change.
class StageLook {
  const StageLook({
    this.k,
    this.speed = 1,
    this.hue = 0,
    this.saturation = 1,
    this.exposure = 0,
    this.tessellation,
    this.colorSpace,
    this.smooth,
    this.dots = false,
    this.grainOn = true,
    this.grainAmount,
    this.grainScatter,
  });

  /// The knob values; the defaults of the entry when null.
  final List<double>? k;
  final double speed;

  /// Degrees added to the hue of every color.
  final double hue;
  final double saturation;

  /// Towards white when positive, towards black when negative.
  final double exposure;
  final int? tessellation;
  final OMeshColorSpace? colorSpace;
  final bool? smooth;
  final bool dots;

  /// Whether the example is drawn with its grain.
  final bool grainOn;

  /// The amount and the scatter of the grain; those of the entry when null.
  final double? grainAmount;
  final double? grainScatter;

  /// The grain an [entry] is drawn with under this look; null for none.
  OMeshGrain? grainOf(GalleryEntry entry) {
    if (!grainOn) return null;
    final grain = entry.grain;
    if (grain == null && grainAmount == null && grainScatter == null) {
      return null;
    }
    return (grain ?? OMeshGrain.none).copyWith(
      amount: grainAmount,
      scatter: grainScatter,
    );
  }

  Color? _grade(Color? color) {
    if (color == null) return null;
    final hsl = HSLColor.fromColor(color);
    final graded = hsl
        .withHue((hsl.hue + hue) % 360)
        .withSaturation((hsl.saturation * saturation).clamp(0.0, 1.0))
        .toColor();
    final target = exposure >= 0 ? _white : const Color(0xff000000);
    return Color.lerp(
      graded,
      target.withValues(alpha: color.a),
      exposure.abs() * 0.8,
    );
  }

  /// Applies the color and rendering settings to a mesh.
  OMeshRect finish(OMeshRect mesh) {
    var result = mesh;
    if (hue != 0 || saturation != 1 || exposure != 0) {
      result = result.copyWith(
        colors: [for (final c in result.colors) _grade(c)],
        backgroundColor: _grade(result.backgroundColor),
        fallbackColor: _grade(result.fallbackColor),
      );
    }
    if (colorSpace != null || smooth != null) {
      result = result.copyWith(colorSpace: colorSpace, smoothColors: smooth);
    }
    return result;
  }
}

/// How a [MeshStage] with more than one mesh pulls them apart: every mesh on
/// a sheet of its own, the sheets piled up and seen from above.
class LayerView {
  const LayerView({
    required this.spread,
    this.turn = restTurn,
    this.pitch = restPitch,
    this.room,
    this.radius = 24,
  });

  static const restTurn = -0.35;
  static const restPitch = -0.95;

  /// From 0, the meshes flat on each other as usual, to 1, fully apart.
  final double spread;

  /// How far the pile is turned about its own axis, in radians.
  final double turn;

  /// How far it leans back, in radians: 0 faces the viewer, a quarter turn
  /// below zero lies flat.
  final double pitch;

  /// Where the pile may be, in the coordinates of the stage; the stage
  /// itself when null. The pile is scaled down to fit.
  final Rect? room;

  /// The corner radius of each sheet.
  final double radius;
}

/// Paints an [entry] the one way it is meant to behave.
class MeshStage extends StatefulWidget {
  const MeshStage({
    required this.entry,
    this.look = const StageLook(),
    this.layerView,
    this.frame,
    this.start = 0,
    super.key,
  });

  final GalleryEntry entry;
  final StageLook look;

  /// Set to show the meshes of the entry apart; see [LayerView].
  final LayerView? layerView;

  /// A fixed moment to paint instead of the live one.
  final Frame? frame;

  /// The animation time the live picture starts at, in seconds.
  final double start;

  @override
  State<MeshStage> createState() => _MeshStageState();
}

class _MeshStageState extends State<MeshStage>
    with SingleTickerProviderStateMixin {
  Ticker? _ticker;
  Duration _last = Duration.zero;

  /// Animation time, which runs at the speed the look asks for.
  late double seconds = widget.start;

  /// The pointer position, normalized to the size of the picture.
  Offset? pointer;
  bool hovering = false;

  @override
  void initState() {
    super.initState();
    if (widget.entry.mode == Mode.animated && widget.frame == null) {
      _ticker = createTicker((elapsed) {
        final dt = (elapsed - _last).inMicroseconds / 1e6;
        _last = elapsed;
        setState(() => seconds += dt * widget.look.speed);
      });
      _ticker!.start();
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(MeshStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Nothing points at a pile of sheets.
    if ((widget.layerView?.spread ?? 0) > 0) pointer = null;
  }

  /// The [meshes] on a sheet each, piled up, leaning back and turned, and
  /// scaled to fit the room the view gives them.
  Widget _pile(
    List<OMeshRect> meshes,
    Widget Function(OMeshRect) paint,
    LayerView view,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final e = view.spread;
        final n = meshes.length;
        final center = size.center(Offset.zero);
        final lean = Matrix4.identity()
          ..setEntry(3, 2, 1 / (3 * size.longestSide))
          ..rotateX(view.pitch * e)
          ..rotateZ(view.turn * e);
        // The first mesh is the lowest sheet, the furthest from the viewer.
        List<Matrix4> pile(double gap) => [
              for (var i = 0; i < n; i++)
                lean.clone()
                  ..translateByDouble(
                    -center.dx,
                    -center.dy,
                    ((n - 1) / 2 - i) * gap,
                    1,
                  ),
            ];
        // Where a pile ends up on screen, around the point it turns on.
        Rect extent(List<Matrix4> sheets) {
          Rect? bounds;
          for (final sheet in sheets) {
            for (final corner in [
              Offset.zero,
              Offset(size.width, 0),
              Offset(0, size.height),
              Offset(size.width, size.height),
            ]) {
              final at = MatrixUtils.transformPoint(sheet, corner);
              final point = Rect.fromLTWH(at.dx, at.dy, 0, 0);
              bounds = bounds?.expandToInclude(point) ?? point;
            }
          }
          return bounds!;
        }

        // Room for the line under each sheet.
        final room = (view.room ?? (Offset.zero & size)).deflate(14 * e);
        double fit(Rect bounds) => math
            .min(
              1,
              math.min(room.width / bounds.width, room.height / bounds.height),
            )
            .toDouble();

        // The sheets are at least this far apart, and further where that
        // costs the pile no size: in a tall room a wide pile has height to
        // spare.
        final each = math.min(0.6, 1.4 / (n - 1));
        final least = each * size.shortestSide * e;
        final floor = fit(extent(pile(least))) * 0.985;
        var low = 1.0;
        // A pile deeper than two sheets are wide is more depth than the
        // perspective shows well.
        var high = (2 / (each * (n - 1))).clamp(1.0, 2.4);
        if (fit(extent(pile(least * high))) >= floor) {
          low = high;
        } else {
          for (var step = 0; step < 10; step++) {
            final middle = (low + high) / 2;
            if (fit(extent(pile(least * middle))) >= floor) {
              low = middle;
            } else {
              high = middle;
            }
          }
        }
        final sheets = pile(least * low);
        final bounds = extent(sheets);
        final scale = fit(bounds);
        final target = Offset.lerp(center, room.center, e)!;
        final place = Matrix4.identity()
          ..translateByDouble(target.dx, target.dy, 0, 1)
          ..scaleByDouble(scale, scale, 1, 1)
          ..translateByDouble(-bounds.center.dx, -bounds.center.dy, 0, 1);

        final radius = BorderRadius.circular(view.radius);
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            for (final (i, mesh) in meshes.indexed)
              Transform(
                transform: place.multiplied(sheets[i]),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    // The lowest sheet is on the black every example is on;
                    // the others are glass.
                    color: i == 0
                        ? const Color(0xff000000)
                        : _white.withValues(alpha: 0.035 * e),
                    borderRadius: radius,
                    boxShadow: [
                      BoxShadow(
                        color: Color.fromRGBO(0, 0, 0, 0.5 * e),
                        blurRadius: 36,
                        blurStyle: BlurStyle.outer,
                      ),
                    ],
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    clipBehavior: Clip.none,
                    children: [
                      ClipRRect(borderRadius: radius, child: paint(mesh)),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          border: Border.all(
                            color: _white.withValues(alpha: 0.12 + 0.2 * e),
                            width: 1 / scale,
                          ),
                        ),
                      ),
                      Positioned(
                        left: view.radius * 0.5,
                        top: size.height + 7 / scale,
                        child: Opacity(
                          opacity: e.clamp(0.0, 1.0),
                          child: Text(
                            '${i + 1}  ·  ${mesh.width}×${mesh.height}',
                            style: TextStyle(
                              color: const Color(0xd9ffffff),
                              fontSize: 11.5 / scale,
                              fontWeight: FontWeight.w500,
                              // Legible where it lands on a lower sheet.
                              shadows: [
                                Shadow(
                                  color: const Color(0xb3000000),
                                  blurRadius: 5 / scale,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// Takes [at] as the place of the pointer, while the stage is on screen.
  void _point(Offset? at) {
    if (mounted) setState(() => pointer = at);
  }

  List<OMeshRect> _meshes() {
    final entry = widget.entry;
    final look = widget.look;
    final k = look.k ?? entry.defaults;
    final frame = widget.frame;
    final meshes = entry.layers(
      frame != null
          ? Frame(t: frame.t, pointer: frame.pointer, k: k)
          : Frame(t: seconds, pointer: pointer, k: k),
    );
    return [for (final mesh in meshes) look.finish(mesh)];
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final look = widget.look;
    final debug = look.dots ? DebugMode.dots : DebugMode.none;
    final tessellation = look.tessellation ?? entry.tessellation;
    final meshes = _meshes();
    final live = entry.mode == Mode.interactive && widget.frame == null;
    final grain = look.grainOf(entry);

    Widget draw(OMeshRect mesh, OMeshGrain? grain) => live
        ? AnimatedOMeshGradient(
            duration: entry.duration,
            curve: entry.curve,
            mesh: mesh,
            tessellation: tessellation,
            debugMode: debug,
            grain: grain,
          )
        : OMeshGradient(
            mesh: mesh,
            tessellation: tessellation,
            debugMode: debug,
            grain: grain,
          );

    // The scatter follows the size of the picture, so a tile and the
    // expanded view show the same edges.
    Widget paint(OMeshRect mesh) => LayoutBuilder(
          builder: (context, constraints) => draw(
            mesh,
            grain?.copyWith(
              scatter: grain.scatter *
                  constraints.biggest.longestSide /
                  grainPictureSide,
            ),
          ),
        );

    final view = widget.layerView;
    if (view != null && view.spread > 0 && meshes.length > 1) {
      return _pile(meshes, paint, view);
    }

    final picture = meshes.length == 1
        ? paint(meshes.single)
        : Stack(
            fit: StackFit.expand,
            children: [for (final mesh in meshes) paint(mesh)],
          );
    if (!live) return picture;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        Offset at(Offset local) => Offset(
              (local.dx / size.width).clamp(0.0, 1.0),
              (local.dy / size.height).clamp(0.0, 1.0),
            );

        return MouseRegion(
          onEnter: (_) => hovering = true,
          onExit: (_) {
            hovering = false;
            _point(null);
          },
          child: Listener(
            onPointerHover: (e) => _point(at(e.localPosition)),
            onPointerDown: (e) => _point(at(e.localPosition)),
            onPointerMove: (e) => _point(at(e.localPosition)),
            onPointerUp: (_) {
              // A lifted finger leaves; a released mouse button is still there.
              if (!hovering) _point(null);
            },
            onPointerCancel: (_) => _point(null),
            child: picture,
          ),
        );
      },
    );
  }
}
