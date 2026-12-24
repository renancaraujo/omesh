import 'package:example/gallery/grains.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

/// The one way a gallery example behaves.
enum Mode {
  /// A plain [OMeshGradient].
  still('Still'),

  /// Rebuilt every frame from the time elapsed.
  animated('Animated'),

  /// Rebuilt from the pointer position and eased by [AnimatedOMeshGradient].
  interactive('Interactive');

  const Mode(this.label);

  final String label;
}

/// A value the viewer can turn in the expanded view.
class Knob {
  const Knob(this.label, this.value, {this.min = 0, this.max = 1});

  final String label;
  final double value;
  final double min;
  final double max;
}

/// Everything an example needs to know to draw itself at one moment.
class Frame {
  const Frame({this.t = 0, this.pointer, this.k = const []});

  /// Seconds of animation; zero unless the example is animated.
  final double t;

  /// The pointer, normalized to the picture; null unless the example is
  /// interactive and the pointer is over it.
  final Offset? pointer;

  /// The current value of each knob.
  final List<double> k;
}

class GalleryEntry {
  GalleryEntry(
    this.name,
    this.mode,
    this.note,
    this.layers, {
    this.knobs = const [],
    this.duration = const Duration(milliseconds: 350),
    this.curve = Curves.easeOutCubic,
    this.tessellation,
    this.aspect = 1,
  });

  final String name;
  final Mode mode;

  /// One line on how the example is built, shown in the expanded view.
  final String note;

  final List<Knob> knobs;

  /// The meshes to stack, bottom first. Most examples have a single one.
  final List<OMeshRect> Function(Frame f) layers;

  /// How an interactive example eases towards the pointer.
  final Duration duration;
  final Curve curve;

  /// How finely each patch is cut up; the default of the library when null.
  /// Meshes with many small, straight patches look the same with less.
  final int? tessellation;

  /// Width over height of the picture the example is composed for. Tiles
  /// crop it to fill their square; the expanded view shows all of it.
  final double aspect;

  late final List<double> defaults = [for (final k in knobs) k.value];

  /// The grain the example is drawn with; null for none.
  OMeshGrain? get grain => galleryGrains[name];
}

GalleryEntry still(
  String name,
  String note,
  OMeshRect Function(List<double> k) build, {
  List<Knob> knobs = const [],
  int? tessellation,
  double aspect = 1,
}) =>
    GalleryEntry(
      name,
      Mode.still,
      note,
      (f) => [build(f.k)],
      knobs: knobs,
      tessellation: tessellation,
      aspect: aspect,
    );

GalleryEntry stillLayers(
  String name,
  String note,
  List<OMeshRect> Function(List<double> k) build, {
  List<Knob> knobs = const [],
  int? tessellation,
  double aspect = 1,
}) =>
    GalleryEntry(
      name,
      Mode.still,
      note,
      (f) => build(f.k),
      knobs: knobs,
      tessellation: tessellation,
      aspect: aspect,
    );

GalleryEntry animated(
  String name,
  String note,
  OMeshRect Function(double t, List<double> k) build, {
  List<Knob> knobs = const [],
  int? tessellation,
  double aspect = 1,
}) =>
    GalleryEntry(
      name,
      Mode.animated,
      note,
      (f) => [build(f.t, f.k)],
      knobs: knobs,
      tessellation: tessellation,
      aspect: aspect,
    );

GalleryEntry animatedLayers(
  String name,
  String note,
  List<OMeshRect> Function(double t, List<double> k) build, {
  List<Knob> knobs = const [],
  int? tessellation,
  double aspect = 1,
}) =>
    GalleryEntry(
      name,
      Mode.animated,
      note,
      (f) => build(f.t, f.k),
      knobs: knobs,
      tessellation: tessellation,
      aspect: aspect,
    );

GalleryEntry interactive(
  String name,
  String note,
  OMeshRect Function(Offset? pointer, List<double> k) build, {
  List<Knob> knobs = const [],
  Duration duration = const Duration(milliseconds: 350),
  Curve curve = Curves.easeOutCubic,
  int? tessellation,
  double aspect = 1,
}) =>
    GalleryEntry(
      name,
      Mode.interactive,
      note,
      (f) => [build(f.pointer, f.k)],
      knobs: knobs,
      duration: duration,
      curve: curve,
      tessellation: tessellation,
      aspect: aspect,
    );

GalleryEntry interactiveLayers(
  String name,
  String note,
  List<OMeshRect> Function(Offset? pointer, List<double> k) build, {
  List<Knob> knobs = const [],
  Duration duration = const Duration(milliseconds: 350),
  Curve curve = Curves.easeOutCubic,
  int? tessellation,
  double aspect = 1,
}) =>
    GalleryEntry(
      name,
      Mode.interactive,
      note,
      (f) => build(f.pointer, f.k),
      knobs: knobs,
      duration: duration,
      curve: curve,
      tessellation: tessellation,
      aspect: aspect,
    );
