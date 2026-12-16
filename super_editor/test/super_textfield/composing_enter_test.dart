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
      void enter(int ms, {bool synthesized = false}) {
        focus.onKeyEvent!(
            focus,
            KeyDownEvent(
              physicalKey: PhysicalKeyboardKey.enter,
              logicalKey: LogicalKeyboardKey.enter,
              timeStamp: Duration(milliseconds: ms),
              synthesized: synthesized,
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
      enter(3, synthesized: true);
      expect(submissions, web ? 0 : 4);
      enter(4);
      expect(submissions, web ? 1 : 5);
      await tester.pumpWidget(const SizedBox());
      focus.dispose();
      controller.dispose();
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }
}
