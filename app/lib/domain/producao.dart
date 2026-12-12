import '../models/sessao_ordenha.dart';

/// Cálculos de produção usados nas telas de detalhe e gráficos.
abstract final class Producao {
  /// Série de demonstração usada quando ainda não há histórico.
  static const Map<String, List<double>> seriesDemo = <String, List<double>>{
    'Mimosa': <double>[12.0, 11.5, 12.3, 10.0, 12.0, 11.0, 12.0],
    'Estrela': <double>[8.0, 8.2, 7.8, 8.4, 8.0, 8.1, 8.0],
  };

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

  /// Série de 7 dias de uma vaca, caindo para dados de demonstração se vazia.
  static List<double> serieDaSemana(
    String vaca,
    Iterable<SessaoOrdenha> historico, {
    DateTime? referencia,
  }) {
    final List<double> serie = ultimos7Dias(
      historico.where((SessaoOrdenha s) => s.vaca == vaca),
      referencia: referencia,
    );

    final bool vazia = serie.every((double v) => v == 0);
    if (vazia) return seriesDemo[vaca] ?? List<double>.filled(7, 0);

    return serie;
  }
}
