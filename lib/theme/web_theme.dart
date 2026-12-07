// 5.2 Web design system (spec 038): the light "fog" and dark "abyss" tokens of
// design/redesign-2026-12/web. Kept apart from AppColors on purpose: that class holds the Sea glass
// palette the Android app uses. Web screens take colours only from WebPalette (Theme extension),
// never from literals.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The colours of one web theme.
@immutable
class WebPalette extends ThemeExtension<WebPalette> {
  const WebPalette({
    required this.bg,
    required this.sheet,
    required this.ink,
    required this.ink2,
    required this.rule,
    required this.fieldBorder,
    required this.blue,
    required this.blueTint,
    required this.lamp,
    required this.activeIcon,
    required this.onLamp,
    required this.night,
    required this.night2,
    required this.onNight,
    required this.button,
    required this.onButton,
    required this.heat,
    required this.shadow,
    required this.scrim,
    required this.warn,
  });

  /// Page background.
  final Color bg;

  /// Cards ("sheets") and the pill nav.
  final Color sheet;
  final Color ink;
  final Color ink2;

  /// Hairlines and tracks.
  final Color rule;

  /// The edge of a text field: at least 3 to 1 against every surface (WCAG 1.4.11), stronger than
  /// the boards' hairline.
  final Color fieldBorder;
  final Color blue;
  final Color blueTint;

  /// The lantern yellow: accent button, active icon, goal line.
  final Color lamp;

  /// Icon of the open tab on the filled pill: the lantern yellow on the dark pill of the light theme,
  /// a deeper amber on the pale pill of the dark theme (the boards' yellow reads at 1.4:1 there).
  final Color activeIcon;
  final Color onLamp;
  final Color night;
  final Color night2;
  final Color onNight;

  /// Primary button fill and its text.
  final Color button;
  final Color onButton;

  /// Four heat steps for the golden-hours grid, lightest first.
  final List<Color> heat;
  final Color shadow;

  /// The dim layer under the Dizzy overlay and dialogs.
  final Color scrim;

  /// Missed day and rejected states (never the only signal; always with an icon or word).
  final Color warn;

  static const WebPalette light = WebPalette(
    bg: Color(0xFFE6EDF3),
    sheet: Color(0xFFF8FAFC),
    ink: Color(0xFF0A1530),
    ink2: Color(0xFF4B5A75),
    rule: Color(0xFFCBD6E2),
    fieldBorder: Color(0xFF687A96),
    blue: Color(0xFF2243E6),
    blueTint: Color(0x172243E6),
    lamp: Color(0xFFFFB400),
    activeIcon: Color(0xFFFFB400),
    onLamp: Color(0xFF241800),
    night: Color(0xFF0A1530),
    night2: Color(0xFF16254A),
    onNight: Color(0xFFEAF0FF),
    button: Color(0xFF0A1530),
    onButton: Color(0xFFF8FAFC),
    heat: [Color(0xFFDDE6EF), Color(0xFFA9BDF5), Color(0xFF5C7BEF), Color(0xFF2243E6)],
    shadow: Color(0x590A1530),
    scrim: Color(0x990A1530),
    // Darker than the boards' B45309, which reads at 4.25:1 on the page.
    warn: Color(0xFFAD4F08),
  );

  static const WebPalette dark = WebPalette(
    bg: Color(0xFF050A16),
    sheet: Color(0xFF0B1326),
    ink: Color(0xFFEAF0FF),
    ink2: Color(0xFF93A3C4),
    rule: Color(0xFF1A2744),
    fieldBorder: Color(0xFF647699),
    blue: Color(0xFF8DA8FF),
    blueTint: Color(0x1F8DA8FF),
    lamp: Color(0xFFFFC83D),
    activeIcon: Color(0xFFB45309),
    onLamp: Color(0xFF241800),
    night: Color(0xFF0F1B38),
    night2: Color(0xFF18294F),
    onNight: Color(0xFFEAF0FF),
    button: Color(0xFFEAF0FF),
    onButton: Color(0xFF050A16),
    heat: [Color(0xFF111C34), Color(0xFF1F3A78), Color(0xFF3F68D6), Color(0xFF8DA8FF)],
    shadow: Color(0x99000000),
    scrim: Color(0xB3050A16),
    warn: Color(0xFFF59E0B),
  );

  static WebPalette of(BuildContext context) => Theme.of(context).extension<WebPalette>() ?? light;

  @override
  WebPalette copyWith({Color? bg}) => WebPalette(
    bg: bg ?? this.bg,
    sheet: sheet,
    ink: ink,
    ink2: ink2,
    rule: rule,
    fieldBorder: fieldBorder,
    blue: blue,
    blueTint: blueTint,
    lamp: lamp,
    activeIcon: activeIcon,
    onLamp: onLamp,
    night: night,
    night2: night2,
    onNight: onNight,
    button: button,
    onButton: onButton,
    heat: heat,
    shadow: shadow,
    scrim: scrim,
    warn: warn,
  );

