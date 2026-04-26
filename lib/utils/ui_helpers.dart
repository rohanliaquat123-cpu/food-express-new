import 'package:flutter/material.dart';

class UIHelpers {
  UIHelpers._();

  // Spacing
  static const SizedBox verticalTiny = SizedBox(height: 4.0);
  static const SizedBox verticalSmall = SizedBox(height: 8.0);
  static const SizedBox verticalMedium = SizedBox(height: 16.0);
  static const SizedBox verticalLarge = SizedBox(height: 24.0);
  static const SizedBox verticalExtraLarge = SizedBox(height: 48.0);

  static const SizedBox horizontalTiny = SizedBox(width: 4.0);
  static const SizedBox horizontalSmall = SizedBox(width: 8.0);
  static const SizedBox horizontalMedium = SizedBox(width: 16.0);
  static const SizedBox horizontalLarge = SizedBox(width: 24.0);

  // Borders
  static final BorderRadius borderSmall = BorderRadius.circular(8.0);
  static final BorderRadius borderMedium = BorderRadius.circular(16.0);
  static final BorderRadius borderLarge = BorderRadius.circular(24.0);

  // Shadows
  static List<BoxShadow> softShadow(Color color) => [
        BoxShadow(
          color: color.withValues(alpha: 0.08),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  // Helper for consistent padding
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 16);
}
