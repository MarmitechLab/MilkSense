/// Regras de negócio do MilkSense (Dart puro, sem Flutter).
abstract final class RegrasOrdenha {
  static const double precoLitroPadrao = 2.80;
  static const double precoRacaoKgPadrao = 2.50;
  static const double fatorQueda = 0.7;

  /// `lucro = (litros * preço do litro) - (ração * preço da ração)`.
  static double calcularLucro({
    required double litros,
    required double racao,
    double precoLitro = precoLitroPadrao,
    double precoRacaoKg = precoRacaoKgPadrao,
  }) {
    return (litros * precoLitro) - (racao * precoRacaoKg);
  }

  /// Alerta quando a produção atual cai mais de 30% em relação à anterior.
  ///
  /// Sem leitura anterior válida (`null` ou `<= 0`) não há alerta.
  static bool houveQueda({
    required double litros,
    required double? litrosAnterior,
    double fator = fatorQueda,
  }) {
    if (litrosAnterior == null || litrosAnterior <= 0) return false;
    return litros < litrosAnterior * fator;
  }
}
