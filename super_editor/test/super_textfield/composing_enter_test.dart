import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_editor/src/infrastructure/platforms/platform.dart';
import 'package:super_editor/super_editor.dart';

void main() {
  for (final web in [true, false]) {
    testWidgets('Enter during composition before custom text field actions (web=$web)', (tester) async {
      debugIsWebOverride = web ? WebPlatformOverride.web : WebPlatformOverride.native;
      addTearDown(() => debugIsWebOverride = null);
      final focus = FocusNode();
      final controller = AttributedTextEditingController(text: AttributedText('caf´'));
      var submissions = 0;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SuperTextField(
        focusNode: focus,
        textController: controller,
        inputSource: TextInputSource.ime,
        keyboardHandlers: [
          ({required textFieldContext, required keyEvent}) {
            submissions++;
            return TextFieldKeyboardHandlerResult.handled;
          }
        ],
      ))));
      focus.requestFocus();
      await tester.pump();
      void enter(int ms) {
        focus.onKeyEvent!(
            focus,
            KeyDownEvent(
              physicalKey: PhysicalKeyboardKey.enter,
              logicalKey: LogicalKeyboardKey.enter,
              timeStamp: Duration(milliseconds: ms),
            ));
      }

      controller.composingRegion = const TextRange(start: 3, end: 4);
      enter(1);
      controller.composingRegion = TextRange.empty;
      focus.onKeyEvent!(
          focus,
          const KeyRepeatEvent(
            physicalKey: PhysicalKeyboardKey.enter,
            logicalKey: LogicalKeyboardKey.enter,
            timeStamp: Duration(milliseconds: 2),
          ));
      enter(1);
      expect(submissions, web ? 0 : 3);
      enter(3);
      expect(submissions, web ? 1 : 4);
      await tester.pumpWidget(const SizedBox());
      focus.dispose();
      controller.dispose();
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }

  testWidgets('Cmd+Enter reaches custom text field actions during composition', (tester) async {
    debugIsWebOverride = WebPlatformOverride.web;
    addTearDown(() => debugIsWebOverride = null);
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final controller = AttributedTextEditingController(text: AttributedText('녕'));
    addTearDown(controller.dispose);
    var enters = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SuperTextField(
      focusNode: focus,
      textController: controller,
      inputSource: TextInputSource.ime,
      keyboardHandlers: [
        ({required textFieldContext, required keyEvent}) {
          if (keyEvent is KeyDownEvent && keyEvent.logicalKey == LogicalKeyboardKey.enter) enters++;
          return TextFieldKeyboardHandlerResult.handled;
        }
      ],
    ))));
    focus.requestFocus();
    await tester.pump();
    controller.composingRegion = const TextRange(start: 0, end: 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(enters, 0);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.meta);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.meta);
    expect(enters, 1);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
