import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/gallery_page.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

/// Whether a tile under the mouse pointer trades its snapshot for the live
/// mesh, so animated entries move and interactive ones follow the pointer.
const liveOnHover = true;

/// The moment of an animated entry that its snapshot shows, in seconds.
const _snapshotTime = 3.0;

/// The highest device pixel ratio a snapshot is made at.
const _maxRatio = 2.0;

/// The longest side of a snapshot, in pixels. A tile larger than that keeps
/// painting the mesh, rather than asking for an image the engine may refuse.
const _maxSide = 4096;

/// How many snapshots the cache keeps: about three screens of tiles. Past
/// that the ones shown longest ago are dropped and made again when needed.
const _maxCached = 64;

/// A snapshot: the entry it shows and its size in pixels.
typedef _ThumbKey = ({String name, int width, int height});

/// The picture of [entry] in a gallery tile: a bitmap of the mesh at one
/// fixed moment, cropped to the tile the way [CoverBox] crops it, so a grid
/// of tiles paints images instead of running the shader in every tile.
///
/// The bitmap is made at runtime, once per entry and size, and kept in a
/// static cache. Until it is ready the tile paints that same moment of the
/// mesh, so the swap is invisible; if it cannot be made, the tile keeps
/// painting it. Under the mouse pointer the tile shows the live mesh instead,
/// see [liveOnHover].
class MeshThumb extends StatefulWidget {
  const MeshThumb({required this.entry, super.key});

  final GalleryEntry entry;

  /// One snapshot per entry name, owned by the cache: widgets show clones.
  /// It is of that very entry, in case two entries share a name.
  static final _cache =
      <String, ({GalleryEntry entry, _ThumbKey key, ui.Image image})>{};

  /// Snapshots that could not be made, so they are not tried again.
  static final _failed = <_ThumbKey>{};

  /// Whether the shader programs of the meshes and of their grain are
  /// loaded. Once they are, a mesh paints on its first frame.
  static bool _programReady = false;
  static Future<void>? _programLoad;

  static Future<void> _loadProgram() {
    return _programLoad ??= OMeshShaderProvider.load().then(
      (provider) async {
        await provider.loadGrainShader();
        // Only the programs were wanted: they stay cached in the provider
        // class.
        provider.dispose();
        _programReady = true;
      },
      // The meshes report it themselves, and the tiles keep painting them.
      onError: (Object error) {},
    );
  }

  static ui.Image? _lookUp(GalleryEntry entry, _ThumbKey key) {
    final cached = _cache[key.name];
    if (cached == null || cached.key != key) return null;
    if (!identical(cached.entry, entry)) return null;
    // Moved to the end, as the most recently shown.
    _cache
      ..remove(key.name)
      ..[key.name] = cached;
    return cached.image;
  }

  /// Keeps [image] as the snapshot of [entry] at [key], replacing the one of
  /// another size. The cache owns it from then on.
  static void _store(GalleryEntry entry, _ThumbKey key, ui.Image image) {
    if (_lookUp(entry, key) != null) {
      // Another tile of the same entry and size got there first.
      image.dispose();
      return;
    }
    _cache.remove(key.name)?.image.dispose();
    _cache[key.name] = (entry: entry, key: key, image: image);
    // Tiles show their own handles, so dropping the cache's is safe.
    while (_cache.length > _maxCached) {
      _cache.remove(_cache.keys.first)?.image.dispose();
    }
  }

  /// Captures waiting their turn. One starts per frame: on the web a capture
  /// runs on the UI thread, so a page of new tiles would stall a frame if
  /// they all made their snapshot at once.
  static final _queue = <VoidCallback>[];
  static bool _draining = false;

  static void _enqueue(VoidCallback start) {
    _queue.add(start);
    if (_draining) return;
    _draining = true;
    SchedulerBinding.instance
      ..addPostFrameCallback(_drain)
      ..scheduleFrame();
  }

  static void _drain(Duration _) {
    if (_queue.isNotEmpty) _queue.removeAt(0)();
    if (_queue.isEmpty) {
      _draining = false;
      return;
    }
    SchedulerBinding.instance
      ..addPostFrameCallback(_drain)
      ..scheduleFrame();
  }

  static bool _capturable(_ThumbKey key) =>
      key.width <= _maxSide && key.height <= _maxSide && !_failed.contains(key);

  /// The cached snapshot of the entry called [name], if any. The cache owns
  /// it: do not dispose it.
  @visibleForTesting
  static ui.Image? cached(String name) => _cache[name]?.image;

