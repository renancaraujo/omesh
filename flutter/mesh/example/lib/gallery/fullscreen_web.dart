import 'dart:async';
import 'dart:js_interop';

@JS('document')
external _Document get _document;

extension type _Document._(JSObject _) implements JSObject {
  external _Element get documentElement;
  external JSObject? get fullscreenElement;
  external JSBoolean? get fullscreenEnabled;
  external JSPromise<JSAny?> exitFullscreen();
  external void addEventListener(String type, JSFunction listener);
  external void removeEventListener(String type, JSFunction listener);
}

extension type _Element._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> requestFullscreen();
}

/// What was asked for last.
bool _wanted = false;

/// Whether the browser is still answering.
bool _busy = false;

bool get _whole => _document.fullscreenElement != null;

/// Gives the page the whole display, or takes it back. The browser answers
/// later; what is asked meanwhile is done once it has answered. A browser
/// that refuses is left as it is.
void setFullscreen({required bool on}) {
  if (!(_document.fullscreenEnabled?.toDart ?? false)) return;
  _wanted = on;
  if (!_busy) unawaited(_settle());
}

/// Asks the browser until it has what was asked for last, or refuses.
Future<void> _settle() async {
  _busy = true;
  try {
    while (_whole != _wanted) {
      final asked = _wanted;
      final answer = asked
          ? _document.documentElement.requestFullscreen()
          : _document.exitFullscreen();
      await answer.toDart;
      if (_whole != asked) break;
    }
  } on Object catch (_) {
    _wanted = _whole;
  } finally {
    _busy = false;
  }
}

/// Calls [onLeft] each time the page stops having the whole display without
/// [setFullscreen] asking, as when the viewer leaves with a key of the
/// browser. Returns what stops the calls.
void Function() onFullscreenLeft(void Function() onLeft) {
  final listener = ((JSAny? _) {
    if (!_whole && !_busy) onLeft();
  }).toJS;
  _document.addEventListener('fullscreenchange', listener);
  return () => _document.removeEventListener('fullscreenchange', listener);
}
