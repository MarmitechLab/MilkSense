/// Sessão de ordenha concluída, persistida no histórico.
class SessaoOrdenha {
  const SessaoOrdenha({
    required this.vaca,
    required this.litros,
    required this.racao,
    required this.lucro,
    required this.inicio,
    this.fim,
  });

  final String vaca;
  final double litros;
  final double racao;
  final double lucro;
  final DateTime inicio;
  final DateTime? fim;

  factory SessaoOrdenha.fromJson(Map<String, dynamic> json) {
    return SessaoOrdenha(
      vaca: json['vaca'] as String? ?? '',
      litros: _asDouble(json['litros']),
      racao: _asDouble(json['racao']),
      lucro: _asDouble(json['lucro']),
      inicio:
          DateTime.tryParse(json['inicio']?.toString() ?? '') ?? DateTime.now(),
      fim: json['fim'] == null
          ? null
          : DateTime.tryParse(json['fim'].toString()),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'vaca': vaca,
        'litros': litros,
        'racao': racao,
        'lucro': lucro,
        'inicio': inicio.toIso8601String(),
        if (fim != null) 'fim': fim!.toIso8601String(),
      };

  @override
  bool operator ==(Object other) =>
      other is SessaoOrdenha &&
      other.vaca == vaca &&
      other.litros == litros &&
      other.racao == racao &&
      other.lucro == lucro &&
      other.inicio == inicio &&
      other.fim == fim;

  @override
  int get hashCode => Object.hash(vaca, litros, racao, lucro, inicio, fim);
}

double _asDouble(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
