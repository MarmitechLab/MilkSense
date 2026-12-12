import '../models/leitura_ordenha.dart';
import '../models/sessao_ordenha.dart';

/// Estado observável que alimenta as telas.
class EstadoOrdenha {
  const EstadoOrdenha({
    this.atual,
    this.historico = const <SessaoOrdenha>[],
    this.conectado = true,
  });

  /// Leitura ao vivo atual (null quando aguardando uma vaca).
  final LeituraOrdenha? atual;

  /// Sessões concluídas, mais recentes primeiro.
  final List<SessaoOrdenha> historico;

  /// Indica se a fonte de dados (MQTT) está conectada.
  final bool conectado;

  EstadoOrdenha copyWith({
    LeituraOrdenha? atual,
    bool limparAtual = false,
    List<SessaoOrdenha>? historico,
    bool? conectado,
  }) {
    return EstadoOrdenha(
      atual: limparAtual ? null : (atual ?? this.atual),
      historico: historico ?? this.historico,
      conectado: conectado ?? this.conectado,
    );
  }
}
