/// Vaca cadastrada no sistema, identificada por um cartão RFID.
class Vaca {
  const Vaca({
    required this.id,
    required this.nome,
    required this.uid,
    required this.cartao,
    this.metaLitros = 12.0,
  });

  /// Identificador interno (ex.: `mimosa`).
  final String id;

  /// Nome exibido (ex.: `Mimosa`).
  final String nome;

  /// UID do cartão RFID (ex.: `01:02:03:04`).
  final String uid;

  /// Rótulo do cartão (ex.: `Blue Card`).
  final String cartao;

  /// Meta diária de produção em litros.
  final double metaLitros;

  factory Vaca.fromJson(Map<String, dynamic> json) {
    return Vaca(
      id: json['id'] as String? ?? '',
      nome: json['vaca'] as String? ?? json['nome'] as String? ?? '',
      uid: json['uid'] as String? ?? '',
      cartao: json['cartao'] as String? ?? '',
      metaLitros: _asDouble(json['metaLitros']) ?? 12.0,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'vaca': nome,
        'uid': uid,
        'cartao': cartao,
        'metaLitros': metaLitros,
      };

  @override
  bool operator ==(Object other) =>
      other is Vaca &&
      other.id == id &&
      other.nome == nome &&
      other.uid == uid &&
      other.cartao == cartao &&
      other.metaLitros == metaLitros;

  @override
  int get hashCode => Object.hash(id, nome, uid, cartao, metaLitros);
}

double? _asDouble(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}
