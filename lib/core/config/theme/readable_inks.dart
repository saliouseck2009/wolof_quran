import 'package:flutter/material.dart';

import 'app_color.dart';

/// Colours of the texts and icons laid on a surface.
///
/// The brand green, the error red and the outline are made to fill buttons
/// and borders: on the dark surfaces they are too dark to be read. In the
/// light theme these inks are the very same colours.
extension ReadableInks on ColorScheme {
  bool get _isDark => brightness == Brightness.dark;

  Color get primaryInk => _isDark ? tertiary : primary;

  Color get errorInk => _isDark ? AppColor.errorDark : error;

  /// An action that is there but not switched on, such as an empty bookmark.
  Color get quietInk => _isDark ? onSurfaceVariant : outline;
}
