import 'package:flutter/services.dart';

/// Feedback tátil leve para interações (sons removidos).
class TapFeedback {
  /// Apenas vibração leve (selectionClick); sem som.
  static void tap() {
    HapticFeedback.selectionClick();
  }
}
