import '../models/sessao_ordenha.dart';

/// Cálculos de produção usados nas telas de detalhe e gráficos.
abstract final class Producao {
  static const List<String> diasDaSemana = <String>[
    'Seg',
    'Ter',
    'Qua',
    'Qui',
    'Sex',
    'Sáb',
    'Dom',
  ];

  static double totalLitros(Iterable<SessaoOrdenha> sessoes) {
    return sessoes.fold<double>(
      0,
      (double total, SessaoOrdenha s) => total + s.litros,
    );
  }

  static double totalLucro(Iterable<SessaoOrdenha> sessoes) {
    return sessoes.fold<double>(
      0,
      (double total, SessaoOrdenha s) => total + s.lucro,
    );
  }

  static double media(Iterable<SessaoOrdenha> sessoes) {
    final List<SessaoOrdenha> lista = sessoes.toList();
    if (lista.isEmpty) return 0;
    return totalLitros(lista) / lista.length;
  }

  /// Soma de litros por dia nos últimos 7 dias (mais antigo primeiro).
  static List<double> ultimos7Dias(
    Iterable<SessaoOrdenha> sessoes, {
    DateTime? referencia,
  }) {
    final DateTime ref = referencia ?? DateTime.now();
    final DateTime hoje = DateTime(ref.year, ref.month, ref.day);
    final List<SessaoOrdenha> lista = sessoes.toList();

    return List<double>.generate(7, (int i) {
      final DateTime dia = hoje.subtract(Duration(days: 6 - i));
      return lista
          .where((SessaoOrdenha s) =>
              s.inicio.year == dia.year &&
              s.inicio.month == dia.month &&
              s.inicio.day == dia.day)
          .fold<double>(0, (double total, SessaoOrdenha s) => total + s.litros);
    });
  }

  /// Série de 7 dias de uma vaca. Sem histórico, retorna só zeros
  /// (a UI decide como apresentar o estado vazio).
  static List<double> serieDaSemana(
    String vaca,
    Iterable<SessaoOrdenha> historico, {
    DateTime? referencia,
  }) {
    return ultimos7Dias(
      historico.where((SessaoOrdenha s) => s.vaca == vaca),
      referencia: referencia,
    );
  }
}
