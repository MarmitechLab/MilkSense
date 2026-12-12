import 'package:flutter_test/flutter_test.dart';
import 'package:milksense/services/mqtt_ordenha_source.dart';
import 'package:milksense/services/mqtt_service.dart';

import '../helpers/fake_mqtt_client.dart';
import '../helpers/test_harness.dart';

void main() {
  testWidgets(
      'roteiro fase 5: Mimosa, finalizar, Estrela, queda e desconexão',
      (tester) async {
    final FakeMqttClientAdapter mqttFake = FakeMqttClientAdapter();
    final MqttService mqtt = MqttService(client: mqttFake);
    final MqttOrdenhaSource source = MqttOrdenhaSource(
      mqtt: mqtt,
      autoConectar: false,
    );
    final TestHarness harness = TestHarness(fonte: source);
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    // 1. Início: sem broker, badge Desconectado.
    expect(find.text('Desconectado'), findsOneWidget);

    // 2. Conexão com o broker.
    await source.conectar();
    await tester.pump();
    await tester.pump();
    expect(find.text('Conectado'), findsOneWidget);

    // 3. Telemetria da Mimosa (milksense/vaca).
    mqttFake.emitir(
      MqttService.topicoVaca,
      '{"vaca":"Mimosa","litros":12.0,"racao":3.5,"lucro":24.25,"alerta":false}',
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Mimosa'), findsOneWidget);
    expect(find.text('12.0 L'), findsOneWidget);
    expect(find.text('Finalizar Ordenha'), findsOneWidget);

    // 4. Finalizar pelo app: sessão no histórico, toast, comando FINALIZAR.
    await tester.tap(find.text('Finalizar Ordenha'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(harness.repository.historico, hasLength(1));
    expect(find.text('Ordenha registrada no histórico!'), findsOneWidget);
    expect(find.text('Aproxime a vaca'), findsOneWidget);
    expect(
      mqttFake.publicadas.any((m) =>
          m.topico == MqttService.topicoComando && m.payload == 'FINALIZAR'),
      isTrue,
    );

    // Firmware confirma o FINALIZAR com a leitura vazia (pode vir uma
    // telemetria atrasada antes; o app ignora até essa confirmação).
    mqttFake.emitir(
      MqttService.topicoVaca,
      '{"vaca":"","litros":0.00,"racao":0.00,"lucro":0.00,"alerta":false}',
    );
    await tester.pump();
    await tester.pump();

    // 5. Nova ordenha da Mimosa, finalizada pelo Wokwi (saída do cartão):
    // o firmware publica leitura vazia e o app precisa limpar a tela.
    mqttFake.emitir(
      MqttService.topicoVaca,
      '{"vaca":"Mimosa","litros":12.0,"racao":3.5,"lucro":24.25,"alerta":false}',
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Mimosa'), findsOneWidget);

    mqttFake.emitir(
      MqttService.topicoVaca,
      '{"vaca":"","litros":0.00,"racao":0.00,"lucro":0.00,"alerta":false}',
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Mimosa'), findsNothing);
    expect(find.text('Aproxime a vaca'), findsOneWidget);

    // A finalização pelo Wokwi também registra a sessão no histórico.
    expect(harness.repository.historico, hasLength(2));
    expect(harness.repository.historico.first.vaca, 'Mimosa');
    expect(harness.repository.historico.first.litros, 12.0);

    // 6. Troca para a Estrela.
    mqttFake.emitir(
      MqttService.topicoVaca,
      '{"vaca":"Estrela","litros":8.0,"racao":2.4,"lucro":16.4,"alerta":false}',
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Estrela'), findsOneWidget);
    expect(find.text('8.0 L'), findsOneWidget);

    // 6. Queda > 30% na Mimosa dispara o alerta.
    mqttFake.emitir(
      MqttService.topicoVaca,
      '{"vaca":"Mimosa","litros":12.0,"racao":3.5,"lucro":24.25,"alerta":false}',
    );
    await tester.pump();
    await tester.pump();
    mqttFake.emitir(
      MqttService.topicoVaca,
      '{"vaca":"Mimosa","litros":7.5,"racao":3.5,"lucro":12.25,"alerta":false}',
    );
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('ALERTA'), findsOneWidget);

    // 7. Desconexão: badge Desconectado, tela limpa e SEM dados fictícios.
    mqttFake.cair();
    await tester.pump();
    await tester.pump();
    expect(find.text('Desconectado'), findsOneWidget);
    expect(find.text('Conectado'), findsNothing);
    expect(find.text('Mimosa'), findsNothing);
    expect(find.text('Aproxime a vaca'), findsOneWidget);

    // Deixa o toast expirar para não deixar timer pendente.
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
  });
}
