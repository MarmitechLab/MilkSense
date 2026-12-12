/// Leitura enviada pelo ESP32 no tópico `milksense/vaca`.
///
/// O payload é tolerante a campos ausentes para não derrubar o app se o
/// firmware evoluir.
class LeituraOrdenha {
  const LeituraOrdenha({
    required this.vaca,
    required this.litros,
    required this.racao,
    required this.lucro,
    this.alerta = false,
    this.timestamp,
  });

  final String vaca;
  final double litros;
  final double racao;
  final double lucro;
  final bool alerta;
  final DateTime? timestamp;

  factory LeituraOrdenha.fromJson(Map<String, dynamic> json, {DateTime? agora}) {
    final Object? rawTimestamp = json['timestamp'] ?? json['ts'];
    final DateTime agoraAtual = agora ?? DateTime.now();
    DateTime? timestamp = agoraAtual;
    if (rawTimestamp != null) {
      timestamp = DateTime.tryParse(rawTimestamp.toString()) ?? agoraAtual;
    }

    return LeituraOrdenha(
      vaca: json['vaca'] as String? ?? '',
      litros: _asDouble(json['litros']),
      racao: _asDouble(json['racao']),
      lucro: _asDouble(json['lucro']),
      alerta: json['alerta'] as bool? ?? false,
      timestamp: timestamp,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'vaca': vaca,
        'litros': litros,
        'racao': racao,
        'lucro': lucro,
        'alerta': alerta,
        if (timestamp != null) 'timestamp': timestamp!.toIso8601String(),
      };

  LeituraOrdenha copyWith({
    String? vaca,
    double? litros,
    double? racao,
    double? lucro,
    bool? alerta,
    DateTime? timestamp,
  }) {
    return LeituraOrdenha(
      vaca: vaca ?? this.vaca,
      litros: litros ?? this.litros,
      racao: racao ?? this.racao,
      lucro: lucro ?? this.lucro,
      alerta: alerta ?? this.alerta,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LeituraOrdenha &&
      other.vaca == vaca &&
      other.litros == litros &&
      other.racao == racao &&
      other.lucro == lucro &&
      other.alerta == alerta &&
      other.timestamp == timestamp;

  @override
  int get hashCode =>
      Object.hash(vaca, litros, racao, lucro, alerta, timestamp);
}

double _asDouble(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
