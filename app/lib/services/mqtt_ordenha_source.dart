import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../domain/regras_ordenha.dart';
import '../models/leitura_ordenha.dart';
import 'mqtt_service.dart';
import 'ordenha_source.dart';

/// Fonte de dados real (T10): lê o MQTT e emite apenas leituras reais.
///
/// - Conectado: emite leituras dos tópicos `milksense/vaca` e
///   `milksense/alerta` e publica `FINALIZAR` em `milksense/comando`.
/// - Desconectado: não emite leitura nenhuma — o badge da UI recebe `false`
///   pelo stream de [conexao] e o app mostra o estado de espera (sem dados
///   fictícios).
class MqttOrdenhaSource implements OrdenhaSource {
  MqttOrdenhaSource({
    required this.mqtt,
    DateTime Function()? relogio,
    this.autoConectar = true,
    this.retryOnFailure = true,
    this.retryInterval = const Duration(seconds: 5),
  }) : _relogio = relogio ?? DateTime.now {
    _subMensagens = mqtt.mensagens.listen(_aoReceberMqtt);
    _subConexao = mqtt.conexao.listen(_aoMudarConexao);
    if (autoConectar) unawaited(conectar());
  }

  final MqttService mqtt;
  final DateTime Function() _relogio;

  /// Se `false`, a conexão fica sob controle do chamador (testes).
  final bool autoConectar;

  /// Se `true`, tenta reconectar no intervalo de [retryInterval] enquanto a
  /// conexão inicial não é aceita (ex.: rede ainda sem rota ao broker).
  final bool retryOnFailure;

  /// Intervalo entre tentativas de reconexão.
  final Duration retryInterval;

  final StreamController<LeituraOrdenha> _leituras =
      StreamController<LeituraOrdenha>.broadcast();
  final StreamController<bool> _conexao = StreamController<bool>.broadcast();

  StreamSubscription<MqttMensagem>? _subMensagens;
  StreamSubscription<bool>? _subConexao;
  Timer? _timerReconexao;

  /// Após publicar FINALIZAR, ignora telemetria atrasada até o firmware
  /// confirmar a limpeza com uma leitura vazia (ou estourar o tempo).
  bool _ignorarTelemetria = false;
  Timer? _timerIgnorarTelemetria;

  bool _conectado = false;
  bool? _estadoEmitido;
  bool _disposed = false;

  @override
  Stream<LeituraOrdenha> get leituras => _leituras.stream;

  @override
  Stream<bool>? get conexao => _conexao.stream;

  /// Estado atual da conexão com o broker.
  bool get conectado => _conectado;

  /// Conecta ao broker e atualiza o estado de conexão.
  Future<void> conectar() async {
    if (_disposed) return;
    try {
      await mqtt.conectar();
      _cancelarReconexao();
      _aoMudarConexao(true);
    } catch (erro) {
      _aoMudarConexao(false);
      if (retryOnFailure) _agendarReconexao();
      // ignore: avoid_print
      debugPrint('[mqtt] falha ao conectar: $erro');
    }
  }

  void _agendarReconexao() {
    _timerReconexao?.cancel();
    _timerReconexao = Timer(retryInterval, conectar);
  }

  void _cancelarReconexao() {
    _timerReconexao?.cancel();
    _timerReconexao = null;
  }

  void _aoMudarConexao(bool ativo) {
    if (_disposed || _conexao.isClosed) return;
    _conectado = ativo;
    if (!ativo) _cancelarEsperaDeLimpeza();
    // Evita eventos repetidos (ex.: conectar() e o stream do cliente).
    if (_estadoEmitido == ativo) return;
    _estadoEmitido = ativo;
    if (kDebugMode) debugPrint('[mqtt] conexao: $ativo');
    _conexao.add(ativo);
  }

  void _cancelarEsperaDeLimpeza() {
    _ignorarTelemetria = false;
    _timerIgnorarTelemetria?.cancel();
    _timerIgnorarTelemetria = null;
  }

  void _aoReceberMqtt(MqttMensagem mensagem) {
    if (!_conectado) return;
    final LeituraOrdenha? leitura = _parseLeitura(mensagem, _relogio());
    if (leitura == null) return;

    if (leitura.vaca.isEmpty) {
      // Firmware confirmou a finalização: volta a aceitar telemetria.
      _cancelarEsperaDeLimpeza();
    } else if (_ignorarTelemetria) {
      // Leitura publicada antes de o firmware processar o FINALIZAR.
      return;
    }

    if (!_leituras.isClosed) _leituras.add(leitura);
  }

  @override
  Future<void> finalizar() async {
    if (_conectado) {
      mqtt.publicarComando('FINALIZAR');
      // Evita que uma leitura atrasada recrie a sessão que o app acabou de
      // registrar. A espera termina na leitura vazia do firmware ou em 5 s.
      _ignorarTelemetria = true;
      _timerIgnorarTelemetria?.cancel();
      _timerIgnorarTelemetria = Timer(
        const Duration(seconds: 5),
        _cancelarEsperaDeLimpeza,
      );
    }
    if (!_leituras.isClosed) {
      _leituras.add(
        const LeituraOrdenha(vaca: '', litros: 0, racao: 0, lucro: 0),
      );
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _timerReconexao?.cancel();
    _cancelarEsperaDeLimpeza();
    await _subMensagens?.cancel();
    await _subConexao?.cancel();
    await mqtt.dispose();
    await _leituras.close();
    await _conexao.close();
  }

  static LeituraOrdenha? _parseLeitura(
    MqttMensagem mensagem,
    DateTime agora,
  ) {
    if (mensagem.topico != MqttService.topicoVaca &&
        mensagem.topico != MqttService.topicoAlerta) {
      return null;
    }

    Object? json;
    try {
      json = jsonDecode(mensagem.payload);
    } on FormatException {
      return null;
    }
    if (json is! Map<String, dynamic>) return null;

    final String vaca = (json['vaca'] as String? ?? json['nome'] as String?)
        ?.trim() ??
        '';
    if (vaca.isEmpty) {
      // Leitura vazia publicada pelo firmware após FINALIZAR: sinal de
      // limpar a tela (o app mantém a Home em "Aproxime a vaca").
      return LeituraOrdenha(
        vaca: '',
        litros: _asDouble(json['litros']),
        racao: _asDouble(json['racao']),
        lucro: _asDouble(json['lucro']),
        timestamp: agora,
      );
    }

    final double litros = _asDouble(json['litros']);
    final double racao = _asDouble(json['racao']);
    final double lucro = _asDouble(json['lucro']);
    final bool alerta = json['alerta'] == true ||
        mensagem.topico == MqttService.topicoAlerta;

    return LeituraOrdenha(
      vaca: vaca,
      litros: litros,
      racao: racao,
      lucro: lucro == 0
          ? RegrasOrdenha.calcularLucro(litros: litros, racao: racao)
          : lucro,
      alerta: alerta,
      timestamp: agora,
    );
  }

  static double _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}
