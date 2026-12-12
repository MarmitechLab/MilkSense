import 'package:flutter_test/flutter_test.dart';
import 'package:milksense/models/sessao_ordenha.dart';
import 'package:milksense/screens/historico_screen.dart';
import 'package:milksense/widgets/app_filter_chip.dart';

import '../helpers/test_harness.dart';

void main() {
  testWidgets('mostra resumo do dia e lista de sessões', (tester) async {
    final DateTime agora = DateTime.now();
    final harness = TestHarness(
      historico: <SessaoOrdenha>[
        sessao('Mimosa', 12.0, agora),
        sessao('Estrela', 8.2, agora.subtract(const Duration(hours: 1))),
        sessao('Mimosa', 11.5, agora.subtract(const Duration(days: 1))),
        sessao('Estrela', 8.0, agora.subtract(const Duration(days: 1, hours: 1))),
      ],
    );
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(harness.screen(const HistoricoScreen()));

    expect(find.text('Histórico da Ordenha'), findsOneWidget);
    expect(find.textContaining('Resumo do dia'), findsOneWidget);
    expect(find.text('12.0 L'), findsOneWidget);
    expect(find.text('8.2 L'), findsOneWidget);
    expect(find.text('11.5 L'), findsOneWidget);
    expect(find.text('8.0 L'), findsOneWidget);
  });

  testWidgets('filtra sessões por vaca', (tester) async {
    final DateTime agora = DateTime.now();
    final harness = TestHarness(
      historico: <SessaoOrdenha>[
        sessao('Mimosa', 12.0, agora),
        sessao('Estrela', 8.2, agora.subtract(const Duration(hours: 1))),
      ],
    );
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(harness.screen(const HistoricoScreen()));

    await tester.tap(find.widgetWithText(AppFilterChip, 'Mimosa'));
    await tester.pumpAndSettle();

    expect(find.text('12.0 L'), findsOneWidget);
    expect(find.text('8.2 L'), findsNothing);

    await tester.tap(find.widgetWithText(AppFilterChip, 'Estrela'));
    await tester.pumpAndSettle();

    expect(find.text('8.2 L'), findsOneWidget);
    expect(find.text('12.0 L'), findsNothing);
  });

  testWidgets('mostra estado vazio sem sessões', (tester) async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(harness.screen(const HistoricoScreen()));

    expect(find.text('Nenhuma ordenha registrada ainda'), findsOneWidget);
  });
}
