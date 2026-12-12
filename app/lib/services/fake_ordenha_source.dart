import 'dart:async';

import '../domain/regras_ordenha.dart';
import '../models/leitura_ordenha.dart';
import 'ordenha_source.dart';

/// Fonte de dados simulada, usada enquanto o MQTT não está integrado.
///
/// Com [autoIniciar], percorre um roteiro de leituras a cada [intervalo],
/// alternando Mimosa e Estrela e incluindo uma queda para disparar o alerta.
class FakeOrdenhaSource implements OrdenhaSource {
  FakeOrdenhaSource({
    this.intervalo = const Duration(seconds: 2),
    this.autoIniciar = true,
    List<LeituraOrdenha>? roteiro,
    DateTime Function()? relogio,
  })  : _roteiro = roteiro ?? roteiroPadrao(),
        _relogio = relogio ?? DateTime.now;

  final Duration intervalo;
  final bool autoIniciar;
  final List<LeituraOrdenha> _roteiro;
  final DateTime Function() _relogio;

  final StreamController<LeituraOrdenha> _controller =
      StreamController<LeituraOrdenha>.broadcast();

  StreamSubscription<void>? _ticker;
  int _indice = 0;
  bool _disposed = false;

  @override
  Stream<LeituraOrdenha> get leituras {
    _garantirTicker();
    return _controller.stream;
  }

  /// Fonte sempre online (sem MQTT).
  @override
  Stream<bool>? get conexao => null;

  /// Emite uma leitura manualmente (útil em testes).
  void emitir(LeituraOrdenha leitura) {
    if (_controller.isClosed) return;
    _controller.add(leitura.copyWith(timestamp: _relogio()));
  }

  /// Emite a próxima leitura do roteiro.
  void emitirProximo() {
    if (_roteiro.isEmpty) return;
    emitir(_roteiro[_indice % _roteiro.length]);
    _indice++;
  }

  void _garantirTicker() {
    if (!autoIniciar || _ticker != null || _disposed) return;
    _ticker = Stream<void>.periodic(intervalo).listen((_) => emitirProximo());
  }

  @override
  Future<void> finalizar() async {
    emitir(const LeituraOrdenha(vaca: '', litros: 0, racao: 0, lucro: 0));
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await _ticker?.cancel();
    await _controller.close();
  }

  static List<LeituraOrdenha> roteiroPadrao() {
    return <LeituraOrdenha>[
      _leitura('Mimosa', 12.0, 3.5),
      _leitura('Mimosa', 11.2, 3.6),
      _leitura('Estrela', 8.0, 2.4),
      _leitura('Estrela', 8.3, 2.5),
      // Queda de mais de 30% em relação às leituras anteriores de Mimosa.
      _leitura('Mimosa', 7.5, 3.5),
    ];
  }

  static LeituraOrdenha _leitura(String vaca, double litros, double racao) {
    return LeituraOrdenha(
      vaca: vaca,
      litros: litros,
      racao: racao,
      lucro: RegrasOrdenha.calcularLucro(litros: litros, racao: racao),
    );
  }
}
