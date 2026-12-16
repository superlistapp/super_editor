import 'dart:js_interop';

import 'package:web/web.dart' as web;

void Function() listenForSafariEnter() {
  // Safari sends the committed accent followed by CR as the key, after
  // compositionend. Flutter can miss this down and WebKit inserts a newline.
  final listener = ((web.KeyboardEvent event) {
    if ((event.code == 'Enter' || event.code == 'NumpadEnter') && event.key.length > 1 && event.key.endsWith('\r')) {
      event.preventDefault();
      // Flutter also dispatches a newline action for keyCode 13 on the
      // editing element, even when the browser default was prevented.
      event.stopPropagation();
    }
  }).toJS;
  web.window.addEventListener('keydown', listener, true.toJS);
  return () => web.window.removeEventListener('keydown', listener, true.toJS);
}
