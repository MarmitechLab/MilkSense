/// Formatação de números no padrão da interface.
///
/// O design system usa vírgula decimal para dinheiro (`R$ 8,50`) e ponto para
/// unidades (`5.2 L`, `3.50 kg`).
abstract final class Formato {
  static String litros(double valor) => '${valor.toStringAsFixed(1)} L';

  static String racao(double valor) => '${valor.toStringAsFixed(2)} kg';

  static String reais(double valor) {
    final String texto = valor.toStringAsFixed(2).replaceAll('.', ',');
    return 'R\$ $texto';
  }

  static String precoPorLitro(double valor) => '${reais(valor)}/L';

  /// Rótulo relativo: `Hoje 08:00`, `Ontem 17:30` ou `10/12 08:00`.
  static String quando(DateTime? data, {DateTime? referencia}) {
    if (data == null) return '—';

    final DateTime ref = referencia ?? DateTime.now();
    final DateTime hoje = DateTime(ref.year, ref.month, ref.day);
    final DateTime dia = DateTime(data.year, data.month, data.day);
    final int diferenca = hoje.difference(dia).inDays;

    final String hora = '${_doisDigitos(data.hour)}:${_doisDigitos(data.minute)}';

    if (diferenca == 0) return 'Hoje $hora';
    if (diferenca == 1) return 'Ontem $hora';
    return '${_doisDigitos(data.day)}/${_doisDigitos(data.month)} $hora';
  }

  static String _doisDigitos(int valor) => valor.toString().padLeft(2, '0');
}
