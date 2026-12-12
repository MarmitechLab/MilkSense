import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:milksense/theme/app_colors.dart';
import 'package:milksense/theme/app_theme.dart';
import 'package:milksense/theme/app_typography.dart';

import '../helpers/test_harness.dart';

void main() {
  group('AppTheme', () {
    test('expõe as cores-chave do design system', () {
      final ThemeData theme = AppTheme.light();

      expect(theme.colorScheme.primary, AppColors.primary);
      expect(theme.colorScheme.surface, AppColors.surface);
      expect(theme.colorScheme.error, AppColors.error);
      expect(theme.colorScheme.errorContainer, AppColors.errorContainer);
      expect(theme.scaffoldBackgroundColor, AppColors.background);
    });

    test('usa Poppins em títulos e Roboto no corpo', () {
      final TextTheme text = AppTheme.light().textTheme;

      expect(text.displayMedium!.fontFamily, AppTypography.displayFont);
      expect(text.headlineLarge!.fontFamily, AppTypography.displayFont);
      expect(text.titleMedium!.fontFamily, AppTypography.displayFont);
      expect(text.bodyMedium!.fontFamily, AppTypography.bodyFont);
      expect(text.labelLarge!.fontFamily, AppTypography.bodyFont);
    });

    test('aplica a escala tipográfica do design system', () {
      final TextTheme text = AppTheme.light().textTheme;

      expect(text.displayLarge!.fontSize, 36);
      expect(text.displayMedium!.fontSize, 28);
      expect(text.headlineLarge!.fontSize, 22);
      expect(text.headlineMedium!.fontSize, 18);
      expect(text.titleMedium!.fontSize, 16);
      expect(text.bodyMedium!.fontSize, 14);
      expect(text.bodySmall!.fontSize, 12);
      expect(text.labelSmall!.fontSize, 11);
    });

    test('cards usam cantos de 16px', () {
      final CardThemeData card = AppTheme.light().cardTheme;

      final RoundedRectangleBorder shape =
          card.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(16));
    });
  });

  testWidgets('o widget herda a fonte esperada do tema', (tester) async {
    final harness = TestHarness();
    addTearDown(harness.dispose);

    await tester.pumpWidget(harness.screen(const Text('teste')));

    final BuildContext context = tester.element(find.byType(Scaffold));
    final TextStyle? style = Theme.of(context).textTheme.headlineLarge;

    expect(style!.fontFamily, AppTypography.displayFont);
    expect(style.fontSize, 22);
  });
}
