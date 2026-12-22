@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_editor/src/infrastructure/composing_enter.dart';
import 'package:web/web.dart' as web;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  for (final (name, committed) in [('syllable', '녕'), ('letter', 'ㅋ'), ('vowel', 'ㅠ')]) {
    test('Chrome can send the committed Korean $name on the same Enter', () {
      final guard = ComposingEnter()..setFocused(true);
      addTearDown(() => guard.setFocused(false));
      const enter = KeyDownEvent(
        logicalKey: LogicalKeyboardKey.enter,
        physicalKey: PhysicalKeyboardKey.enter,
        timeStamp: Duration(milliseconds: 5),
      );

      web.window.dispatchEvent(web.CompositionEvent('compositionstart'));
      expect(guard.consumes(enter, composing: true), isTrue);
      web.window.dispatchEvent(web.CompositionEvent('compositionend', web.CompositionEventInit(data: committed)));
      expect(guard.consumes(enter, composing: false), isFalse);
    });
  }

  for (final (name, committed, sends) in [('Japanese', '日本', false), ('Korean', '녕', true)]) {
    test('Safari ${sends ? 'sends' : 'only accepts'} $name text on the Enter that follows compositionend', () {
      final guard = ComposingEnter();
      bool? consumed;
      // Distinct presses can share a DOM millisecond in a synchronous test.
      // Equal Flutter timestamps would simulate a replay instead.
      var pressNumber = 0;
      final flutter = ((web.KeyboardEvent _) {
        consumed = guard.consumes(
            KeyDownEvent(
              logicalKey: LogicalKeyboardKey.enter,
              physicalKey: PhysicalKeyboardKey.enter,
              timeStamp: Duration(milliseconds: ++pressNumber),
            ),
            composing: true);
      }).toJS;
      // Flutter handles keydown in window capture before the focused field.
      web.window.addEventListener('keydown', flutter, true.toJS);
      guard.setFocused(true);
      addTearDown(() {
        guard.setFocused(false);
        web.window.removeEventListener('keydown', flutter, true.toJS);
      });
      void press({required int keyCode}) => web.document.body!.dispatchEvent(web.KeyboardEvent(
            'keydown',
            web.KeyboardEventInit(code: 'Enter', key: 'Enter', keyCode: keyCode, cancelable: true, bubbles: true),
          ));

      web.window.dispatchEvent(web.CompositionEvent('compositionstart'));
      web.window.dispatchEvent(web.CompositionEvent('compositionend', web.CompositionEventInit(data: committed)));
      // The input method already handled this press, so its key code is 229.
      press(keyCode: 229);
      expect(consumed, !sends);
      press(keyCode: 13);
      expect(consumed, isFalse);
    });
  }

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

    bool dispatch(String key, {String code = 'Enter'}) => input.dispatchEvent(web.KeyboardEvent(
          'keydown',
          web.KeyboardEventInit(code: code, key: key, cancelable: true, bubbles: true),
        ));

    guard.setFocused(true);
    expect(dispatch('´\r'), isFalse);
    expect(dispatch('´\u0003', code: 'NumpadEnter'), isFalse);
    expect(actions, 0);
    expect(dispatch('Enter'), isTrue);
    expect(actions, 1);
    guard.setFocused(false);
    expect(dispatch('´\r'), isTrue);
    expect(actions, 2);
  });
}
