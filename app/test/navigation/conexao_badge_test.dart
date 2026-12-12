import 'package:flutter_test/flutter_test.dart';
import 'package:milksense/services/fake_ordenha_source.dart';
import 'package:milksense/services/mqtt_ordenha_source.dart';
import 'package:milksense/services/mqtt_service.dart';

import '../helpers/fake_mqtt_client.dart';
import '../helpers/test_harness.dart';

void main() {
  testWidgets('badge mostra Desconectado sem broker e Conectado ao voltar',
      (tester) async {
    final FakeMqttClientAdapter mqttFake =
        FakeMqttClientAdapter(falharConexao: true);
    final MqttService mqtt = MqttService(client: mqttFake);
    final MqttOrdenhaSource source = MqttOrdenhaSource(
      mqtt: mqtt,
      fallback: FakeOrdenhaSource(autoIniciar: false),
      autoConectar: false,
      retryOnFailure: false,
    );
    final TestHarness harness = TestHarness(fonte: source);
    addTearDown(harness.dispose);
    harness.usarTelaDeCelular(tester);

    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    // Sem broker: fonte MQTT cai para o fallback e o badge avisa.
    expect(find.text('Desconectado'), findsOneWidget);
    expect(find.text('Conectado'), findsNothing);

    // Broker volta: reconexão reflete no badge.
    mqttFake.falharConexao = false;
    await source.conectar();
    await tester.pump();
    await tester.pump();

    expect(find.text('Conectado'), findsOneWidget);
    expect(find.text('Desconectado'), findsNothing);
  });
}
