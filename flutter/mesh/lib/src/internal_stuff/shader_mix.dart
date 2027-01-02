import 'package:flutter/foundation.dart';
import 'package:mesh/mesh.dart';

/// A part of an [OMeshShaderMix]: a shader, or null for the meshes without
/// one, and how much of the finished picture comes from it.
typedef OMeshShaderPart = ({OMeshShader? shader, double share});

/// Shaders in the middle of a fade. Each draws the meshes, and the pictures
/// are added together by their shares.
class const OMeshShaderMix._(
  /// The shares add up to 1.
  final List<OMeshShaderPart> parts,
) extends OMeshShader {
  /// The fade from [a] to [b], [t] of the way, where null is no shader.
  ///
  /// Each asset is in it once, also when a fade starts in the middle of
  /// another.
  static OMeshShader? lerp(OMeshShader? a, OMeshShader? b, double t) {
    final parts = <String?, OMeshShaderPart>{};
    void add(OMeshShaderPart part, double amount) {
      final share = part.share * amount;
      parts.update(
        part.shader?.asset,
        (same) => (
          shader: OMeshShader.lerp(
            same.shader,
            part.shader,
            share / (same.share + share),
          ),
          share: same.share + share,
        ),
        ifAbsent: () => (shader: part.shader, share: share),
      );
    }

    for (final part in partsOf(a)) {
      add(part, 1 - t);
    }
    for (final part in partsOf(b)) {
      add(part, t);
    }
    if (parts.length == 1) return parts.values.single.shader;
    return OMeshShaderMix._([...parts.values]);
  }

  /// The parts of [shader]. Any other than a mix is one whole part.
  static List<OMeshShaderPart> partsOf(OMeshShader? shader) =>
      shader is OMeshShaderMix ? shader.parts : [(shader: shader, share: 1)];

  @override
  String get asset => throw UnsupportedError('A mix has an asset per part');

  @override
  Future<void> load() =>
      Future.wait([for (final part in parts) ?part.shader?.load()]);

  @override
  bool operator ==(Object other) =>
      other is OMeshShaderMix && listEquals(other.parts, parts);

  @override
  int get hashCode => Object.hashAll(parts);
}
