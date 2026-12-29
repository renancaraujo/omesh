/// The visual cue to draw on a mesh gradient to assist its visualization.
///
/// This should not be used in production code.
enum DebugMode() {
  /// No visual cue.
  none,

  /// A dot on each vertex of the tessellated mesh.
  dots,

  /// A line on each edge of the patches.
  ///
  /// A patch is the area between four neighboring vertices of the mesh.
  patchEdges,

  /// A line on each edge of the triangles of the tessellated mesh.
  triangles,
}
