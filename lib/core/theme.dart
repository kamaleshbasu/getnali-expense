import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// samipe design tokens (see the Samipe design system artifact).
class Samipe {
  static const paper = Color(0xFFF5F8F6);
  static const surface = Color(0xFFFFFFFF);
  static const panel = Color(0xFFE9F1ED);
  static const track = Color(0xFFEDF3EE);
  static const ink = Color(0xFF1B2B27);
  static const muted = Color(0xFF6B7C76);
  static const subtle = Color(0xFF8A9A94);
  static const line = Color(0xFFDCE6E1);
  static const line2 = Color(0xFFC9D6D0);
  static const ctl = Color(0xFFB7C6BF);
  static const green = Color(0xFF50AC95);
  static const green700 = Color(0xFF2F7A68);
  static const green700Hover = Color(0xFF276353);
  static const green900 = Color(0xFF12332B);
  static const mint = Color(0xFF7FD3B3);
  static const mint100 = Color(0xFFE3F4EE);
  static const mint50 = Color(0xFFDDF3EA);
  static const mintBorder = Color(0xFF9FD3C2);
  static const coral = Color(0xFFEF7D5C);
  static const coral700 = Color(0xFFB5563C);
  static const coral50 = Color(0xFFFDEBE4);
  static const yellow = Color(0xFFF3C75B);
  static const yellow700 = Color(0xFF9A7A1E);
  static const yellow50 = Color(0xFFFBF3D9);
  static const red = Color(0xFFC94F3D);
  static const red50 = Color(0xFFF8E1DC);
  static const onDark = Color(0xFFEAF3ED);

  static const radiusMd = 10.0;
  static const radiusLg = 14.0;

  static TextStyle display([double size = 34]) => GoogleFonts.outfit(
        fontSize: size,
        fontWeight: FontWeight.w300,
        letterSpacing: -0.025 * size,
        height: 1.1,
        color: ink,
      );

  static TextStyle label({Color color = subtle}) => GoogleFonts.dmMono(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.96,
        color: color,
      );

  /// Amounts, dates, codes: DM Mono with tabular figures.
  static TextStyle data({double size = 13, Color color = ink, FontWeight? weight}) =>
      GoogleFonts.dmMono(
        fontSize: size,
        color: color,
        fontWeight: weight,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Samipe.green,
    brightness: Brightness.light,
  ).copyWith(
    primary: Samipe.green700,
    onPrimary: Colors.white,
    primaryContainer: Samipe.mint100,
    onPrimaryContainer: Samipe.green700,
    secondary: Samipe.green,
    onSecondary: Samipe.ink,
    secondaryContainer: Samipe.mint50,
    onSecondaryContainer: Samipe.ink,
    tertiary: Samipe.coral700,
    tertiaryContainer: Samipe.coral50,
    error: Samipe.red,
    errorContainer: Samipe.red50,
    surface: Samipe.surface,
    onSurface: Samipe.ink,
    onSurfaceVariant: Samipe.muted,
    outline: Samipe.ctl,
    outlineVariant: Samipe.line,
    surfaceContainerLowest: Samipe.surface,
    surfaceContainerLow: Samipe.paper,
    surfaceContainer: Samipe.paper,
    surfaceContainerHigh: Samipe.panel,
    surfaceContainerHighest: Samipe.track,
  );

  final text = GoogleFonts.hankenGroteskTextTheme().apply(
    bodyColor: Samipe.ink,
    displayColor: Samipe.ink,
  );
  final outfit = GoogleFonts.outfitTextTheme();

  final textTheme = text.copyWith(
    displayLarge: outfit.displayLarge?.copyWith(fontWeight: FontWeight.w300, color: Samipe.ink),
    displayMedium: outfit.displayMedium?.copyWith(fontWeight: FontWeight.w300, color: Samipe.ink),
    displaySmall: outfit.displaySmall?.copyWith(fontWeight: FontWeight.w300, color: Samipe.ink),
    headlineLarge: outfit.headlineLarge?.copyWith(fontWeight: FontWeight.w300, color: Samipe.ink),
    headlineMedium: outfit.headlineMedium?.copyWith(fontWeight: FontWeight.w300, color: Samipe.ink),
    headlineSmall: outfit.headlineSmall?.copyWith(fontWeight: FontWeight.w300, color: Samipe.ink),
    titleLarge: outfit.titleLarge?.copyWith(fontWeight: FontWeight.w500, color: Samipe.ink),
    titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
  );

  final hairline = const BorderSide(color: Samipe.line);
  final mdShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Samipe.radiusMd));

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Samipe.paper,
    textTheme: textTheme,
    dividerTheme: const DividerThemeData(color: Samipe.line, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: Samipe.paper,
      foregroundColor: Samipe.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w400, color: Samipe.ink),
      shape: Border(bottom: hairline),
    ),
    cardTheme: CardThemeData(
      color: Samipe.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Samipe.radiusLg),
        side: hairline,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Samipe.green700,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        shape: mdShape,
        textStyle: GoogleFonts.hankenGrotesk(fontSize: 14.5, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Samipe.ink,
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: Samipe.ctl),
        shape: mdShape,
        textStyle: GoogleFonts.hankenGrotesk(fontSize: 14.5, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: Samipe.green700, shape: mdShape),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Samipe.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Samipe.radiusMd),
        borderSide: const BorderSide(color: Samipe.ctl),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Samipe.radiusMd),
        borderSide: const BorderSide(color: Samipe.ctl),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Samipe.radiusMd),
        borderSide: const BorderSide(color: Samipe.green700, width: 2),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Samipe.surface,
      selectedColor: Samipe.mint100,
      side: const BorderSide(color: Samipe.ctl),
      shape: mdShape,
      labelStyle: GoogleFonts.hankenGrotesk(fontSize: 13.5, color: Samipe.ink),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Samipe.surface,
      indicatorColor: Samipe.mint100,
      surfaceTintColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? Samipe.green700 : Samipe.muted,
        ),
      ),
      labelTextStyle: WidgetStatePropertyAll(
        GoogleFonts.hankenGrotesk(fontSize: 12, fontWeight: FontWeight.w600, color: Samipe.ink),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: Samipe.green700,
      foregroundColor: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Samipe.radiusLg)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Samipe.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Samipe.radiusLg)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Samipe.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Samipe.radiusLg)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Samipe.green900,
      contentTextStyle: GoogleFonts.hankenGrotesk(color: Samipe.onDark),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Samipe.radiusMd)),
    ),
    listTileTheme: const ListTileThemeData(iconColor: Samipe.green700),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.white : Samipe.ctl,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Samipe.green700 : Samipe.panel,
      ),
    ),
  );
}
