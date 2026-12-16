@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:flutter_test/flutter_test.dart';
import 'package:super_editor/src/infrastructure/composing_enter.dart';
import 'package:web/web.dart' as web;

void main() {
  test('Safari accent confirmation neither inserts text nor reaches the IME element while focused', () {
    final guard = ComposingEnter();
    final input = web.HTMLTextAreaElement();
    web.document.body!.append(input);
    addTearDown(() {
      guard.setFocused(false);
      input.remove();
    });
    var actions = 0;
    input.addEventListener(
        'keydown',
        ((web.KeyboardEvent event) {
          actions++;
        }).toJS);

    bool dispatch(String key) => input.dispatchEvent(web.KeyboardEvent(
          'keydown',
          web.KeyboardEventInit(code: 'Enter', key: key, cancelable: true, bubbles: true),
        ));

    guard.setFocused(true);
    expect(dispatch('´\r'), isFalse);
    expect(actions, 0);
    expect(dispatch('Enter'), isTrue);
    expect(actions, 1);
    guard.setFocused(false);
    expect(dispatch('´\r'), isTrue);
    expect(actions, 2);
  });
}
