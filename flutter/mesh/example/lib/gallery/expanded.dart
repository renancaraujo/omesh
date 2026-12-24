import 'dart:async';
import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/fullscreen.dart';
import 'package:example/gallery/gallery_page.dart';
import 'package:example/gallery/grains.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const _white = Color(0xffffffff);
const _dimText = Color(0xb3ffffff);
const _faintText = Color(0x73ffffff);
const _hairline = Color(0x1fffffff);
const _panel = Color(0xff101013);
const _track = Color(0x14ffffff);
const _fill = Color(0x2bffffff);
const _glass = Color(0xd9101013);
const _settle = Duration(milliseconds: 320);

/// Grows the mesh of the entry at [index] in [entries] out of the rectangle
/// of its tile and lays its knobs next to it. From there the viewer steps to
/// the other [entries]. [origin] gives the rectangle of the tile of an entry
/// each time it is asked, and [onShown] hears of each entry stepped to. The
/// future completes once the view has closed and is gone from the screen.
Future<void> openExpanded(
  BuildContext context, {
  required List<GalleryEntry> entries,
  required int index,
  required Rect Function(GalleryEntry entry) origin,
  required void Function(GalleryEntry entry) onShown,
}) {
  final style = DefaultTextStyle.of(context).style;
  final route = PageRouteBuilder<void>(
    opaque: false,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: const Color(0xe6000000),
    transitionDuration: const Duration(milliseconds: 380),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (context, animation, _) => DefaultTextStyle(
      style: style,
      child: ExpandedMesh(
        entries: entries,
        index: index,
        origin: origin,
        onShown: onShown,
        animation: animation,
      ),
    ),
  );
  Navigator.of(context).push(route);
  return route.completed;
}

/// The largest rectangle of [aspect], width over height, that fits the square
/// of [side] with its top left at [corner], centered in that square.
Rect _fit(Offset corner, double side, double aspect) {
  final width = math.min(side, side * aspect);
  final height = math.min(side, side / aspect);
  return Rect.fromLTWH(
    corner.dx + (side - width) / 2,
    corner.dy + (side - height) / 2,
    width,
    height,
  );
}

/// The largest rectangle of [aspect], width over height, that fits [size],
/// centered in it.
Rect _contain(Size size, double aspect) {
  final width = math.min(size.width, size.height * aspect);
  final height = width / aspect;
  return Rect.fromLTWH(
    (size.width - width) / 2,
    (size.height - height) / 2,
    width,
    height,
  );
}

/// An aspect as a ratio of small whole numbers, like 9:16.
String _ratio(double aspect) {
  for (var d = 1; d <= 32; d++) {
    final n = aspect * d;
    if ((n - n.roundToDouble()).abs() < 1e-6) return '${n.round()}:$d';
  }
  return '${aspect.toStringAsFixed(2)}:1';
}

class ExpandedMesh extends StatefulWidget {
  const ExpandedMesh({
    required this.entries,
    required this.index,
    required this.origin,
    required this.onShown,
    required this.animation,
    super.key,
  });

  /// The entries the viewer steps through, and the one shown first.
  final List<GalleryEntry> entries;
  final int index;

  /// Where the tile of an entry is now, on the screen.
  final Rect Function(GalleryEntry entry) origin;

  /// Called with each entry the viewer steps to.
  final void Function(GalleryEntry entry) onShown;
  final Animation<double> animation;

  @override
  State<ExpandedMesh> createState() => _ExpandedMeshState();
}

/// The keys the expanded view answers to.
final Set<LogicalKeyboardKey> _once = {
  LogicalKeyboardKey.escape,
  LogicalKeyboardKey.keyF,
  LogicalKeyboardKey.arrowLeft,
  LogicalKeyboardKey.arrowRight,
};

/// How the picture is shown while it has a narrow screen to itself.
enum _Showing { fit, fill, layers }

