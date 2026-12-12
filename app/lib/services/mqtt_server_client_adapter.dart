import 'dart:async';
import 'dart:convert';

import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

import 'mqtt_service.dart';

/// Adaptador do `mqtt_client` para o broker público do projeto.
///
/// Fica isolado do [MqttService] para que a lógica de negócio seja testada com
/// um cliente falso, sem rede.
class MqttServerClientAdapter implements MqttClientAdapter {
  MqttServerClientAdapter({
    String host = 'broker.hivemq.com',
    int port = 1883,
    String clientId = 'milksense_app',
  }) : _client = MqttServerClient.withPort(
          host,
          clientId,
          port,
          maxConnectionAttempts: 5,
        ) {
    _client
      ..logging(on: false)
      ..keepAlivePeriod = 20
      ..connectTimeoutPeriod = 10000
      ..autoReconnect = true
      ..resubscribeOnAutoReconnect = true
      ..connectionMessage = MqttConnectMessage()
          .withClientIdentifier(clientId)
          .startClean()
      ..onConnected = _aoConectar
      ..onDisconnected = _aoDesconectar
      ..onAutoReconnect = _aoDesconectar
      ..onAutoReconnected = _aoConectar;
  }

  final MqttServerClient _client;

  final StreamController<MqttMensagem> _mensagens =
      StreamController<MqttMensagem>.broadcast();
  final StreamController<bool> _conexao = StreamController<bool>.broadcast();

  StreamSubscription<List<MqttReceivedMessage<MqttMessage>>>? _updates;

  bool _conectado = false;
  bool _disposed = false;

  @override
  Stream<MqttMensagem> get mensagens => _mensagens.stream;

  @override
  Stream<bool> get conexao => _conexao.stream;

  @override
  Future<void> conectar() async {
    final MqttClientConnectionStatus? status = await _client.connect();
    final bool aceito =
        status?.returnCode == MqttConnectReturnCode.connectionAccepted &&
            _client.connectionStatus?.state == MqttConnectionState.connected;

    if (!aceito) {
      _client.disconnect();
      throw MqttServiceException(
        'Falha ao conectar em ${_client.server}:${_client.port} '
        '(${status?.returnCode}).',
      );
    }

    _updates ??= _client.updates?.listen(_aoReceber);
    _emitirConexao(true);
  }

  @override
  void inscrever(String topico) {
    _client.subscribe(topico, MqttQos.atLeastOnce);
  }

  @override
  void publicar(String topico, String payload) {
    final MqttClientPayloadBuilder builder = MqttClientPayloadBuilder()
      ..addString(payload);
    _client.publishMessage(topico, MqttQos.atLeastOnce, builder.payload!);
  }

  @override
  Future<void> desconectar() async {
    _client.disconnect();
    _emitirConexao(false);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _updates?.cancel();
    _client.disconnect();
    await _mensagens.close();
    await _conexao.close();
  }

  void _aoReceber(List<MqttReceivedMessage<MqttMessage>> recebidas) {
    for (final MqttReceivedMessage<MqttMessage> recebida in recebidas) {
      final MqttMessage mensagem = recebida.payload;
      if (mensagem is! MqttPublishMessage) continue;

      _mensagens.add(
        MqttMensagem(
          topico: recebida.topic,
          payload: utf8.decode(
            mensagem.payload.message,
            allowMalformed: true,
          ),
        ),
      );
    }
  }

  void _aoConectar() => _emitirConexao(true);

  void _aoDesconectar() => _emitirConexao(false);

  void _emitirConexao(bool ativo) {
    if (_conectado == ativo || _conexao.isClosed) return;
    _conectado = ativo;
    _conexao.add(ativo);
  }
}
