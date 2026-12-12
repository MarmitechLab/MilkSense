import 'package:flutter_test/flutter_test.dart';
import 'package:milksense/services/mqtt_service.dart';

import '../helpers/fake_mqtt_client.dart';

void main() {
  late FakeMqttClientAdapter fake;
  late MqttService service;

  setUp(() {
    fake = FakeMqttClientAdapter();
    service = MqttService(client: fake);
  });

  tearDown(() async {
    await service.dispose();
  });

  test('conecta e assina os tópicos de telemetria', () async {
    await service.conectar();

    expect(service.conectado, isTrue);
    expect(fake.conexoes, 1);
    expect(
      fake.topicosAssinados,
      <String>[MqttService.topicoVaca, MqttService.topicoAlerta],
    );
  });

  test('publica comando em milksense/comando quando conectado', () async {
    await service.conectar();

    final bool publicado = service.publicarComando('FINALIZAR');

    expect(publicado, isTrue);
    expect(fake.publicadas, hasLength(1));
    expect(fake.publicadas.single.topico, MqttService.topicoComando);
    expect(fake.publicadas.single.payload, 'FINALIZAR');
  });

  test('não publica comando quando desconectado', () {
    final bool publicado = service.publicarComando('FINALIZAR');

    expect(publicado, isFalse);
    expect(fake.publicadas, isEmpty);
  });

  test('encaminha mensagens recebidas para o stream do serviço', () async {
    await service.conectar();
    final Future<MqttMensagem> proxima = service.mensagens.first;

    fake.emitir(MqttService.topicoVaca, '{"vaca":"Mimosa","litros":12.0}');

    final MqttMensagem mensagem = await proxima;
    expect(mensagem.topico, MqttService.topicoVaca);
    expect(mensagem.payload, contains('Mimosa'));
  });

  test('reflete queda e reconexão no estado conectado', () async {
    await service.conectar();
    expect(service.conectado, isTrue);

    fake.cair();
    await pumpEventQueue();
    expect(service.conectado, isFalse);

    fake.reconectar();
    await pumpEventQueue();
    expect(service.conectado, isTrue);
  });

  test('falha de conexão propaga e mantém desconectado', () async {
    fake.falharConexao = true;

    await expectLater(
      service.conectar(),
      throwsA(isA<MqttServiceException>()),
    );

    expect(service.conectado, isFalse);
    expect(fake.desconectado, isTrue);
    expect(fake.topicosAssinados, isEmpty);
  });

  test('stream de conexão expõe as transições para o badge', () async {
    final Future<List<bool>> eventos = service.conexao.take(2).toList();

    await service.conectar();
    fake.cair();

    expect(await eventos, <bool>[true, false]);
  });

  test('dispose libera o cliente MQTT', () async {
    await service.conectar();

    await service.dispose();

    expect(fake.disposed, isTrue);
  });
}
