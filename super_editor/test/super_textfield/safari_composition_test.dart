import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_editor/src/infrastructure/platforms/platform.dart';
import 'package:super_editor/super_editor.dart';

void main() {
  for (final web in [true, false]) {
    testWidgets('preserves dead-key composition on ${web ? "web" : "native"}', (tester) async {
      debugIsWebOverride = web ? WebPlatformOverride.web : WebPlatformOverride.native;
      final controller = ImeAttributedTextEditingController(
        controller: AttributedTextEditingController(
          text: AttributedText('caf'),
          selection: const TextSelection.collapsed(offset: 3),
        ),
      );
      addTearDown(() {
        controller.detachFromIme();
        controller.dispose();
        debugIsWebOverride = null;
      });
      controller.attachToImeWithConfig(const TextInputConfiguration());
      await tester.pump();
      tester.testTextInput.log.clear();

      controller.updateEditingValueWithDeltas(const [
        TextEditingDeltaInsertion(
          oldText: 'caf',
          textInserted: "'",
          insertionOffset: 3,
          selection: TextSelection(baseOffset: 3, extentOffset: 4),
          composing: TextRange(start: 3, end: 4),
        ),
      ]);
      await tester.pump();
      final updates = tester.testTextInput.log.where((call) => call.method == 'TextInput.setEditingState');
      expect(updates, web ? isEmpty : isNotEmpty);
      expect(controller.text.toPlainText(), "caf'");

      controller.updateEditingValueWithDeltas(const [
        TextEditingDeltaReplacement(
          oldText: "caf'",
          replacementText: 'é',
          replacedRange: TextRange(start: 3, end: 4),
          selection: TextSelection.collapsed(offset: 4),
          composing: TextRange.empty,
        ),
      ]);
      expect(controller.text.toPlainText(), 'café');
      expect(controller.composingRegion, TextRange.empty);

      tester.testTextInput.log.clear();
      controller.selection = const TextSelection.collapsed(offset: 2);
      await tester.pump();
      expect(tester.testTextInput.log.where((call) => call.method == 'TextInput.setEditingState').last.arguments,
          containsPair('selectionBase', 2));
      controller.clearText();
      await tester.pump();
      expect(tester.testTextInput.log.where((call) => call.method == 'TextInput.setEditingState').last.arguments,
          containsPair('text', ''));
      controller.updateEditingValueWithDeltas(const [
        TextEditingDeltaInsertion(
          oldText: '',
          textInserted: 'a',
          insertionOffset: 0,
          selection: TextSelection.collapsed(offset: 1),
          composing: TextRange.empty,
        ),
      ]);
      expect(controller.text.toPlainText(), 'a');
    });
  }
  for (final changeText in [true, false]) {
    testWidgets('sends ${changeText ? "text" : "composing"} corrections during composition', (tester) async {
      debugIsWebOverride = WebPlatformOverride.web;
      final inner = AttributedTextEditingController(
        text: AttributedText('caf'),
        selection: const TextSelection.collapsed(offset: 3),
      );
      final controller = ImeAttributedTextEditingController(controller: inner);
      addTearDown(() {
        controller.detachFromIme();
        controller.dispose();
        debugIsWebOverride = null;
      });
      controller.attachToImeWithConfig(const TextInputConfiguration());
      await tester.pump();
      tester.testTextInput.log.clear();
      var corrected = false;
      inner.addListener(() {
        if (corrected || inner.text.toPlainText() != "caf'") return;
        corrected = true;
        if (changeText) {
          inner.replace(
            newText: AttributedText('C'),
            from: 0,
            to: 1,
            newSelection: inner.selection,
            newComposingRegion: inner.composingRegion,
          );
        } else {
          inner.composingRegion = TextRange.empty;
        }
      });
      controller.updateEditingValueWithDeltas(const [
        TextEditingDeltaInsertion(
          oldText: 'caf',
          textInserted: "'",
          insertionOffset: 3,
          selection: TextSelection(baseOffset: 3, extentOffset: 4),
          composing: TextRange(start: 3, end: 4),
        ),
      ]);
      await tester.pump();
      final sent = tester.testTextInput.log.where((call) => call.method == 'TextInput.setEditingState');
      expect(sent, isNotEmpty);
      expect(sent.last.arguments, changeText ? containsPair('text', "Caf'") : containsPair('composingBase', -1));
    });
  }
}
