import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';
import 'package:omesh_conformance_generator/fixture_json.dart';
import 'package:omesh_conformance_generator/renders.dart';

/// Changes a render the way a mistake in a runtime would.
class Defect {
  const Defect({
    required this.appliesTo,
    this.render,
    this.meshes,
    this.wrap,
    this.separate = false,
  });

  /// The renders the mistake shows in.
  final bool Function(Render render) appliesTo;

  /// The render with the mistake.
  final Render Function(Render render)? render;

  /// The meshes with the mistake.
  final List<OMeshRect> Function(List<OMeshRect> meshes)? meshes;

  /// Changes the gradient widget.
  final Widget Function(Widget gradient)? wrap;

  /// Whether each mesh is drawn by a gradient of its own.
  final bool separate;
}

/// The mistakes `test_compare.py` checks, by folder name.
final Map<String, Defect> defects = {
  'no_dither': Defect(
    appliesTo: (render) => render.kind == 'dither',
    render: (render) => render.copyWith(dither: false),
  ),
  // It hardly shows in wide_colors, so that render is left out.
  'background_under_dither': Defect(
    appliesTo: (render) =>
        render.kind == 'dither' &&
        render.name != 'wide_colors_dither' &&
        meshesOf(render.stack).first.backgroundColor != null,
    render: (render) => render.copyWith(
      backdrop: meshesOf(render.stack).single.backgroundColor,
    ),
    meshes: (meshes) => [meshes.single.setBackgroundColor(null)],
  ),
  'no_grain': Defect(
    appliesTo: _hasGrain,
    render: (render) =>
        render.copyWith(grain: render.grain!.copyWith(amount: 0)),
  ),
  'grain_each_mesh': Defect(
    appliesTo: (render) =>
        render.kind == 'grain' && meshesOf(render.stack).length > 1,
    separate: true,
  ),
  'no_scatter': Defect(
    appliesTo: (render) => (render.grain?.scatter ?? 0) > 0,
    render: (render) =>
        render.copyWith(grain: render.grain!.copyWith(scatter: 0)),
  ),
  'no_opacity': Defect(
    appliesTo: (render) =>
        meshesOf(render.stack).any((mesh) => mesh.opacity < 1),
    meshes: (meshes) => [for (final mesh in meshes) mesh.setOpacity(1)],
  ),
  'normal_blend': Defect(
    appliesTo: (render) =>
        meshesOf(render.stack)
            .skip(render.backdrop != null && render.grain == null ? 0 : 1)
            .any((mesh) => mesh.blendMode != OMeshBlendMode.normal),
    meshes: (meshes) => [
      for (final mesh in meshes) mesh.setBlendMode(OMeshBlendMode.normal),
    ],
  ),
  'lab_for_oklab': Defect(
    appliesTo: (render) =>
        meshesOf(render.stack)
            .any((mesh) => mesh.colorSpace == OMeshColorSpace.oklab),
    meshes: (meshes) => [
      for (final mesh in meshes)
        mesh.colorSpace == OMeshColorSpace.oklab
            ? mesh.setColorSpace(OMeshColorSpace.lab)
            : mesh,
    ],
  ),
  'reversed': Defect(
    appliesTo: (render) => meshesOf(render.stack).length > 1,
    meshes: (meshes) => meshes.reversed.toList(),
  ),
  // Grain and scatter with one cell for each logical pixel.
  'logical_grain': Defect(
    appliesTo: (render) =>
        render.devicePixelRatio > 1 && render.grain?.isActive == true,
    wrap: (gradient) =>
        MediaQuery(data: const MediaQueryData(), child: gradient),
  ),
  // Dither with one cell for each physical pixel.
  'physical_cells': Defect(
    appliesTo: (render) =>
        render.devicePixelRatio > 1 && render.kind == 'dither',
    render: (render) => render.copyWith(
      size: render.size * render.devicePixelRatio,
      devicePixelRatio: 1,
    ),
  ),
};

bool _hasGrain(Render render) => (render.grain?.amount ?? 0) > 0;
