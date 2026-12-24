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

/// Gives the page the whole display, or takes it back. A browser that
/// refuses is left as it is.
void setFullscreen({required bool on}) {
  if (!(_document.fullscreenEnabled?.toDart ?? false)) return;
  if (on == (_document.fullscreenElement != null)) return;
  final done = on
      ? _document.documentElement.requestFullscreen()
      : _document.exitFullscreen();
  unawaited(done.toDart.then<void>((_) {}, onError: (Object _) {}));
}

/// Calls [onLeft] each time the page stops having the whole display, also
/// when the viewer leaves with a key of the browser. Returns what stops the
/// calls.
void Function() onFullscreenLeft(void Function() onLeft) {
  final listener = ((JSAny? _) {
    if (_document.fullscreenElement == null) onLeft();
  }).toJS;
  _document.addEventListener('fullscreenchange', listener);
  return () => _document.removeEventListener('fullscreenchange', listener);
}
