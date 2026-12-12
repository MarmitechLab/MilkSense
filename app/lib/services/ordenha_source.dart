import '../models/leitura_ordenha.dart';
import '../models/vaca.dart';

/// Interface de entrada de dados de ordenha.
///
/// Implementada por [FakeOrdenhaSource] (desenvolvimento) e, na Fase 2, pelo
/// `MqttOrdenhaSource`.
abstract interface class OrdenhaSource {
  /// Leituras ao vivo emitidas pelo sensor.
  Stream<LeituraOrdenha> get leituras;

  /// Transições de conexão (T10): `true` conectado, `false` caiu para o mock.
  ///
  /// Fontes sempre online (ex.: [FakeOrdenhaSource]) retornam `null`.
  Stream<bool>? get conexao;

  /// Envia o comando de finalizar ordenha para o ESP32.
  Future<void> finalizar();

  Future<void> dispose();
}

/// Catálogo fixo de vacas do projeto.
const List<Vaca> vacasConhecidas = <Vaca>[
  Vaca(
    id: 'mimosa',
    nome: 'Mimosa',
    uid: '01:02:03:04',
    cartao: 'Blue Card',
  ),
  Vaca(
    id: 'estrela',
    nome: 'Estrela',
    uid: '11:22:33:44',
    cartao: 'Green Card',
    metaLitros: 8.0,
  ),
];

/// Busca uma vaca pelo nome exibido (ex.: `Mimosa`).
Vaca? vacaPorNome(String nome) {
  for (final Vaca vaca in vacasConhecidas) {
    if (vaca.nome == nome) return vaca;
  }
  return null;
}
