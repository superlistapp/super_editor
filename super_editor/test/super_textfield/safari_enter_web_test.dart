@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_editor/src/infrastructure/composing_enter.dart';
import 'package:web/web.dart' as web;

void main() {
  test('a fast Enter after compositionend is a fresh press despite a stale Flutter range', () {
    final guard = ComposingEnter()..setFocused(true);
    addTearDown(() => guard.setFocused(false));
    bool enter(int ms) {
      // Flutter processes the press before later window keydown listeners.
      return guard.consumes(
          KeyDownEvent(
            logicalKey: LogicalKeyboardKey.enter,
            physicalKey: PhysicalKeyboardKey.enter,
            timeStamp: Duration(milliseconds: ms),
          ),
          composing: true);
    }

    web.window.dispatchEvent(web.CompositionEvent('compositionend', web.CompositionEventInit(data: 'é')));
    expect(enter(1), isFalse);
    web.window.dispatchEvent(web.CompositionEvent('compositionstart'));
    expect(enter(2), isTrue);
    web.window.dispatchEvent(web.CompositionEvent('compositionend', web.CompositionEventInit(data: '´')));
    expect(enter(2), isTrue);
  });

  test('Chrome can send the committed Korean syllable on the same Enter', () {
    final guard = ComposingEnter()..setFocused(true);
    addTearDown(() => guard.setFocused(false));
    const enter = KeyDownEvent(
      logicalKey: LogicalKeyboardKey.enter,
      physicalKey: PhysicalKeyboardKey.enter,
      timeStamp: Duration(milliseconds: 5),
    );

    web.window.dispatchEvent(web.CompositionEvent('compositionstart'));
    expect(guard.consumes(enter, composing: true), isTrue);
    web.window.dispatchEvent(web.CompositionEvent('compositionend', web.CompositionEventInit(data: '녕')));
    expect(guard.consumes(enter, composing: false), isFalse);
  });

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