  /// Replaces [RenderRepaintBoundary.toImage] in tests, with one that fails,
  /// say.
  @visibleForTesting
  static Future<ui.Image> Function(
    RenderRepaintBoundary boundary,
    double pixelRatio,
  )? debugCapture;

  /// Disposes every cached snapshot and forgets the failed ones.
  @visibleForTesting
  static void clearCache() {
    for (final snapshot in _cache.values) {
      snapshot.image.dispose();
    }
    _cache.clear();
    _failed.clear();
  }

  @override
  State<MeshThumb> createState() => _MeshThumbState();
}

class _MeshThumbState extends State<MeshThumb> {
  final GlobalKey<State<StatefulWidget>> _boundaryKey = GlobalKey();

  /// The snapshot this tile shows: its own handle on a cached image.
  ui.Image? _image;
  _ThumbKey? _imageKey;

  /// The snapshot the tile was last laid out for, and the pixel ratio to
  /// capture it at.
  _ThumbKey? _key;
  double _ratio = 1;

  /// The snapshot the boundary was last painted for, with the shader program
  /// loaded. Null while the boundary is not in the tree.
  _ThumbKey? _paintedKey;

  /// The snapshot being captured, if any.
  _ThumbKey? _capturing;

  bool _waitingForProgram = false;
  bool _hovering = false;

  /// Lets an interactive entry ease back to rest after the pointer left,
  /// before the bitmap takes over.
  Timer? _leaving;

  bool get _live => liveOnHover && _hovering && widget.entry.mode != Mode.still;

  void _setImage(_ThumbKey? key, ui.Image? image) {
    _image?.dispose();
    _image = image;
    _imageKey = key;
  }

  /// The snapshot of [key] for this tile, taken from the cache if it is
  /// there; null when it still has to be made.
  ui.Image? _imageFor(_ThumbKey key) {
    if (_imageKey == key) return _image;
    final cached = MeshThumb._lookUp(widget.entry, key);
    _setImage(cached == null ? null : key, cached?.clone());
    return _image;
  }

  void _waitForProgram() {
    if (_waitingForProgram) return;
    _waitingForProgram = true;
    unawaited(
      MeshThumb._loadProgram().then((_) {
        // Rebuilds the mesh, which now paints on its first frame.
        if (mounted) setState(() {});
      }),
    );
  }

  /// Called after a frame in which the boundary painted the mesh.
  void _painted() {
    if (!mounted) return;
    _paintedKey = _key;
    _maybeCapture();
  }

