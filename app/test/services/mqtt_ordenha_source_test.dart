import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:milksense/models/leitura_ordenha.dart';
import 'package:milksense/services/mqtt_ordenha_source.dart';
import 'package:milksense/services/mqtt_service.dart';

import '../helpers/fake_mqtt_client.dart';

void main() {
  late FakeMqttClientAdapter mqttFake;
  late MqttService mqtt;
  late MqttOrdenhaSource source;

  Future<void> montar({DateTime Function()? relogio}) async {
    source = MqttOrdenhaSource(
      mqtt: mqtt,
      relogio: relogio ?? () => DateTime.utc(2026, 12, 11, 8),
      autoConectar: false,
      retryOnFailure: false,
    );
  }

  setUp(() {
    mqttFake = FakeMqttClientAdapter();
    mqtt = MqttService(client: mqttFake);
  });

  tearDown(() async {
    await source.dispose();
  });

  test('conectado: emite a leitura JSON do tópico milksense/vaca', () async {
    await montar();
    await source.conectar();
    expect(source.conectado, isTrue);

    final Future<LeituraOrdenha> proxima = source.leituras.first;
    mqttFake.emitir(
      MqttService.topicoVaca,
      '{"vaca":"Mimosa","litros":12.0,"racao":3.5}',
    );

    final LeituraOrdenha leitura = await proxima;
    expect(leitura.vaca, 'Mimosa');
    expect(leitura.litros, 12.0);
    expect(leitura.racao, 3.5);
    expect(leitura.lucro, 12.0 * 2.8 - 3.5 * 2.5);
    expect(leitura.alerta, isFalse);
  });

  test('conectado: tópico de alerta força alerta=true', () async {
    await montar();
    await source.conectar();

    final Future<LeituraOrdenha> proxima = source.leituras.first;
    mqttFake.emitir(
      MqttService.topicoAlerta,
      '{"vaca":"Estrela","litros":8.0}',
    );

    final LeituraOrdenha leitura = await proxima;
    expect(leitura.vaca, 'Estrela');
    expect(leitura.alerta, isTrue);
  });

  test('desconectado: não emite leituras (sem dados fictícios)', () async {
    mqttFake.falharConexao = true;
    await montar();
    await source.conectar();
    expect(source.conectado, isFalse);

    final List<LeituraOrdenha> recebidas = <LeituraOrdenha>[];
    final StreamSubscription<LeituraOrdenha> sub =
        source.leituras.listen(recebidas.add);

    mqttFake.emitir(
      MqttService.topicoVaca,
      '{"vaca":"Mimosa","litros":12.0,"racao":3.5,"alerta":false}',
    );
    await pumpEventQueue();

    expect(recebidas, isEmpty);
    await sub.cancel();
  });

  test('não repete o mesmo estado de conexão', () async {
    await montar();
    final List<bool> estados = <bool>[];
    final StreamSubscription<bool> sub = source.conexao!.listen(estados.add);

    await source.conectar();
    await source.conectar();
    await pumpEventQueue();

    expect(estados, <bool>[true]);
    await sub.cancel();
  });

  test('falha na conexão propaga o estado desconectado', () async {
    mqttFake.falharConexao = true;
    await montar();

    final Future<bool> estado = source.conexao!.first;
    await source.conectar();

    expect(source.conectado, isFalse);
    expect(await estado, isFalse);
  });

  test('conectado: finalizar publica FINALIZAR e limpa a leitura', () async {
    await montar();
    await source.conectar();

    final Future<LeituraOrdenha> limpeza = source.leituras.first;
    await source.finalizar();

    expect(mqttFake.publicadas, hasLength(1));
    expect(mqttFake.publicadas.single.topico, MqttService.topicoComando);
    expect(mqttFake.publicadas.single.payload, 'FINALIZAR');

    final LeituraOrdenha vazia = await limpeza;
    expect(vazia.vaca, isEmpty);
    expect(vazia.litros, 0);
  });

  test('conectado: leitura vazia do firmware limpa a tela', () async {
    await montar();
    await source.conectar();

    final Future<LeituraOrdenha> proxima = source.leituras.first;
    mqttFake.emitir(
      MqttService.topicoVaca,
      '{"vaca":"","litros":0.00,"racao":0.00,"lucro":0.00,"alerta":false}',
    );

    final LeituraOrdenha leitura = await proxima;
    expect(leitura.vaca, isEmpty);
    expect(leitura.litros, 0);
  });

  test('finalizar ignora telemetria atrasada até a leitura vazia', () async {
    await montar();
    await source.conectar();

    final List<LeituraOrdenha> recebidas = <LeituraOrdenha>[];
    final StreamSubscription<LeituraOrdenha> sub =
        source.leituras.listen(recebidas.add);

    await source.finalizar();

    // Leitura publicada antes de o firmware processar o FINALIZAR.
    mqttFake.emitir(
      MqttService.topicoVaca,
      '{"vaca":"Mimosa","litros":12.0,"racao":3.5,"lucro":24.85}',
    );
    await pumpEventQueue();
    expect(recebidas.where((LeituraOrdenha l) => l.vaca.isNotEmpty), isEmpty);

    // Firmware confirma a limpeza: telemetria volta a ser aceita.
    mqttFake.emitir(
      MqttService.topicoVaca,
      '{"vaca":"","litros":0,"racao":0,"lucro":0}',
    );
    await pumpEventQueue();

    mqttFake.emitir(
      MqttService.topicoVaca,
      '{"vaca":"Estrela","litros":8.0,"racao":2.0}',
    );
    await pumpEventQueue();

    expect(recebidas.last.vaca, 'Estrela');
    await sub.cancel();
  });

  test('desconectado: finalizar limpa sem publicar comando', () async {
    mqttFake.falharConexao = true;
    await montar();
    await source.conectar();

    final Future<LeituraOrdenha> limpeza = source.leituras.first;
    await source.finalizar();

    expect(mqttFake.publicadas, isEmpty);

    final LeituraOrdenha vazia = await limpeza;
    expect(vazia.vaca, isEmpty);
  });

  test('JSON inválido é ignorado', () async {
    await montar();
    await source.conectar();

    final List<LeituraOrdenha> recebidas = <LeituraOrdenha>[];
    final StreamSubscription<LeituraOrdenha> sub =
        source.leituras.listen(recebidas.add);

    mqttFake.emitir(MqttService.topicoVaca, 'isso não é json');
    await pumpEventQueue();

    expect(recebidas, isEmpty);
    await sub.cancel();
  });
}