class _ExpandedMeshState extends State<ExpandedMesh>
    with TickerProviderStateMixin {
  late List<double> k;
  double speed = 1;
  double hue = 0;
  double saturation = 1;
  double exposure = 0;
  int tessellation = 12;
  bool dots = false;
  bool grainOn = true;
  double grainAmount = 0;
  double grainScatter = 0;

  /// Null until the viewer picks one; each mesh keeps its own until then.
  OMeshColorSpace? colorSpace;
  bool? smooth;

  /// On a narrow screen the picture has the whole screen until the knobs are
  /// pulled up; then it sits above them.
  bool knobsUp = false;

  /// Whether the picture alone on a narrow screen is cropped to fill it or
  /// shown whole. Kept from one example to the next.
  static bool _fillScreen = true;

  /// On a wide screen, whether the picture has the whole window, and the
  /// whole display where the browser gives it, with the knobs away.
  bool full = false;

  /// Whether the knobs sit beside the picture and not under it.
  bool _wideNow = false;

  /// The buttons over the picture; a tap on the picture hides and shows them.
  bool chrome = true;

  /// Whether the meshes of the example are pulled apart into a pile, and
  /// how the viewer has turned it.
  bool layersOn = false;
  double turn = LayerView.restTurn;
  double pitch = LayerView.restPitch;

  /// The place in the list of the entry on screen.
  late int index = widget.index;

  GalleryEntry get entry => widget.entries[index];

  /// More than one mesh, so there is a pile to show.
  bool _layered = false;

  /// The aspect of the widest of the entries.
  late final double _widest =
      widget.entries.map((e) => e.aspect).reduce(math.max);

  /// The side the entry on screen came in from: 1 after a step forward, -1
  /// after a step back.
  int _from = 0;

  // Each runs from 0 to 1 as its switch goes on.
  late final _up = AnimationController(vsync: this, duration: _settle);
  late final _filled = AnimationController(
    vsync: this,
    duration: _settle,
    value: _fillScreen ? 1 : 0,
  );
  late final _apart = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );
  late final _whole = AnimationController(vsync: this, duration: _settle);
  late final _arrive = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );
  late final _moving = Listenable.merge(
    [_curve, _up, _filled, _apart, _whole, _arrive],
  );

  double _eased(AnimationController c, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(c.value);

  void _setKnobs({required bool up}) {
    if (up) _setFull(on: false);
    setState(() => knobsUp = up);
    _up.animateTo(up ? 1 : 0);
  }

  void _setFill({required bool fill}) {
    setState(() => _fillScreen = fill);
    _filled.animateTo(fill ? 1 : 0);
  }

  void _setFull({required bool on}) {
    if (full == on) return;
    setState(() {
      full = on;
      chrome = true;
    });
    _whole.animateTo(on ? 1 : 0);
    setFullscreen(on: on);
  }

  /// Gives the display back and closes.
  void _close() {
    _setFull(on: false);
    Navigator.of(context).pop();
  }

  /// Shows the entry [by] places further on; the list goes round at its
  /// ends.
  void _step(int by) {
    final count = widget.entries.length;
    if (count < 2 || widget.animation.status.isDismissed) return;
    if (widget.animation.status == AnimationStatus.reverse) return;
    _noticeTimer?.cancel();
    setState(() {
      index = (index + by) % count;
      _from = by;
      notice = null;
      layersOn = false;
      _show();
    });
    _apart.value = 0;
    _arrive.forward(from: 0);
    widget.onShown(entry);
  }

  void _setLayers({required bool on}) {
    setState(() => layersOn = on);
    _apart.animateTo(on ? 1 : 0);
  }

  void _orbit(Offset delta) => setState(() {
        turn -= delta.dx * 0.01;
        pitch = (pitch + delta.dy * 0.008).clamp(-1.36, -0.2);
      });

  Timer? _noticeTimer;
  String? notice;

  late final void Function() _stopWatching;

  late final _curve = CurvedAnimation(
    parent: widget.animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  @override
  void initState() {
    super.initState();
    _show();
    _stopWatching = onFullscreenLeft(() {
      if (mounted) _setFull(on: false);
    });
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    _stopWatching();
    if (full) setFullscreen(on: false);
    _whole.dispose();
    _arrive.dispose();
    _curve.dispose();
    _up.dispose();
    _filled.dispose();
    _apart.dispose();
    super.dispose();
  }

  /// Takes up the entry at [index] as it comes.
  void _show() {
    _layered = entry.layers(Frame(k: entry.defaults)).length > 1;
    _reset();
  }

  void _reset() {
    k = [...entry.defaults];
    speed = 1;
    hue = 0;
    saturation = 1;
    exposure = 0;
    tessellation = entry.tessellation ?? 12;
    dots = false;
    grainOn = true;
    grainAmount = entry.grain?.amount ?? 0;
    grainScatter = entry.grain?.scatter ?? 0;
    colorSpace = null;
    smooth = null;
    turn = LayerView.restTurn;
    pitch = LayerView.restPitch;
  }

  StageLook get _look => StageLook(
        k: k,
        speed: speed,
        hue: hue,
        saturation: saturation,
        exposure: exposure,
        tessellation: tessellation,
        colorSpace: colorSpace,
        smooth: smooth,
        dots: dots,
        grainOn: grainOn,
        grainAmount: grainAmount,
        grainScatter: grainScatter,
      );

  Future<void> _copy() async {
    // The hashes of the meshes on screen, with the knob and color settings.
    // A hash does not hold the grain.
    final meshes = entry.layers(Frame(k: k));
    final ok = await copyHashes([for (final m in meshes) _look.finish(m)]);
    if (!mounted) return;
    setState(() => notice = ok ? 'Hash copied' : "Couldn't copy");
    _noticeTimer?.cancel();
    _noticeTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => notice = null);
    });
  }

  List<Widget> _controls({bool narrow = false}) {
    final meshes = entry.layers(Frame(k: k));
    final first = meshes.first;
    final size = meshes.length == 1
        ? '${first.width}×${first.height} vertices'
        : '${meshes.length} meshes';
    final shape = entry.aspect == 1 ? '' : ' · ${_ratio(entry.aspect)}';

    final controls = [
      Row(
        children: [
          if (widget.entries.length > 1) ...[
            _ArrowButton(onTap: () => _step(-1)),
            const SizedBox(width: 6),
            _ArrowButton(forward: true, onTap: () => _step(1)),
          ],
          const Spacer(),
          _Chip(
            label: 'Full screen',
            onTap:
                narrow ? () => _setKnobs(up: false) : () => _setFull(on: true),
          ),
          const SizedBox(width: 8),
          _CloseButton(onTap: _close),
        ],
      ),
      const SizedBox(height: 14),
      Text(
        entry.name,
        style: const TextStyle(
          color: _white,
          fontSize: 22,
          height: 1.15,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        '${entry.mode.label} · $size$shape',
        style: const TextStyle(color: _faintText, fontSize: 12),
      ),
      const SizedBox(height: 12),
      Text(
        entry.mode == Mode.interactive
            ? '${entry.note} Move the pointer over it.'
            : entry.note,
        style: const TextStyle(
          color: _dimText,
          fontSize: 13,
          height: 1.4,
          fontWeight: FontWeight.w300,
        ),
      ),
      if (entry.knobs.isNotEmpty || entry.mode == Mode.animated) ...[
        const _Section('Shape'),
        for (final (i, knob) in entry.knobs.indexed)
          _Slider(
            label: knob.label,
            value: k[i],
            min: knob.min,
            max: knob.max,
            onChanged: (v) => setState(() => k[i] = v),
          ),
        if (entry.mode == Mode.animated)
          _Slider(
            label: 'Speed',
            value: speed,
            max: 3,
            onChanged: (v) => setState(() => speed = v),
          ),
      ],
      const _Section('Color'),
      _Slider(
        label: 'Hue shift',
        value: hue,
        min: -180,
        max: 180,
        digits: 0,
        onChanged: (v) => setState(() => hue = v),
      ),
      _Slider(
        label: 'Saturation',
        value: saturation,
        max: 2,
        onChanged: (v) => setState(() => saturation = v),
      ),
      _Slider(
        label: 'Exposure',
        value: exposure,
        min: -1,
        onChanged: (v) => setState(() => exposure = v),
      ),
      const _Section('Grain'),
      _Segments<bool>(
        values: const [(true, 'Grain'), (false, 'No grain')],
        selected: grainOn,
        onChanged: (on) => setState(() => grainOn = on),
      ),
      _Slider(
        label: 'Amount',
        value: grainAmount,
        max: 0.3,
        digits: 3,
        onChanged: (v) => setState(() => grainAmount = v),
      ),
      _Slider(
        label: 'Scatter at ${grainPictureSide.round()} px',
        value: grainScatter,
        max: 40,
        digits: 0,
        onChanged: (v) => setState(() => grainScatter = v),
      ),
      const _Section('Rendering'),
      _Slider(
        label: 'Tessellation',
        value: tessellation.toDouble(),
        min: 1,
        max: 30,
        digits: 0,
        onChanged: (v) => setState(() => tessellation = v.round()),
      ),
      _Segments<OMeshColorSpace>(
        values: [for (final s in OMeshColorSpace.values) (s, s.name)],
        selected: colorSpace ?? first.colorSpace,
        onChanged: (s) => setState(() => colorSpace = s),
      ),
      _Segments<bool>(
        values: const [(true, 'Smooth colors'), (false, 'Linear colors')],
        selected: smooth ?? first.smoothColors,
        onChanged: (s) => setState(() => smooth = s),
      ),
      _Segments<bool>(
        values: const [(false, 'Clean'), (true, 'Show vertices')],
        selected: dots,
        onChanged: (d) => setState(() => dots = d),
      ),
      if (meshes.length > 1) ...[
        _Segments<bool>(
          values: const [(false, 'Flat'), (true, 'Layers')],
          selected: layersOn,
          onChanged: (on) => _setLayers(on: on),
        ),
        if (layersOn)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Each mesh on a sheet of its own, the lowest first. Drag the '
              'pile to turn it.',
              style: TextStyle(color: _faintText, fontSize: 12, height: 1.35),
            ),
          ),
      ],
      const SizedBox(height: 18),
      Row(
        children: [
          Expanded(
            child: _Button(label: 'Reset', onTap: () => setState(_reset)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _Button(
              label: notice ?? 'Copy hash',
              primary: true,
              onTap: _copy,
            ),
          ),
        ],
      ),
    ];
    // Each entry has controls of its own, so a drag ends with the entry it
    // began on.
    return [
      for (final (i, control) in controls.indexed)
        KeyedSubtree(key: ValueKey('${entry.name} $i'), child: control),
    ];
  }

  /// The picture in [rect]. With [layers] it is a pile of sheets, which
  /// paints where it has room and not only inside [rect].
  Widget _picture(
    Rect rect,
    double radius, {
    double border = 1,
    VoidCallback? onTap,
    LayerView? layers,
  }) {
    final piled = (layers?.spread ?? 0) > 0;
    final corners = BorderRadius.circular(radius);
    // An entry stepped to slides in from its side as it appears.
    final arrived = _eased(_arrive);
    return Positioned.fromRect(
      rect: rect.shift(Offset(_from * 28 * (1 - arrived), 0)),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Opacity(
          opacity: arrived,
          // The same widgets flat or piled, so the stage keeps its place in
          // the animation; a pile brings its own ground, edges and corners.
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: piled ? null : const Color(0xff000000),
              borderRadius: corners,
            ),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: corners,
                border: Border.all(
                  color: _hairline.withValues(
                    alpha: piled ? 0 : _hairline.a * border,
                  ),
                ),
              ),
              child: ClipRRect(
                borderRadius: corners,
                clipBehavior: piled ? Clip.none : Clip.antiAlias,
                // Covers the box it is in: the square of the tile at first,
                // and nothing is left to crop once the box has the mesh's
                // aspect.
                child: CoverBox(
                  aspect: entry.aspect,
                  clip: !piled,
                  child: MeshStage(
                    key: ValueKey(entry.name),
                    entry: entry,
                    look: _look,
                    layerView: layers,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The pile for a picture in [picture] that may spread over [room], both
  /// in the coordinates of the screen; null for an example with one mesh.
  LayerView? _layers(Rect picture, Rect room, double radius) {
    if (!_layered) return null;
    return LayerView(
      spread: _eased(_apart, Curves.easeInOutCubic),
      turn: turn,
      pitch: pitch,
      room: room.shift(-picture.topLeft),
      radius: radius,
    );
  }

  /// Takes the drags that turn the pile, over all of [room]: the pile
  /// reaches outside the picture, where a tap would otherwise close.
  Widget _turner(Rect room, {VoidCallback? onTap}) {
    return Positioned.fromRect(
      rect: room,
      child: MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          onPanUpdate: (d) => _orbit(d.delta),
        ),
      ),
    );
  }

  /// The knobs in [rect]. While [away] they take no taps.
  Widget _knobs(Rect rect, double opacity, Widget child, {bool away = false}) {
    return Positioned.fromRect(
      rect: rect,
      child: IgnorePointer(
        ignoring: away,
        child: Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _hairline),
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  /// The picture with the knobs beside it, or with the whole window to
  /// itself.
  Widget _wide(Size size) {
    const gap = 18.0;
    const knobWidth = 330.0;
    final height = math.min(size.height - 48, 760);
    // The widest of the entries takes what its shape allows of the room
    // beside the knobs, and the knobs sit right against it. Every picture
    // is centered in that room, so the knobs are in the same place for
    // every entry.
    final aspect = entry.aspect;
    final room = math.min(
      size.width - 48 - gap - knobWidth,
      height * _widest,
    );
    final width = math.min(room, height * aspect);
    final left = (size.width - room - gap - knobWidth) / 2;
    final top = (size.height - height) / 2;
    final meshRect = Rect.fromLTWH(
      left + (room - width) / 2,
      top + (height - width / aspect) / 2,
      width,
      width / aspect,
    );
    final knobRect = Rect.fromLTWH(
      left + room + gap,
      top,
      knobWidth,
      height.toDouble(),
    );
    // A pile has everything to the left of the knobs.
    final pileRoom = Rect.fromLTRB(24, top, knobRect.left - gap, top + height);
    final pad = MediaQuery.paddingOf(context);
    final screen = Offset.zero & size;
    final whole = _contain(size, aspect);
    // A pile alone has the window between the buttons.
    final between = Rect.fromLTRB(
      24,
      pad.top + 58,
      size.width - 24,
      size.height - pad.bottom - 78,
    );

    // The buttons stay as they are while the picture is on its way.
    void toggleChrome() {
      if (_whole.isAnimating) return;
      setState(() => chrome = !chrome);
    }

    return AnimatedBuilder(
      animation: _moving,
      builder: (context, _) {
        final v = _curve.value;
        final out = _eased(_whole, Curves.easeInOutCubic);
        final over = (v * out).clamp(0.0, 1.0);
        final apart = _eased(_apart, Curves.easeInOutCubic);
        // A pile is made of the whole picture, never of a cropped one.
        final fill = _eased(_filled) * (1 - apart);
        final alone = Rect.lerp(whole, screen, fill)!;
        final rect = Rect.lerp(meshRect, alone, out)!;
        final room = Rect.lerp(pileRoom, between, out)!;
        return Stack(
          children: [
            // Black around a picture that has the window. It takes the taps
            // until the picture is back beside the knobs.
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !full && _whole.value == 0,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: full ? toggleChrome : null,
                  child: ColoredBox(color: Color.fromRGBO(0, 0, 0, over)),
                ),
              ),
            ),
            _picture(
              Rect.lerp(widget.origin(entry), rect, v)!,
              (16 + 8 * v) * (1 - out),
              border: 1 - out,
              onTap: full ? toggleChrome : null,
              layers: _layers(rect, room, 24 - 14 * out),
            ),
            if (layersOn) _turner(room, onTap: full ? toggleChrome : null),
            _knobs(
              knobRect.shift(Offset(40 * out, 24 * (1 - v))),
              v * (1 - out),
              ListView(
                padding: const EdgeInsets.all(20),
                children: _controls(),
              ),
              away: full,
            ),
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !full || !chrome,
                child: AnimatedOpacity(
                  opacity: chrome ? 1 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: Opacity(
                    opacity: over,
                    child: _chrome(pad, wide: true),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// The picture on the whole screen, and the knobs as a sheet that comes up
  /// from the bottom and pushes the picture into the room above it.
  Widget _narrow(Size size) {
    final pad = MediaQuery.paddingOf(context);
    final top = pad.top + 16;
    final side = math.min(size.width - 32, (size.height - pad.vertical) * 0.42);
    final screen = Offset.zero & size;
    final whole = _contain(size, entry.aspect);
    final square = Rect.fromLTWH((size.width - side) / 2, top, side, side);
    final docked = _fit(square.topLeft, side, entry.aspect);
    // Under the square the mesh fits in, whatever the shape of the mesh, so
    // the knobs are in the same place for every example.
    final knobRect = Rect.fromLTRB(
      16,
      top + side + 14,
      size.width - 16,
      size.height - pad.bottom - 16,
    );
    // A pile alone has the screen between the buttons.
    final between = Rect.fromLTRB(
      10,
      pad.top + 58,
      size.width - 10,
      size.height - pad.bottom - 78,
    );

    void toggleChrome() => setState(() => chrome = !chrome);

    return AnimatedBuilder(
      animation: _moving,
      builder: (context, _) {
        final v = _curve.value;
        final up = _eased(_up);
        final apart = _eased(_apart, Curves.easeInOutCubic);
        // A pile is made of the whole picture, never of a cropped one.
        final fill = _eased(_filled) * (1 - apart);
        final alone = Rect.lerp(whole, screen, fill)!;
        final meshRect = Rect.lerp(alone, docked, up)!;
        final pileRoom = Rect.lerp(between, square, up)!;
        return Stack(
          children: [
            // Black around a picture shown whole. With the knobs up it
            // is clear, and a tap on it closes like the barrier behind.
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: knobsUp ? _close : toggleChrome,
                child: ColoredBox(
                  color: Color.fromRGBO(
                    0,
                    0,
                    0,
                    (v * (1 - up)).clamp(0.0, 1.0),
                  ),
                ),
              ),
            ),
            _picture(
              Rect.lerp(widget.origin(entry), meshRect, v)!,
              16 + (24 * up - 16) * v,
              border: 1 - v * (1 - up),
              onTap: knobsUp ? null : toggleChrome,
              layers: _layers(meshRect, pileRoom, 10 + 14 * up),
            ),
            if (layersOn)
              _turner(pileRoom, onTap: knobsUp ? null : toggleChrome),
            if (up > 0)
              _knobs(
                knobRect.shift(
                  Offset(0, (size.height - knobRect.top) * (1 - up)),
                ),
                v,
                Column(
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _setKnobs(up: false),
                      onVerticalDragEnd: (d) {
                        if ((d.primaryVelocity ?? 0) > 0) {
                          _setKnobs(up: false);
                        }
                      },
                      child: SizedBox(
                        height: 24,
                        child: Center(
                          child: Container(
                            width: 36,
                            height: 4,
                            decoration: BoxDecoration(
                              color: _fill,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
                        children: _controls(narrow: true),
                      ),
                    ),
                  ],
                ),
              ),
            if (up < 1)
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: knobsUp || !chrome || v < 1,
                  child: AnimatedOpacity(
                    opacity: chrome ? 1 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: Opacity(
                      opacity: (v * (1 - up)).clamp(0.0, 1.0),
                      child: _chrome(pad),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// What lies over the picture while it has the whole screen. On a [wide]
  /// screen the way back is to the knobs beside the picture.
  Widget _chrome(EdgeInsets pad, {bool wide = false}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(12, pad.top + 12, 12, pad.bottom + 12),
      child: Stack(
        children: [
          Align(
            alignment: Alignment.topRight,
            child: _CloseButton(
              glass: true,
              onTap: _close,
            ),
          ),
          if (widget.entries.length > 1) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: _ArrowButton(glass: true, onTap: () => _step(-1)),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: _ArrowButton(
                forward: true,
                glass: true,
                onTap: () => _step(1),
              ),
            ),
          ],
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              constraints: BoxConstraints(
                maxWidth: wide ? 560 : double.infinity,
              ),
              padding: const EdgeInsets.fromLTRB(16, 9, 9, 9),
              decoration: BoxDecoration(
                color: _glass,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _hairline),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _white,
                            fontSize: 15,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          entry.mode.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _faintText,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: _layered ? 152 : 100,
                    child: _Segments<_Showing>(
                      top: 0,
                      values: [
                        (_Showing.fit, 'Fit'),
                        (_Showing.fill, 'Fill'),
                        if (_layered) (_Showing.layers, 'Layers'),
                      ],
                      selected: layersOn
                          ? _Showing.layers
                          : _fillScreen
                              ? _Showing.fill
                              : _Showing.fit,
                      onChanged: (showing) {
                        _setLayers(on: showing == _Showing.layers);
                        if (showing != _Showing.layers) {
                          _setFill(fill: showing == _Showing.fill);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  _Chip(
                    label: wide ? 'Exit full screen' : 'Knobs',
                    primary: true,
                    onTap: wide
                        ? () => _setFull(on: false)
                        : () => _setKnobs(up: true),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyF): () {
          if (_wideNow) _setFull(on: !full);
        },
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_wideNow && full) {
            _setFull(on: false);
          } else {
            _close();
          }
        },
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _step(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _step(1),
      },
      child: Focus(
        autofocus: true,
        // A held key acts once.
        onKeyEvent: (node, event) =>
            event is KeyRepeatEvent && _once.contains(event.logicalKey)
                ? KeyEventResult.handled
                : KeyEventResult.ignored,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            _wideNow = size.width >= 860;
            return _wideNow ? _wide(size) : _narrow(size);
          },
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 2),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          color: _faintText,
          fontSize: 11,
          letterSpacing: 1.4,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// A knob: a bar that fills up to its value, dragged sideways.
class _Slider extends StatelessWidget {
  const _Slider({
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.digits = 2,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int digits;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final t = ((value - min) / (max - min)).clamp(0.0, 1.0);

          void set(double dx) {
            final v = min + (dx / width).clamp(0.0, 1.0) * (max - min);
            onChanged(digits == 0 ? v.roundToDouble() : v);
          }

          return MouseRegion(
            cursor: SystemMouseCursors.resizeLeftRight,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => set(d.localPosition.dx),
              onHorizontalDragStart: (d) => set(d.localPosition.dx),
              onHorizontalDragUpdate: (d) => set(d.localPosition.dx),
              child: Container(
                height: 32,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: _track,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: width * t,
                      child: const ColoredBox(color: _fill),
                    ),
                    Positioned(
                      left: (width * t - 2).clamp(0.0, width - 2),
                      top: 7,
                      bottom: 7,
                      width: 2,
                      child: const ColoredBox(color: _dimText),
                    ),
                    Positioned.fill(
                      left: 11,
                      right: 11,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _white,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          Text(
                            value.toStringAsFixed(digits),
                            style: const TextStyle(
                              color: _dimText,
                              fontSize: 12,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Segments<T> extends StatelessWidget {
  const _Segments({
    required this.values,
    required this.selected,
    required this.onChanged,
    this.top = 6,
  });

  final List<(T, String)> values;
  final T selected;
  final ValueChanged<T> onChanged;
  final double top;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Container(
        height: 32,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: _track,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          children: [
            for (final (value, label) in values)
              Expanded(
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(value),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: value == selected ? _white : null,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: value == selected
                              ? const Color(0xff000000)
                              : _dimText,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: primary ? _white : _track,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: primary ? const Color(0xff000000) : _white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// A small button that is as wide as its label.
class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.onTap, this.primary = false});

  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: primary ? _white : _track,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: primary ? const Color(0xff000000) : _white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// A round button with a cross. The cross is drawn, so it needs no font.
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap, this.glass = false});

  final VoidCallback onTap;

  /// Whether it sits over a picture and needs a ground of its own.
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final size = glass ? 38.0 : 32.0;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: glass ? _glass : _track,
            shape: BoxShape.circle,
            border: glass ? Border.all(color: _hairline) : null,
          ),
          child: const CustomPaint(painter: _CrossPainter()),
        ),
      ),
    );
  }
}

/// A round button with an arrowhead that points back, or on when [forward].
/// The arrowhead is drawn, so it needs no font.
class _ArrowButton extends StatelessWidget {
  const _ArrowButton({
    required this.onTap,
    this.forward = false,
    this.glass = false,
  });

  final VoidCallback onTap;
  final bool forward;

  /// Whether it sits over a picture and needs a ground of its own.
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final size = glass ? 38.0 : 32.0;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: glass ? _glass : _track,
            shape: BoxShape.circle,
            border: glass ? Border.all(color: _hairline) : null,
          ),
          child: CustomPaint(painter: _ArrowPainter(forward: forward)),
        ),
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter({required this.forward});

  final bool forward;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _white
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final c = size.center(Offset.zero);
    final tip = forward ? 2.5 : -2.5;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - tip, c.dy - 5)
        ..lineTo(c.dx + tip, c.dy)
        ..lineTo(c.dx - tip, c.dy + 5),
      paint,
    );
  }

  @override
  bool shouldRepaint(_ArrowPainter oldDelegate) =>
      oldDelegate.forward != forward;
}

class _CrossPainter extends CustomPainter {
  const _CrossPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _white
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final c = size.center(Offset.zero);
    const r = 4.5;
    canvas
      ..drawLine(c - const Offset(r, r), c + const Offset(r, r), paint)
      ..drawLine(c - const Offset(r, -r), c + const Offset(r, -r), paint);
  }

  @override
  bool shouldRepaint(_CrossPainter oldDelegate) => false;
}
