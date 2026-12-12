import 'package:flutter_test/flutter_test.dart';
import 'package:milksense/domain/formatadores.dart';
import 'package:milksense/domain/regras_ordenha.dart';

void main() {
  group('calcularLucro', () {
    test('aplica a fórmula (litros*2,80) - (ração*2,50)', () {
      expect(
        RegrasOrdenha.calcularLucro(litros: 12, racao: 3.5),
        closeTo(24.85, 0.001),
      );
      expect(
        RegrasOrdenha.calcularLucro(litros: 5.2, racao: 3.5),
        closeTo(5.81, 0.001),
      );
    });

    test('permite preços alternativos', () {
      expect(
        RegrasOrdenha.calcularLucro(
          litros: 10,
          racao: 2,
          precoLitro: 3.0,
          precoRacaoKg: 2.0,
        ),
        closeTo(26.0, 0.001),
      );
    });

    test('pode resultar em prejuízo', () {
      expect(
        RegrasOrdenha.calcularLucro(litros: 1, racao: 4),
        lessThan(0),
      );
    });
  });

  group('houveQueda', () {
    test('dispara quando cai abaixo de 70% da leitura anterior', () {
      expect(
        RegrasOrdenha.houveQueda(litros: 8.0, litrosAnterior: 12.0),
        isTrue,
      );
    });

    test('não dispara em queda exatamente de 30%', () {
      expect(
        RegrasOrdenha.houveQueda(litros: 8.4, litrosAnterior: 12.0),
        isFalse,
      );
    });

    test('não dispara para pequenas quedas', () {
      expect(
        RegrasOrdenha.houveQueda(litros: 11.0, litrosAnterior: 12.0),
        isFalse,
      );
    });

    test('não dispara sem leitura anterior válida', () {
      expect(
        RegrasOrdenha.houveQueda(litros: 1, litrosAnterior: null),
        isFalse,
      );
      expect(
        RegrasOrdenha.houveQueda(litros: 1, litrosAnterior: 0),
        isFalse,
      );
    });
  });

  group('Formato', () {
    test('usa ponto decimal para unidades', () {
      expect(Formato.litros(5.2), '5.2 L');
      expect(Formato.litros(12), '12.0 L');
      expect(Formato.racao(3.5), '3.50 kg');
    });

    test('usa vírgula decimal para dinheiro', () {
      expect(Formato.reais(8.5), r'R$ 8,50');
      expect(Formato.reais(28), r'R$ 28,00');
      expect(Formato.precoPorLitro(2.8), r'R$ 2,80/L');
    });
  });
}
