import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_harness.dart';

void main() {
  testWidgets('abre na Home e navega pelas quatro abas', (tester) async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    // Home inicial.
    expect(find.text('Aproxime a vaca'), findsOneWidget);

    // Histórico
    await tester.tap(find.byKey(const Key('nav-histórico')));
    await tester.pumpAndSettle();
    expect(find.text('Histórico da Ordenha'), findsOneWidget);

    // Vacas
    await tester.tap(find.byKey(const Key('nav-vacas')));
    await tester.pumpAndSettle();
    expect(find.text('Vacas do Rebanho'), findsOneWidget);

    // Gráfico
    await tester.tap(find.byKey(const Key('nav-gráfico')));
    await tester.pumpAndSettle();
    expect(find.text('Produção vs Lucro'), findsOneWidget);

    // Volta para Home.
    await tester.tap(find.byKey(const Key('nav-home')));
    await tester.pumpAndSettle();
    expect(find.text('Aproxime a vaca'), findsOneWidget);
  });
}
