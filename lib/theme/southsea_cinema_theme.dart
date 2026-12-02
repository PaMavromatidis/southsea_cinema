import 'package:material_ui/material_ui.dart';
import 'package:southsea_cinema/constants.dart';

class SouthseaCinemaTheme {
  static const Color _lightBackground = Color(0xFFF4F5F7);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightForeground = Color(0xFF1B1E28);
  static const Color _lightBrand = Color(0xFF176B83);

  static final ThemeData dark = ThemeData.dark().copyWith(
    scaffoldBackgroundColor: cinemaBackground,
    colorScheme: ColorScheme.fromSeed(
      seedColor: cinemaBrand,
      brightness: Brightness.dark,
      primary: cinemaBrand,
      surface: cinemaSurface,
    ),
    appBarTheme: _appBarTheme(
      backgroundColor: cinemaSurface,
      iconColor: cinemaBrand,
      titleTextStyle: cinemaHeaderStyle,
    ),
  );

  static final ThemeData light = ThemeData.light().copyWith(
    scaffoldBackgroundColor: _lightBackground,
    colorScheme: ColorScheme.fromSeed(
      seedColor: cinemaBrand,
      brightness: Brightness.light,
      primary: cinemaBrand,
      surface: _lightSurface,
    ),
    appBarTheme: _appBarTheme(
      backgroundColor: _lightSurface,
      iconColor: _lightBrand,
      titleTextStyle: const TextStyle(
        color: _lightForeground,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    ),
  );

  static AppBarTheme _appBarTheme({
    required Color backgroundColor,
    required Color iconColor,
    required TextStyle titleTextStyle,
  }) {
    return AppBarTheme(
      backgroundColor: backgroundColor,
      iconTheme: IconThemeData(color: iconColor),
      titleTextStyle: titleTextStyle,
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    );
  }
}
