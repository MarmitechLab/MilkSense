import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:milksense/theme/app_colors.dart';
import 'package:milksense/theme/app_theme.dart';
import 'package:milksense/widgets/alert_card.dart';
import 'package:milksense/widgets/app_card.dart';
import 'package:milksense/widgets/app_filter_chip.dart';
import 'package:milksense/widgets/metric_tile.dart';
import 'package:milksense/widgets/primary_button.dart';
import 'package:milksense/widgets/status_badge.dart';

Future<void> _pump(WidgetTester tester, Widget child) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  group('AppCard', () {
    testWidgets('mostra o conteúdo e dispara onTap', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        AppCard(
          onTap: () => taps++,
          child: const Text('conteudo'),
        ),
      );

      expect(find.text('conteudo'), findsOneWidget);
      await tester.tap(find.text('conteudo'));
      expect(taps, 1);
    });
  });

  group('StatusBadge', () {
    testWidgets('mostra o rótulo e o ponto de status', (tester) async {
      await _pump(tester, const StatusBadge(label: 'Conectado'));

      expect(find.text('Conectado'), findsOneWidget);
      expect(_containerWithColor(AppColors.primary), findsOneWidget);
      expect(_containerWithColor(AppColors.secondary), findsOneWidget);
    });
  });

  group('MetricTile', () {
    testWidgets('mostra valor, rótulo e subtítulo', (tester) async {
      await _pump(
        tester,
        const MetricTile(
          label: 'Leite',
          value: '5.2 L',
          subtitle: 'Meta: 12.0 L',
          icon: Icons.water_drop,
          accentColor: AppColors.milkBlue,
          iconBackground: AppColors.milkBlueContainer,
        ),
      );

      expect(find.text('Leite'), findsOneWidget);
      expect(find.text('5.2 L'), findsOneWidget);
      expect(find.text('Meta: 12.0 L'), findsOneWidget);
      expect(find.byIcon(Icons.water_drop), findsOneWidget);
    });
  });

  group('PrimaryButton', () {
    testWidgets('mostra rótulo e dispara onPressed', (tester) async {
      var pressed = 0;
      await _pump(
        tester,
        PrimaryButton(
          label: 'Finalizar Ordenha',
          icon: Icons.check_circle,
          onPressed: () => pressed++,
        ),
      );

      await tester.tap(find.text('Finalizar Ordenha'));
      expect(pressed, 1);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });
  });

  group('AlertCard', () {
    testWidgets('mostra título e mensagem de alerta', (tester) async {
      await _pump(
        tester,
        const AlertCard(
          title: 'ALERTA: Mimosa caiu mais de 30%!',
          message: 'Queda de 30% - Verificar saúde',
        ),
      );

      expect(find.textContaining('ALERTA'), findsOneWidget);
      expect(find.textContaining('Verificar saúde'), findsOneWidget);
      expect(find.byIcon(Icons.warning), findsOneWidget);
    });
  });

  group('AppFilterChip', () {
    testWidgets('muda de cor conforme seleção e dispara onTap', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        AppFilterChip(
          label: 'Mimosa',
          selected: false,
          dotColor: AppColors.milkBlue,
          onTap: () => taps++,
        ),
      );

      await tester.tap(find.text('Mimosa'));
      expect(taps, 1);

      expect(_containerWithColor(AppColors.surface), findsOneWidget);

      await _pump(
        tester,
        AppFilterChip(
          label: 'Mimosa',
          selected: true,
          dotColor: AppColors.milkBlue,
          onTap: () {},
        ),
      );
      expect(_containerWithColor(AppColors.primary), findsOneWidget);
      expect(_containerWithColor(AppColors.surface), findsNothing);
    });
  });
}

Finder _containerWithColor(Color color) {
  return find.byWidgetPredicate((Widget widget) {
    if (widget is! Container) return false;
    final Decoration? decoration = widget.decoration;
    return decoration is BoxDecoration && decoration.color == color;
  });
}
