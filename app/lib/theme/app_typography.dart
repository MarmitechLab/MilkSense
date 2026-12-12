import 'package:material_ui/material_ui.dart';

/// Tipografia oficial: Poppins para títulos/métricas, Roboto para corpo.
///
/// Os tamanhos seguem `specs/milksense_design_system.md`. Números usam
/// `tabularFigures` para não "tremerem" a cada atualização do MQTT.
abstract final class AppTypography {
  static const String displayFont = 'Poppins';
  static const String bodyFont = 'Roboto';

  static const List<FontFeature> _tabular = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static TextTheme textTheme() {
    return const TextTheme(
      // display-lg
      displayLarge: TextStyle(
        fontFamily: displayFont,
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 44 / 36,
        letterSpacing: -0.5,
        fontFeatures: _tabular,
      ),
      // display-lg-mobile
      displayMedium: TextStyle(
        fontFamily: displayFont,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 36 / 28,
        letterSpacing: -0.25,
        fontFeatures: _tabular,
      ),
      displaySmall: TextStyle(
        fontFamily: displayFont,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 36 / 28,
        letterSpacing: -0.25,
        fontFeatures: _tabular,
      ),
      // headline-lg
      headlineLarge: TextStyle(
        fontFamily: displayFont,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 28 / 22,
        letterSpacing: -0.2,
        fontFeatures: _tabular,
      ),
      // headline-md
      headlineMedium: TextStyle(
        fontFamily: displayFont,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 24 / 18,
        letterSpacing: 0,
        fontFeatures: _tabular,
      ),
      headlineSmall: TextStyle(
        fontFamily: displayFont,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 24 / 18,
        letterSpacing: 0,
        fontFeatures: _tabular,
      ),
      // title-md
      titleLarge: TextStyle(
        fontFamily: displayFont,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 22 / 16,
        letterSpacing: 0,
      ),
      titleMedium: TextStyle(
        fontFamily: displayFont,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 22 / 16,
        letterSpacing: 0,
      ),
      // body-md
      bodyLarge: TextStyle(
        fontFamily: bodyFont,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 20 / 14,
        letterSpacing: 0.1,
      ),
      bodyMedium: TextStyle(
        fontFamily: bodyFont,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 20 / 14,
        letterSpacing: 0.1,
      ),
      // body-sm
      bodySmall: TextStyle(
        fontFamily: bodyFont,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 16 / 12,
        letterSpacing: 0.2,
      ),
      // label-lg
      labelLarge: TextStyle(
        fontFamily: bodyFont,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 20 / 14,
        letterSpacing: 0.1,
      ),
      // label-sm
      labelSmall: TextStyle(
        fontFamily: bodyFont,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 14 / 11,
        letterSpacing: 0.3,
      ),
    );
  }

  /// Estilo para números de telemetria (garante algarismos tabulares).
  static TextStyle tabular(TextStyle base) {
    return base.copyWith(fontFeatures: _tabular);
  }
}
