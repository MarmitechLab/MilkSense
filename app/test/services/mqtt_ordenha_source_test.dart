import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:milksense/models/leitura_ordenha.dart';
import 'package:milksense/services/fake_ordenha_source.dart';
import 'package:milksense/services/mqtt_ordenha_source.dart';
import 'package:milksense/services/mqtt_service.dart';
import 'package:milksense/services/ordenha_source.dart';

import '../helpers/fake_mqtt_client.dart';

/// Fallback rastreável: registra as chamadas de [finalizar]/[dispose].
class SpyFallback implements OrdenhaSource {
  final StreamController<LeituraOrdenha> _leituras =
      StreamController<LeituraOrdenha>.broadcast();
  final List<String> chamadas = <String>[];

  @override
  Stream<LeituraOrdenha> get leituras => _leituras.stream;

  @override
  Stream<bool>? get conexao => null;

  void emitir(LeituraOrdenha leitura) => _leituras.add(leitura);

  @override
  Future<void> finalizar() async => chamadas.add('finalizar');

  @override
  Future<void> dispose() async {
    chamadas.add('dispose');
    await _leituras.close();
  }
}

void main() {
  late FakeMqttClientAdapter mqttFake;
  late MqttService mqtt;
  late SpyFallback fallback;
  late MqttOrdenhaSource source;

  Future<void> montar({DateTime Function()? relogio}) async {
    source = MqttOrdenhaSource(
      mqtt: mqtt,
      fallback: fallback,
      relogio: relogio ?? () => DateTime.utc(2026, 12, 11, 8),
      autoConectar: false,
      retryOnFailure: false,
    );
  }

  setUp(() {
    mqttFake = FakeMqttClientAdapter();
    mqtt = MqttService(client: mqttFake);
    fallback = SpyFallback();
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

  test('desconectado: repassa as leituras do fallback', () async {
    mqttFake.falharConexao = true;
    await montar();
    await source.conectar();
    expect(source.conectado, isFalse);

    final Future<LeituraOrdenha> proxima = source.leituras.first;
    fallback.emitir(
      const LeituraOrdenha(
        vaca: 'Mimosa',
        litros: 11.2,
        racao: 3.6,
        lucro: 22.4,
      ),
    );

    final LeituraOrdenha leitura = await proxima;
    expect(leitura.vaca, 'Mimosa');
    expect(leitura.litros, 11.2);
    expect(leitura.timestamp, DateTime.utc(2026, 12, 11, 8));
  });

  test('conectado: leituras do fallback não passam', () async {
    await montar();
    await source.conectar();

    final List<LeituraOrdenha> recebidas = <LeituraOrdenha>[];
    final StreamSubscription<LeituraOrdenha> sub =
        source.leituras.listen(recebidas.add);

    fallback.emitir(
      const LeituraOrdenha(vaca: 'Mimosa', litros: 9, racao: 2, lucro: 20),
    );
    await pumpEventQueue();

    expect(recebidas, isEmpty);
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
    expect(fallback.chamadas, isEmpty);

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

  test('desconectado: finalizar chama o fallback sem publicar', () async {
    mqttFake.falharConexao = true;
    await montar();
    await source.conectar();

    final Future<LeituraOrdenha> limpeza = source.leituras.first;
    await source.finalizar();

    expect(mqttFake.publicadas, isEmpty);
    expect(fallback.chamadas, contains('finalizar'));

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

  test('MqttOrdenhaSource com fallback Fake em modo offline emite mock',
      () async {
    final FakeOrdenhaSource fake = FakeOrdenhaSource(
      autoIniciar: false,
      roteiro: <LeituraOrdenha>[
        const LeituraOrdenha(
          vaca: 'Mimosa',
          litros: 12,
          racao: 3.5,
          lucro: 24.8,
        ),
      ],
    );
    final FakeMqttClientAdapter falho = FakeMqttClientAdapter(
      falharConexao: true,
    );
    final MqttService offline = MqttService(client: falho);
    final MqttOrdenhaSource comMock = MqttOrdenhaSource(
      mqtt: offline,
      fallback: fake,
      autoConectar: false,
      retryOnFailure: false,
    );
    addTearDown(comMock.dispose);

    await comMock.conectar();
    final Future<LeituraOrdenha> proxima = comMock.leituras.first;
    fake.emitirProximo();

    final LeituraOrdenha leitura = await proxima;
    expect(leitura.vaca, 'Mimosa');
    expect(leitura.litros, 12);
  });
}
