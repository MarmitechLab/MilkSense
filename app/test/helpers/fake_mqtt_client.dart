import 'dart:async';

import 'package:milksense/services/mqtt_service.dart';

/// Cliente MQTT falso: registra chamadas e permite simular eventos de rede.
class FakeMqttClientAdapter implements MqttClientAdapter {
  FakeMqttClientAdapter({this.falharConexao = false});

  final StreamController<MqttMensagem> _mensagens =
      StreamController<MqttMensagem>.broadcast();
  final StreamController<bool> _conexao = StreamController<bool>.broadcast();

  final List<String> topicosAssinados = <String>[];
  final List<MqttMensagem> publicadas = <MqttMensagem>[];

  bool falharConexao;
  bool desconectado = false;
  bool disposed = false;
  int conexoes = 0;

  @override
  Future<void> conectar() async {
    if (falharConexao) {
      throw const MqttServiceException('broker fora do ar');
    }
    conexoes++;
    _conexao.add(true);
  }

  @override
  void inscrever(String topico) => topicosAssinados.add(topico);

  @override
  void publicar(String topico, String payload) {
    publicadas.add(MqttMensagem(topico: topico, payload: payload));
  }

  @override
  Stream<MqttMensagem> get mensagens => _mensagens.stream;

  @override
  Stream<bool> get conexao => _conexao.stream;

  @override
  Future<void> desconectar() async {
    desconectado = true;
    _conexao.add(false);
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await _mensagens.close();
    await _conexao.close();
  }

  /// Simula uma mensagem chegando do broker.
  void emitir(String topico, String payload) =>
      _mensagens.add(MqttMensagem(topico: topico, payload: payload));

  /// Simula a queda da conexão.
  void cair() => _conexao.add(false);

  /// Simula a reconexão.
  void reconectar() => _conexao.add(true);
}
