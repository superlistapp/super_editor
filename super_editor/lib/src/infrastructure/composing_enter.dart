import 'package:flutter/services.dart';
import 'package:super_editor/src/infrastructure/platforms/platform.dart';

import 'package:super_editor/src/infrastructure/safari_enter_stub.dart'
    if (dart.library.js_interop) 'package:super_editor/src/infrastructure/safari_enter_web.dart';

/// Keeps the Enter that confirms an IME composition out of web keyboard actions.
class ComposingEnter {
  Duration? _confirmation;
  bool _afterCommit = false;
  void Function()? _stopListening;

  void setFocused(bool focused) {
    if (!CurrentPlatform.isWeb) return;
    if (focused) {
      _stopListening ??= listenForCompositionEnter((afterCommit) => _afterCommit = afterCommit);
    } else {
      _stopListening?.call();
      _stopListening = null;
      _afterCommit = false;
      _confirmation = null;
    }
  }

  bool consumes(KeyEvent event, {required bool composing}) {
    if (!CurrentPlatform.isWeb ||
        (event.logicalKey != LogicalKeyboardKey.enter && event.logicalKey != LogicalKeyboardKey.numpadEnter) ||
        event is KeyUpEvent) {
      return false;
    }

    // Firefox can replay the down after composition ends, even after the up.
    // Flutter may also synthesize a missing down when the IME took the real one.
    if (event is KeyDownEvent) {
      if (event.timeStamp == _confirmation) {
        return true;
      }
      _confirmation = (composing && !_afterCommit) || event.synthesized ? event.timeStamp : null;
      return _confirmation != null;
    }
    return composing || _confirmation != null;
  }
}
