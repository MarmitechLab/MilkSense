import 'package:material_ui/material_ui.dart';

/// Paleta oficial do MilkSense, extraída de
/// `specs/milksense_design_system.md`.
abstract final class AppColors {
  // Marca
  static const Color primary = Color(0xFF2E7D32);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color secondary = Color(0xFFE8F5E9);
  static const Color onSecondary = Color(0xFF131E17);

  // Superfícies
  static const Color background = Color(0xFFF5F5F5);
  static const Color onBackground = Color(0xFF181D17);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF181D17);
  static const Color surfaceContainer = Color(0xFFEEF2E8);
  static const Color onSurfaceVariant = Color(0xFF434841);
  static const Color outline = Color(0xFF747970);
  static const Color outlineVariant = Color(0xFFE0E4DA);

  // Leite
  static const Color milkBlue = Color(0xFF1976D2);
  static const Color onMilkBlue = Color(0xFFFFFFFF);
  static const Color milkBlueContainer = Color(0xFFEBF1FF);
  static const Color onMilkBlueContainer = Color(0xFF001C3A);

  // Ração
  static const Color feedOrange = Color(0xFFF57C00);
  static const Color onFeedOrange = Color(0xFF181D17);
  static const Color feedOrangeText = Color(0xFFB85000);
  static const Color feedOrangeContainer = Color(0xFFFFF3E0);
  static const Color onFeedOrangeContainer = Color(0xFF3B1800);

  // Preço
  static const Color pricePurple = Color(0xFF7B1FA2);
  static const Color onPricePurple = Color(0xFFFFFFFF);
  static const Color pricePurpleContainer = Color(0xFFF3E5F5);
  static const Color onPricePurpleContainer = Color(0xFF2A003D);

  // Feedback
  static const Color success = Color(0xFF2E7D32);
  static const Color onSuccess = Color(0xFFFFFFFF);
  static const Color successContainer = Color(0xFFE8F5E9);
  static const Color onSuccessContainer = Color(0xFF002204);
  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFEDEA);
  static const Color onErrorContainer = Color(0xFF410002);

  // Sombra ambiente padrão dos cards.
  static const Color cardShadow = Color(0x0F181D17); // rgba(24,29,23,0.06)
  static const Color alertShadow = Color(0x1ABA1A1A); // rgba(186,26,26,0.10)
}
