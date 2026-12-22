import 'package:flutter/services.dart';
import 'package:super_editor/src/infrastructure/platforms/platform.dart';

import 'package:super_editor/src/infrastructure/composition_enter_stub.dart'
    if (dart.library.js_interop) 'package:super_editor/src/infrastructure/composition_enter_web.dart';

/// Keeps the Enter that confirms an IME composition out of web keyboard actions.
class ComposingEnter {
  Duration? _confirmation;
  String? _committed;
  void Function()? _stopListening;

  void setFocused(bool focused) {
    if (!CurrentPlatform.isWeb) return;
    if (focused) {
      _stopListening ??= listenForCompositionEnter(_onCompositionChanged);
    } else {
      _stopListening?.call();
      _stopListening = null;
      _committed = null;
      _confirmation = null;
    }
  }

  void _onCompositionChanged(String? committed) {
    _committed = committed;
    // Chrome on macOS replays Return after committing the final Hangul
    // character. Let that replay submit the completed word in one press.
    if (_endsInHangul(committed)) {
      _confirmation = null;
    }
  }

  bool consumes(KeyEvent event, {required bool composing}) {
    if (!CurrentPlatform.isWeb ||
        (event.logicalKey != LogicalKeyboardKey.enter && event.logicalKey != LogicalKeyboardKey.numpadEnter) ||
        event is KeyUpEvent) {
      return false;
    }

    // Cmd+Enter never confirms a composition, and Chrome doesn't replay it.
    if (HardwareKeyboard.instance.isMetaPressed) {
      return false;
    }

    // Firefox can replay the down after composition ends, even after the up.
    if (event is KeyDownEvent) {
      if (event.timeStamp == _confirmation) {
        return true;
      }
      // Safari ends the composition before it sends the Enter that confirmed it.
      final confirms = _committed == null ? composing : isInputMethodKeyPress() && !_endsInHangul(_committed);
      _confirmation = confirms ? event.timeStamp : null;
      return confirms;
    }
    return composing || _confirmation != null;
  }

  /// Korean input methods commit on Enter and still pass the Enter on.
  bool _endsInHangul(String? text) {
    if (text == null || text.isEmpty) {
      return false;
    }
    final last = text.codeUnitAt(text.length - 1);
    return (last >= 0xAC00 && last <= 0xD7A3) || // Syllables, such as 녕.
        (last >= 0x3131 && last <= 0x318E) || // Single letters, such as ㅋ.
        (last >= 0x1100 && last <= 0x11FF); // Letters that combine into syllables.
  }
}