  @override
  WebPalette lerp(ThemeExtension<WebPalette>? other, double t) {
    if (other is! WebPalette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return WebPalette(
      bg: mix(bg, other.bg),
      sheet: mix(sheet, other.sheet),
      ink: mix(ink, other.ink),
      ink2: mix(ink2, other.ink2),
      rule: mix(rule, other.rule),
      fieldBorder: mix(fieldBorder, other.fieldBorder),
      blue: mix(blue, other.blue),
      blueTint: mix(blueTint, other.blueTint),
      lamp: mix(lamp, other.lamp),
      activeIcon: mix(activeIcon, other.activeIcon),
      onLamp: mix(onLamp, other.onLamp),
      night: mix(night, other.night),
      night2: mix(night2, other.night2),
      onNight: mix(onNight, other.onNight),
      button: mix(button, other.button),
      onButton: mix(onButton, other.onButton),
      heat: [for (var i = 0; i < heat.length; i++) mix(heat[i], other.heat[i])],
      shadow: mix(shadow, other.shadow),
      scrim: mix(scrim, other.scrim),
      warn: mix(warn, other.warn),
    );
  }
}

/// Radii and spacing of the web boards.
class WebRadius {
  WebRadius._();

  static const double sheet = 24;
  static const double control = 12;
  static const double row = 14;
  static const double pill = 999;
}

class WebSpacing {
  WebSpacing._();

  /// Left and right gutter of the rail and the page (boards: 48 px).
  static const double gutter = 48;
  static const double gutterNarrow = 16;
  static const double railHeight = 88;
  static const double control = 44;
  static const double gap = 16;
}

/// Colours of the web drawings that are art, not UI tokens (the pearl).
class WebArt {
  WebArt._();

  static const Color pearlHighlight = Color(0xFFFFFFFF);
  static const Color pearlBody = Color(0xFFC6DAF5);
}

/// Font families bundled in assets/fonts (spec 038 research R1).
class WebFonts {
  WebFonts._();

  static const String display = 'Bricolage Grotesque';
  static const String body = 'Be Vietnam Pro';
}

/// Text styles of the web boards. Colours come from the theme, so they follow light and dark.
class WebType {
  WebType._();

  static TextStyle display(double size, {Color? color}) => TextStyle(
    fontFamily: WebFonts.display,
    fontSize: size,
    fontWeight: FontWeight.w700,
    letterSpacing: size * -0.025,
    height: 1.1,
    color: color,
    // The variable font's default cut is the 96 pt display one, whose gap between the dot and the
    // stem of "i" vanishes at small sizes ("DIsGret"). The optical size follows the text size, as
    // CSS does for the boards.
    fontVariations: [
      FontVariation('opsz', size.clamp(12, 96).toDouble()),
      const FontVariation('wght', 700),
    ],
  );

  static TextStyle body(double size, {FontWeight weight = FontWeight.w400, Color? color}) =>
      TextStyle(
        fontFamily: WebFonts.body,
        fontSize: size,
        fontWeight: weight,
        height: 1.45,
        color: color,
      );

  /// Timer and counters: equal-width digits so numbers do not jump.
  static TextStyle numbers(double size, {Color? color}) =>
      display(size, color: color).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

/// The Material themes of the web app.
class WebTheme {
  WebTheme._();

  static ThemeData light() => _build(Brightness.light, WebPalette.light);
  static ThemeData dark() => _build(Brightness.dark, WebPalette.dark);

  static ThemeData _build(Brightness brightness, WebPalette p) {
    final scheme = ColorScheme.fromSeed(seedColor: p.blue, brightness: brightness).copyWith(
      primary: p.button,
      onPrimary: p.onButton,
      secondary: p.lamp,
      onSecondary: p.onLamp,
      surface: p.sheet,
      onSurface: p.ink,
      outline: p.rule,
      error: p.warn,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.bg,
      canvasColor: p.bg,
      fontFamily: WebFonts.body,
      textTheme: _textTheme(p),
      extensions: [p],
      focusColor: p.blue,
      splashFactory: NoSplash.splashFactory,
      highlightColor: const Color(0x00000000),
      visualDensity: VisualDensity.standard,
      inputDecorationTheme: InputDecorationThemeData(
        border: _inputBorder(p.fieldBorder, 1.4),
        enabledBorder: _inputBorder(p.fieldBorder, 1.4),
        focusedBorder: _inputBorder(p.blue, 2),
        labelStyle: WebType.body(15, color: p.ink2),
        helperStyle: WebType.body(13, color: p.ink2),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        elevation: 0,
        systemOverlayStyle: brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(WebRadius.control),
    borderSide: BorderSide(color: color, width: width),
  );

  static TextTheme _textTheme(WebPalette p) => TextTheme(
    displayLarge: WebType.display(56, color: p.ink),
    headlineLarge: WebType.display(44, color: p.ink),
    headlineMedium: WebType.display(32, color: p.ink),
    headlineSmall: WebType.display(24, color: p.ink),
    titleLarge: WebType.display(20, color: p.ink),
    titleMedium: WebType.body(17, weight: FontWeight.w700, color: p.ink),
    titleSmall: WebType.body(15, weight: FontWeight.w600, color: p.ink),
    bodyLarge: WebType.body(16, color: p.ink),
    bodyMedium: WebType.body(15, color: p.ink),
    bodySmall: WebType.body(13, color: p.ink2),
    labelLarge: WebType.body(15, weight: FontWeight.w600, color: p.ink),
    labelMedium: WebType.body(13, weight: FontWeight.w500, color: p.ink2),
    labelSmall: WebType.body(12, weight: FontWeight.w500, color: p.ink2),
  );
}
