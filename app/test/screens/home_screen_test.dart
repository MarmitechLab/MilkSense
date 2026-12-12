import 'package:flutter_test/flutter_test.dart';
import 'package:milksense/screens/home_screen.dart';
import 'package:milksense/widgets/alert_card.dart';

import '../helpers/test_harness.dart';

void main() {
  testWidgets('mostra a leitura ao vivo da Mimosa', (tester) async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(harness.screen(const HomeScreen()));

    await harness.emitir(tester, leitura('Mimosa', 5.2, racao: 3.5));

    expect(find.text('Mimosa'), findsOneWidget);
    expect(find.text('Ordenhando...'), findsOneWidget);
    expect(find.textContaining('Blue Card'), findsOneWidget);
    expect(find.text('5.2 L'), findsOneWidget);
    expect(find.text('3.50 kg'), findsOneWidget);
    expect(find.text(r'R$ 5,81'), findsOneWidget);
    expect(find.text('Finalizar Ordenha'), findsOneWidget);
    expect(find.byType(AlertCard), findsNothing);
  });

  testWidgets('mostra alerta quando a produção cai mais de 30%',
      (tester) async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(harness.screen(const HomeScreen()));

    await harness.emitir(tester, leitura('Mimosa', 12));
    await harness.emitir(tester, leitura('Mimosa', 7.5));

    expect(find.byType(AlertCard), findsOneWidget);
    expect(find.textContaining('ALERTA'), findsOneWidget);
  });

  testWidgets('finalizar ordenha registra no histórico e mostra toast',
      (tester) async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(harness.screen(const HomeScreen()));
    await harness.emitir(tester, leitura('Mimosa', 12));

    await tester.tap(find.text('Finalizar Ordenha'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(harness.repository.historico.length, 1);
    expect(find.text('Ordenha registrada no histórico!'), findsOneWidget);
    expect(find.text('Aproxime a vaca'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('aguarda quando não há leitura', (tester) async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(harness.screen(const HomeScreen()));

    expect(find.text('Aproxime a vaca'), findsOneWidget);
    expect(find.text('Aguardando'), findsOneWidget);
    expect(find.text('0.0 L'), findsOneWidget);
  });
}
