import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_editor/src/infrastructure/platforms/platform.dart';
import 'package:super_editor/super_editor.dart';

void main() {
  testWidgets('Web composition and replay skip document keyboard actions', (tester) async {
    debugIsWebOverride = WebPlatformOverride.web;
    addTearDown(() => debugIsWebOverride = null);
    final focus = FocusNode();
    final document = MutableDocument(nodes: [ParagraphNode(id: 'p', text: AttributedText('caf´'))]);
    final composer = MutableDocumentComposer();
    final editor = createDefaultDocumentEditor(document: document, composer: composer);
    var actions = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SuperEditor(editor: editor, focusNode: focus, keyboardActions: [
      ({required editContext, required keyEvent}) {
        if (keyEvent is KeyDownEvent) actions++;
        return ExecutionInstruction.haltExecution;
      }
    ]))));
    focus.requestFocus();
    await tester.pump();
    const end = DocumentPosition(nodeId: 'p', nodePosition: TextNodePosition(offset: 4));
    composer.setSelectionWithReason(const DocumentSelection.collapsed(position: end), SelectionReason.userInteraction);
    composer.setComposingRegion(
        const DocumentRange(start: DocumentPosition(nodeId: 'p', nodePosition: TextNodePosition(offset: 3)), end: end));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(actions, 0);
    composer.setComposingRegion(null);
    final primary = FocusManager.instance.primaryFocus!;
    void press(int ms) {
      primary.onKeyEvent!(
          primary,
          KeyDownEvent(
              physicalKey: PhysicalKeyboardKey.enter,
              logicalKey: LogicalKeyboardKey.enter,
              timeStamp: Duration(milliseconds: ms)));
    }

    press(0);
    await tester.pump();
    expect(actions, 0);
    press(1);
    await tester.pump();
    expect(actions, 1);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
