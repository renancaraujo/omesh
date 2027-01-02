import 'dart:ui';

import 'package:flutter/foundation.dart';

/// The program of a fragment shader asset, shared by all that draw with it and
/// loaded the first time it is needed.
class OMeshShaderProgram._(
  /// The asset keys the shader is looked for under, in order.
  final List<String> _assetKeys,
) {
  /// The program of [asset].
  factory of(String asset) => _programs[asset] ??= OMeshShaderProgram._([
    asset,
    // The tests of this package find its own assets without the prefix.
    if (asset.startsWith(_ownAssets)) asset.substring(_ownAssets.length),
  ]);

  static const _ownAssets = 'packages/mesh/';

  static final _programs = <String, OMeshShaderProgram>{};

  /// The shader, or null until it has loaded or if it could not be loaded.
  FragmentProgram? program;

  Future<void>? _load;

  /// Whether loading has started.
  bool get loadStarted => _load != null;

  /// Whether loading has ended, with the shader or without it.
  bool settled = false;

  /// Loads the shader once. A failure is reported once; the meshes still
  /// draw.
  Future<void> load() async {
    // A widget test cannot await what ended in the zone of an earlier one.
    if (settled) return;
    await (_load ??= _fetch());
  }

  Future<void> _fetch() async {
    try {
      program = await fetchProgram(_assetKeys);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'mesh',
          context: ErrorDescription('while loading the shader of a gradient'),
        ),
      );
    }
    settled = true;
  }

  /// Loads the shader from the first of [assetKeys] that has it.
  static Future<FragmentProgram> fetchProgram(List<String> assetKeys) async {
    Object? firstError;
    StackTrace? firstStackTrace;
    for (final assetKey in assetKeys) {
      try {
        return await FragmentProgram.fromAsset(assetKey);
      } catch (error, stackTrace) {
        firstError ??= error;
        firstStackTrace ??= stackTrace;
      }
    }
    Error.throwWithStackTrace(firstError!, firstStackTrace!);
  }
}
