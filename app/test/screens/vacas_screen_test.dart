import 'package:flutter_test/flutter_test.dart';
import 'package:milksense/screens/vacas_screen.dart';

import '../helpers/test_harness.dart';

void main() {
  testWidgets('lista Mimosa e Estrela no formato do protótipo',
      (tester) async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(harness.screen(const VacasScreen()));

    expect(find.text('Vacas do Rebanho'), findsOneWidget);
    expect(find.text('2 vacas monitoradas via cartão RFID'), findsOneWidget);

    expect(find.text('Mimosa'), findsOneWidget);
    expect(find.text('UID 01:02:03:04'), findsOneWidget);
    expect(find.text('Blue Card'), findsOneWidget);
    expect(find.text('12.0 L'), findsOneWidget);
    expect(find.text('Alerta 30%'), findsOneWidget);

    expect(find.text('Estrela'), findsOneWidget);
    expect(find.text('UID 11:22:33:44'), findsOneWidget);
    expect(find.text('Green Card'), findsOneWidget);
    expect(find.text('8.0 L'), findsOneWidget);
    expect(find.text('Saudável'), findsOneWidget);
  });

  testWidgets('abre o detalhe ao tocar em uma vaca', (tester) async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(harness.screen(const VacasScreen()));

    await tester.tap(find.text('Mimosa'));
    await tester.pumpAndSettle();

    expect(find.text('Detalhe da Vaca'), findsOneWidget);
    expect(find.text('UID 01:02:03:04'), findsOneWidget);
  });
}
