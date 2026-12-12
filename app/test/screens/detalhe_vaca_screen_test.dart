import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:milksense/models/sessao_ordenha.dart';
import 'package:milksense/models/vaca.dart';
import 'package:milksense/screens/detalhe_vaca_screen.dart';

import '../helpers/test_harness.dart';

const Vaca _mimosa = Vaca(
  id: 'mimosa',
  nome: 'Mimosa',
  uid: '01:02:03:04',
  cartao: 'Blue Card',
);

void main() {
  testWidgets('mostra perfil, UID e gráfico de 7 dias', (tester) async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(
      harness.screen(const DetalheVacaScreen(vaca: _mimosa), scaffold: false),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mimosa'), findsOneWidget);
    expect(find.text('UID 01:02:03:04'), findsOneWidget);
    expect(find.text('Blue Card'), findsOneWidget);
    expect(find.text('Média diária'), findsOneWidget);
    expect(find.text('Produção (7 dias)'), findsOneWidget);
    expect(find.text('Total leite mês'), findsOneWidget);
    expect(find.text('0.0 L'), findsOneWidget);
    expect(find.text('Total lucro mês'), findsOneWidget);
    expect(find.text(r'R$ 0,00'), findsOneWidget);
    expect(find.text('Dias em alerta'), findsOneWidget);
    expect(find.text('0 dias'), findsOneWidget);

    for (int i = 0; i < 7; i++) {
      expect(find.byKey(Key('bar-$i')), findsOneWidget);
    }
  });

  testWidgets('mostra totais zerados sem histórico do mês', (tester) async {
    const Vaca estrela = Vaca(
      id: 'estrela',
      nome: 'Estrela',
      uid: '11:22:33:44',
      cartao: 'Green Card',
      metaLitros: 8.0,
    );
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(
      harness.screen(const DetalheVacaScreen(vaca: estrela), scaffold: false),
    );
    await tester.pumpAndSettle();

    expect(find.text('0.0 L'), findsOneWidget);
    expect(find.text(r'R$ 0,00'), findsOneWidget);
    expect(find.text('0 dias'), findsOneWidget);
  });

  testWidgets('usa as sessões do histórico para a média', (tester) async {
    final DateTime agora = DateTime.now();
    final harness = TestHarness(
      historico: <SessaoOrdenha>[
        sessao('Mimosa', 10.0, agora),
        sessao('Mimosa', 12.0, agora.subtract(const Duration(days: 1))),
      ],
    );
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(
      harness.screen(const DetalheVacaScreen(vaca: _mimosa), scaffold: false),
    );
    await tester.pumpAndSettle();

    expect(find.text('11.0 L'), findsOneWidget);
  });
}
