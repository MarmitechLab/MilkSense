import 'dart:async';

import '../domain/estado_ordenha.dart';
import '../domain/regras_ordenha.dart';
import '../models/leitura_ordenha.dart';
import '../models/sessao_ordenha.dart';
import 'historico_storage.dart';
import 'ordenha_source.dart';

/// Mantém o estado ao vivo e o histórico de sessões.
class OrdenhaRepository {
  OrdenhaRepository({
    required this.source,
    this.storage,
    List<SessaoOrdenha> historicoInicial = const <SessaoOrdenha>[],
  }) {
    _historico.addAll(historicoInicial);
    _subscription = source.leituras.listen(_onLeitura);
    final Stream<bool>? conexao = source.conexao;
    if (conexao != null) {
      // Fontes com MQTT começam "Desconectado" até o broker aceitar.
      _conectado = false;
      _conexaoSub = conexao.listen(setConectado);
    }
  }

  final OrdenhaSource source;
  final HistoricoStorage? storage;

  late final StreamSubscription<LeituraOrdenha> _subscription;
  final StreamController<EstadoOrdenha> _estados =
      StreamController<EstadoOrdenha>.broadcast();

  StreamSubscription<bool>? _conexaoSub;

  final List<SessaoOrdenha> _historico = <SessaoOrdenha>[];
  final Map<String, double> _ultimosLitros = <String, double>{};

  LeituraOrdenha? _atual;
  DateTime? _inicioSessao;
  bool _conectado = true;

  /// Stream de estados para as telas.
  Stream<EstadoOrdenha> get estados => _estados.stream;

  /// Estado atual consolidado.
  EstadoOrdenha get estado => EstadoOrdenha(
        atual: _atual,
        historico: List<SessaoOrdenha>.unmodifiable(_historico),
        conectado: _conectado,
      );

  /// Histórico completo, mais recente primeiro.
  List<SessaoOrdenha> get historico =>
      List<SessaoOrdenha>.unmodifiable(_historico);

  /// Sessões de uma vaca específica (ex.: `Mimosa`).
  List<SessaoOrdenha> sessoesDaVaca(String nome) {
    return _historico.where((SessaoOrdenha s) => s.vaca == nome).toList();
  }

  /// Atualiza o status de conexão com a fonte de dados.
  ///
  /// Ao ficar offline, a leitura atual é limpa: sem dados reais, a UI volta
  /// para o estado de espera em vez de exibir dados fictícios.
  void setConectado(bool conectado) {
    if (_conectado == conectado) return;
    _conectado = conectado;
    if (!conectado) {
      _atual = null;
      _inicioSessao = null;
      _ultimosLitros.clear();
    }
    _emitir();
  }

  /// Carrega o histórico persistido, substituindo o atual.
  Future<void> carregarHistorico() async {
    final HistoricoStorage? storageAtual = storage;
    if (storageAtual == null) return;

    final List<SessaoOrdenha> carregadas = await storageAtual.carregar();
    _historico
      ..clear()
      ..addAll(carregadas);
    _emitir();
  }

  /// Finaliza a ordenha atual e registra a sessão no histórico.
  ///
  /// Retorna a sessão criada ou `null` se não houver leitura válida.
  Future<SessaoOrdenha?> finalizar() async {
    final LeituraOrdenha? leitura = _atual;
    if (leitura == null || leitura.litros <= 0) return null;

    final SessaoOrdenha sessao = _novaSessao(leitura, inicio: _inicioSessao);
    _historico.insert(0, sessao);
    _atual = null;
    _inicioSessao = null;
    await storage?.salvar(_historico);
    await source.finalizar();
    _emitir();
    return sessao;
  }

  void _onLeitura(LeituraOrdenha leitura) {
    if (leitura.vaca.isEmpty) {
      // Firmware finalizou (leitura vazia). Se havia uma ordenha ativa,
      // encerra a sessão no histórico (ex.: saída da vaca / botão do Wokwi).
      final LeituraOrdenha? ativa = _atual;
      if (ativa != null && ativa.litros > 0) {
        _historico.insert(
          0,
          _novaSessao(
            ativa,
            inicio: _inicioSessao,
            fim: leitura.timestamp ?? DateTime.now(),
          ),
        );
        _persistirHistorico();
      }
      _atual = null;
      _inicioSessao = null;
      _emitir();
      return;
    }

    final bool alerta = leitura.alerta ||
        RegrasOrdenha.houveQueda(
          litros: leitura.litros,
          litrosAnterior: _ultimosLitros[leitura.vaca],
        );

    _ultimosLitros[leitura.vaca] = leitura.litros;
    // Nova ordenha começa na primeira leitura de uma vaca diferente da atual.
    if (_atual == null || _atual!.vaca != leitura.vaca) {
      _inicioSessao = leitura.timestamp ?? DateTime.now();
    }
    _atual = leitura.copyWith(alerta: alerta);
    _emitir();
  }

  static SessaoOrdenha _novaSessao(
    LeituraOrdenha leitura, {
    DateTime? inicio,
    DateTime? fim,
  }) {
    final DateTime encerramento = fim ?? leitura.timestamp ?? DateTime.now();
    return SessaoOrdenha(
      vaca: leitura.vaca,
      litros: leitura.litros,
      racao: leitura.racao,
      lucro: leitura.lucro,
      inicio: inicio ?? encerramento,
      fim: encerramento,
    );
  }

  void _persistirHistorico() {
    final HistoricoStorage? storageAtual = storage;
    if (storageAtual != null) {
      unawaited(storageAtual.salvar(_historico));
    }
  }

  void _emitir() {
    if (_estados.isClosed) return;
    _estados.add(estado);
  }

  Future<void> dispose() async {
    await _conexaoSub?.cancel();
    await _subscription.cancel();
    await _estados.close();
    await source.dispose();
  }
}
