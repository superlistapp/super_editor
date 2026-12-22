import 'dart:js_interop';

import 'package:web/web.dart' as web;

void Function() listenForCompositionEnter(void Function(String?) onCommitChanged) {
  // Flutter's window capture listener runs before ours for keydown.
  // Record compositionend immediately so a fast subsequent Enter sees
  // the commit even if Flutter still exposes the old composing range.
  final end = ((web.CompositionEvent event) {
    onCommitChanged(event.data);
  }).toJS;
  final start = ((web.Event event) {
    onCommitChanged(null);
  }).toJS;

  // Safari sends the committed accent followed by CR (or ETX for the keypad)
  // as the key, after compositionend. Flutter can miss this down and WebKit inserts a newline.
  final listener = ((web.KeyboardEvent event) {
    final enter = event.code == 'Enter' || event.code == 'NumpadEnter';
    if (!enter || event.isComposing) {
      onCommitChanged(null);
    }
    if (enter && event.key.length > 1 && (event.key.endsWith('\r') || event.key.endsWith('\u0003'))) {
      event.preventDefault();
      // Flutter also dispatches a newline action for keyCode 13 on the
      // editing element, even when the browser default was prevented.
      event.stopPropagation();
    }
  }).toJS;
  web.window.addEventListener('compositionstart', start, true.toJS);
  web.window.addEventListener('compositionend', end, true.toJS);
  web.window.addEventListener('keydown', listener, true.toJS);
  return () {
    web.window.removeEventListener('compositionstart', start, true.toJS);
    web.window.removeEventListener('compositionend', end, true.toJS);
    web.window.removeEventListener('keydown', listener, true.toJS);
  };
}

/// Whether the key press that the browser is dispatching was already handled by an input method.
bool isInputMethodKeyPress() {
  final event = web.window.event;
  return event?.type == 'keydown' && (event as web.KeyboardEvent).keyCode == 229;
}
