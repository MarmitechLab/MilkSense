import 'dart:async';

/// Mensagem recebida ou publicada em um tópico MQTT.
class MqttMensagem {
  const MqttMensagem({required this.topico, required this.payload});

  final String topico;
  final String payload;

  @override
  String toString() => 'MqttMensagem($topico: $payload)';
}

/// Erro ao conectar/publicar no broker MQTT.
class MqttServiceException implements Exception {
  const MqttServiceException(this.mensagem);

  final String mensagem;

  @override
  String toString() => 'MqttServiceException: $mensagem';
}

/// Contrato mínimo de um cliente MQTT.
///
/// Permite injetar um cliente falso nos testes, sem abrir conexão de rede.
abstract interface class MqttClientAdapter {
  /// Conecta ao broker. Lança [MqttServiceException] em caso de falha.
  Future<void> conectar();

  /// Assina um tópico (QoS 1).
  void inscrever(String topico);

  /// Publica [payload] em [topico] (QoS 1).
  void publicar(String topico, String payload);

  /// Mensagens recebidas dos tópicos assinados.
  Stream<MqttMensagem> get mensagens;

  /// Estado da conexão: `true` conectado, `false` desconectado.
  Stream<bool> get conexao;

  /// Encerra a conexão, mantendo o cliente reutilizável.
  Future<void> desconectar();

  /// Libera os recursos definitivamente.
  Future<void> dispose();
}

/// Serviço MQTT do MilkSense.
///
/// Encapsula conexão, assinaturas e publicação usadas pelo app. A integração
/// com a ordenha (parse do JSON e fallback) fica em `MqttOrdenhaSource` (T10).
class MqttService {
  MqttService({required this.client}) {
    _subMensagens = client.mensagens.listen(_mensagens.add);
    _subConexao = client.conexao.listen((bool ativo) => _conectado = ativo);
  }

  static const String topicoVaca = 'milksense/vaca';
  static const String topicoAlerta = 'milksense/alerta';
  static const String topicoComando = 'milksense/comando';

  final MqttClientAdapter client;
  final StreamController<MqttMensagem> _mensagens =
      StreamController<MqttMensagem>.broadcast();

  late final StreamSubscription<MqttMensagem> _subMensagens;
  late final StreamSubscription<bool> _subConexao;

  bool _conectado = false;
  bool _disposed = false;

  /// Mensagens de `milksense/vaca` e `milksense/alerta`.
  Stream<MqttMensagem> get mensagens => _mensagens.stream;

  /// Estado da conexão para atualizar o badge da UI.
  Stream<bool> get conexao => client.conexao;

  /// Estado atual da conexão.
  bool get conectado => _conectado;

  /// Conecta ao broker e assina os tópicos de telemetria.
  Future<void> conectar() async {
    try {
      await client.conectar();
      client.inscrever(topicoVaca);
      client.inscrever(topicoAlerta);
      _conectado = true;
    } catch (_) {
      _conectado = false;
      await client.desconectar();
      rethrow;
    }
  }

  /// Publica um comando para o ESP32 (ex.: `FINALIZAR`).
  ///
  /// Retorna `false` quando não há conexão ativa.
  bool publicarComando(String comando) {
    if (!_conectado) return false;
    client.publicar(topicoComando, comando);
    return true;
  }

  /// Encerra conexão e libera os streams.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _subMensagens.cancel();
    await _subConexao.cancel();
    await client.dispose();
    await _mensagens.close();
  }
}
