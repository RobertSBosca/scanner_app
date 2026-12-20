import 'package:material_ui/material_ui.dart';

import 'default_dark.dart';
import 'default_light.dart';

enum AppTheme {
  standard,
  ember;

  ThemeData get light => this == ember ? _emberLight : defaultLightTheme;
  ThemeData get dark => this == ember ? _emberDark : defaultDarkTheme;

  static final _emberLight = _ember(Brightness.light);
  static final _emberDark = _ember(Brightness.dark);

  static ThemeData _ember(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFE55721),
        brightness: brightness,
        primary: dark ? const Color(0xFFFFAB79) : const Color(0xFFAA3900),
        surface: dark ? const Color(0xFF201410) : const Color(0xFFFFF8F3),
      ),
    );
  }
}
