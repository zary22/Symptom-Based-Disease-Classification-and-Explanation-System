import 'package:flutter/material.dart';

extension ColorOpacityExtension on Color {
  /// Provides a replacement for the deprecated [Color.withOpacity] API.
  ///
  /// This avoids precision loss by computing the alpha value explicitly.
  Color withOpacityValue(double opacity) {
    final alpha = (opacity * 255).round().clamp(0, 255);
    return withAlpha(alpha);
  }
}
