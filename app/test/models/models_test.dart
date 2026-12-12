import 'package:flutter_test/flutter_test.dart';
import 'package:milksense/models/leitura_ordenha.dart';
import 'package:milksense/models/sessao_ordenha.dart';
import 'package:milksense/models/vaca.dart';

void main() {
  group('LeituraOrdenha', () {
    test('interpreta o payload publicado pelo ESP32', () {
      final LeituraOrdenha leitura = LeituraOrdenha.fromJson(<String, dynamic>{
        'vaca': 'Mimosa',
        'litros': 5.2,
        'racao': 3.5,
        'lucro': 8.50,
        'alerta': false,
      });

      expect(leitura.vaca, 'Mimosa');
      expect(leitura.litros, 5.2);
      expect(leitura.racao, 3.5);
      expect(leitura.lucro, 8.50);
      expect(leitura.alerta, isFalse);
      expect(leitura.timestamp, isNotNull);
    });

    test('tolera campos ausentes e valores em texto', () {
      final LeituraOrdenha leitura = LeituraOrdenha.fromJson(<String, dynamic>{
        'vaca': 'Estrela',
        'litros': '8.0',
      });

      expect(leitura.vaca, 'Estrela');
      expect(leitura.litros, 8.0);
      expect(leitura.racao, 0);
      expect(leitura.lucro, 0);
      expect(leitura.alerta, isFalse);
    });

    test('toJson e fromJson preservam os dados', () {
      final DateTime agora = DateTime.utc(2026, 12, 11, 8, 30);
      final LeituraOrdenha original = LeituraOrdenha(
        vaca: 'Mimosa',
        litros: 12.3,
        racao: 3.2,
        lucro: 26.44,
        alerta: true,
        timestamp: agora,
      );

      final LeituraOrdenha copia =
          LeituraOrdenha.fromJson(original.toJson(), agora: agora);

      expect(copia, original);
    });

    test('copyWith troca apenas os campos informados', () {
      const LeituraOrdenha original = LeituraOrdenha(
        vaca: 'Mimosa',
        litros: 5.2,
        racao: 3.5,
        lucro: 8.5,
      );

      final LeituraOrdenha copia = original.copyWith(litros: 6.0);

      expect(copia.litros, 6.0);
      expect(copia.vaca, 'Mimosa');
      expect(copia.racao, 3.5);
    });
  });

  group('SessaoOrdenha', () {
    test('toJson e fromJson preservam os dados', () {
      final SessaoOrdenha original = SessaoOrdenha(
        vaca: 'Mimosa',
        litros: 12.0,
        racao: 3.5,
        lucro: 28.50,
        inicio: DateTime.utc(2026, 12, 11, 8),
        fim: DateTime.utc(2026, 12, 11, 8, 25),
      );

      final SessaoOrdenha copia = SessaoOrdenha.fromJson(original.toJson());

      expect(copia, original);
    });

    test('aceita sessão sem data de fim', () {
      final SessaoOrdenha sessao = SessaoOrdenha(
        vaca: 'Estrela',
        litros: 8.0,
        racao: 2.0,
        lucro: 17.4,
        inicio: DateTime.utc(2026, 12, 11, 9),
      );

      expect(SessaoOrdenha.fromJson(sessao.toJson()), sessao);
    });
  });

  group('Vaca', () {
    test('interpreta JSON e faz round-trip', () {
      const Vaca mimosa = Vaca(
        id: 'mimosa',
        nome: 'Mimosa',
        uid: '01:02:03:04',
        cartao: 'Blue Card',
      );

      expect(Vaca.fromJson(mimosa.toJson()), mimosa);
    });
  });
}
