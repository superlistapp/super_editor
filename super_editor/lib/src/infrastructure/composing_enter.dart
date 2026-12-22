import 'package:flutter/services.dart';
import 'package:super_editor/src/infrastructure/platforms/platform.dart';

import 'package:super_editor/src/infrastructure/composition_enter_stub.dart'
    if (dart.library.js_interop) 'package:super_editor/src/infrastructure/composition_enter_web.dart';

/// Keeps the Enter that confirms an IME composition out of web keyboard actions.
class ComposingEnter {
  Duration? _confirmation;
  bool _afterCommit = false;
  void Function()? _stopListening;

  void setFocused(bool focused) {
    if (!CurrentPlatform.isWeb) return;
    if (focused) {
      _stopListening ??= listenForCompositionEnter(_onCompositionChanged);
    } else {
      _stopListening?.call();
      _stopListening = null;
      _afterCommit = false;
      _confirmation = null;
    }
  }

  void _onCompositionChanged(String? committed) {
    _afterCommit = committed != null;
    // Chrome on macOS replays Return after committing the final Hangul
    // syllable. Let that replay submit the completed word in one press.
    if (committed != null && committed.isNotEmpty) {
      final last = committed.codeUnitAt(committed.length - 1);
      if (last >= 0xAC00 && last <= 0xD7A3) {
        _confirmation = null;
      }
    }
  }

  bool consumes(KeyEvent event, {required bool composing}) {
    if (!CurrentPlatform.isWeb ||
        (event.logicalKey != LogicalKeyboardKey.enter && event.logicalKey != LogicalKeyboardKey.numpadEnter) ||
        event is KeyUpEvent) {
      return false;
    }

    // Firefox can replay the down after composition ends, even after the up.
    if (event is KeyDownEvent) {
      if (event.timeStamp == _confirmation) {
        return true;
      }
      _confirmation = composing && !_afterCommit ? event.timeStamp : null;
      return _confirmation != null;
    }
    return composing || _confirmation != null;
  }
}
