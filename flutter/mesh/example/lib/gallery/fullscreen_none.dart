/// Does nothing: only a browser gives a page the whole display.
void setFullscreen({required bool on}) {}

/// Never calls [onLeft]. Returns what stops the calls.
void Function() onFullscreenLeft(void Function() onLeft) => () {};