  void _maybeCapture() {
    final key = _key;
    if (key == null || key != _paintedKey || _capturing != null) return;
    if (_imageKey == key || !MeshThumb._capturable(key)) return;
    final boundary = _boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary || !boundary.attached) return;
    var dirty = false;
    assert(
      () {
        dirty = boundary.debugNeedsPaint;
        return true;
      }(),
      'Only reads the paint state.',
    );
    // The next paint calls back again.
    if (dirty) return;
    _capturing = key;
    MeshThumb._enqueue(() => _start(key));
  }

  /// Makes the snapshot of [key] when its turn comes, if the tile still
  /// shows what was painted for it.
  void _start(_ThumbKey key) {
    final boundary = _boundaryKey.currentContext?.findRenderObject();
    if (!mounted ||
        _key != key ||
        _paintedKey != key ||
        boundary is! RenderRepaintBoundary ||
        !boundary.attached) {
      _capturing = null;
      // Painted again, the tile asks again.
      if (mounted && boundary != null && boundary.attached) {
        boundary.markNeedsPaint();
      }
      return;
    }
    unawaited(_capture(widget.entry, key, boundary, _ratio));
  }

  Future<void> _capture(
    GalleryEntry entry,
    _ThumbKey key,
    RenderRepaintBoundary boundary,
    double ratio,
  ) async {
    ui.Image? image;
    try {
      final capture = MeshThumb.debugCapture;
      image = await (capture != null
          ? capture(boundary, ratio)
          : boundary.toImage(pixelRatio: ratio));
    } on Object catch (error) {
      MeshThumb._failed.add(key);
      if (kDebugMode) {
        debugPrint('MeshThumb: no snapshot of ${key.name}: $error');
      }
    }
    _capturing = null;
    if (image == null) {
      // Rebuilt without the paint callback: the mesh stays.
      if (mounted) setState(() {});
      return;
    }
    if (_key != key || (mounted && !identical(widget.entry, entry))) {
      // Laid out at another size since, or given another entry: that needs
      // its own snapshot, once the boundary has painted it.
      image.dispose();
      if (mounted) {
        final object = _boundaryKey.currentContext?.findRenderObject();
        if (object != null && object.attached) object.markNeedsPaint();
      }
      return;
    }
    // Kept even when this tile is gone, for when it comes back.
    MeshThumb._store(entry, key, image);
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(MeshThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.entry, widget.entry)) _setImage(null, null);
  }

  @override
  void reassemble() {
    super.reassemble();
    // The entries may have changed: snapshot them again.
    MeshThumb.clearCache();
    _setImage(null, null);
    _paintedKey = null;
  }

  @override
  void dispose() {
    _leaving?.cancel();
    // Only this tile's handle: the cache keeps its own.
    _setImage(null, null);
    super.dispose();
  }

  Widget _picture(Size size, double ratio) {
    final entry = widget.entry;
    if (_live) {
      _paintedKey = null;
      return CoverBox(
        aspect: entry.aspect,
        child: MeshStage(entry: entry, start: _snapshotTime),
      );
    }

    final still = CoverBox(
      aspect: entry.aspect,
      child: MeshStage(
        entry: entry,
        frame: entry.mode == Mode.animated
            ? const Frame(t: _snapshotTime)
            : const Frame(),
      ),
    );
    if (!size.isFinite || size.isEmpty) {
      _key = null;
      _paintedKey = null;
      return still;
    }

    final key = (
      name: entry.name,
      width: (size.width * ratio).ceil(),
      height: (size.height * ratio).ceil(),
    );
    _key = key;
    // Not the device's ratio but the one that makes the image exactly that
    // many pixels wide, so the mesh fills it to its last column and row.
    _ratio = key.width / size.width;
    final image = _imageFor(key);
    if (image != null) {
      _paintedKey = null;
      return RawImage(
        image: image,
        scale: ratio,
        fit: BoxFit.fill,
        // The image has the pixels of the tile, and its grain one cell for
        // each of them.
        filterQuality: FilterQuality.none,
      );
    }

    final ready = MeshThumb._programReady;
    if (!ready) _waitForProgram();
    return _SnapshotBoundary(
      key: _boundaryKey,
      onPainted: ready && MeshThumb._capturable(key) ? _painted : null,
      // Built again once the program is loaded, so that what is captured
      // was painted with it, and for another entry, so that it is painted.
      child: KeyedSubtree(
        key: ValueKey((ready, entry)),
        // The grain has one cell for each pixel of the snapshot.
        child: MediaQuery(
          data: (MediaQuery.maybeOf(context) ?? const MediaQueryData())
              .copyWith(devicePixelRatio: _ratio),
          child: still,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ratio = math.min(
      MediaQuery.maybeDevicePixelRatioOf(context) ??
          View.maybeOf(context)?.devicePixelRatio ??
          1.0,
      _maxRatio,
    );
    final picture = LayoutBuilder(
      builder: (context, constraints) => _picture(constraints.biggest, ratio),
    );
    if (!liveOnHover || widget.entry.mode == Mode.still) return picture;

    return MouseRegion(
      onEnter: (_) {
        _leaving?.cancel();
        setState(() => _hovering = true);
      },
      onExit: (_) {
        _leaving?.cancel();
        if (widget.entry.mode != Mode.interactive) {
          setState(() => _hovering = false);
          return;
        }
        _leaving = Timer(
          widget.entry.duration + const Duration(milliseconds: 60),
          () {
            if (mounted) setState(() => _hovering = false);
          },
        );
      },
      child: picture,
    );
  }
}

/// A [RepaintBoundary] that calls [onPainted] after each frame in which it
/// painted.
class _SnapshotBoundary extends SingleChildRenderObjectWidget {
  const _SnapshotBoundary({
    required this.onPainted,
    required super.child,
    super.key,
  });

  final VoidCallback? onPainted;

  @override
  _RenderSnapshotBoundary createRenderObject(BuildContext context) =>
      _RenderSnapshotBoundary(onPainted: onPainted);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSnapshotBoundary renderObject,
  ) {
    renderObject.onPainted = onPainted;
  }
}

class _RenderSnapshotBoundary extends RenderRepaintBoundary {
  _RenderSnapshotBoundary({VoidCallback? onPainted}) : _onPainted = onPainted;

  VoidCallback? get onPainted => _onPainted;
  VoidCallback? _onPainted;
  set onPainted(VoidCallback? value) {
    // A callback that arrives after the paint gets one of its own.
    if (_onPainted == null && value != null) markNeedsPaint();
    _onPainted = value;
  }

  bool _scheduled = false;

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    if (_onPainted == null || _scheduled) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback(
      (_) {
        _scheduled = false;
        if (attached) _onPainted?.call();
      },
      debugLabel: 'MeshThumb.painted',
    );
  }
}
