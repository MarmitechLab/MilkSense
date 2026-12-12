import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:milksense/models/sessao_ordenha.dart';
import 'package:milksense/screens/grafico_screen.dart';

import '../helpers/test_harness.dart';

void main() {
  testWidgets('renderiza linha comparativa, donut e destaques',
      (tester) async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(harness.screen(const GraficoScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Produção vs Lucro'), findsOneWidget);
    expect(find.text('Mimosa vs Estrela (L/dia)'), findsOneWidget);
    expect(find.textContaining('Lucro por vaca'), findsOneWidget);
    // Sem histórico: estado vazio em vez de valores fictícios.
    expect(find.text('Sem dados na semana'), findsOneWidget);
    expect(find.textContaining('Vaca mais lucrativa'), findsNothing);
    expect(find.byType(LineChart), findsOneWidget);
    expect(find.byType(PieChart), findsOneWidget);

    // Estatísticas do mês pertencem ao detalhe da vaca (specs).
    expect(find.text('Total leite mês'), findsNothing);
    expect(find.text('Total lucro mês'), findsNothing);
    expect(find.text('Dias em alerta'), findsNothing);
  });

  testWidgets('usa dados do histórico quando disponível', (tester) async {
    final DateTime agora = DateTime.now();
    final harness = TestHarness(
      historico: <SessaoOrdenha>[
        sessao('Mimosa', 10.0, agora, racao: 1),
        sessao('Estrela', 4.0, agora.subtract(const Duration(hours: 2)), racao: 1),
      ],
    );
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(harness.screen(const GraficoScreen()));
    await tester.pumpAndSettle();

    expect(find.textContaining(r'R$ 34,20'), findsOneWidget);
  });
}
