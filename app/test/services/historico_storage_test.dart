import 'package:flutter_test/flutter_test.dart';
import 'package:milksense/models/leitura_ordenha.dart';
import 'package:milksense/models/sessao_ordenha.dart';
import 'package:milksense/services/fake_ordenha_source.dart';
import 'package:milksense/services/historico_storage.dart';
import 'package:milksense/services/ordenha_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

SessaoOrdenha _sessao(String vaca, double litros) {
  return SessaoOrdenha(
    vaca: vaca,
    litros: litros,
    racao: 2,
    lucro: 20,
    inicio: DateTime.utc(2026, 12, 11, 8),
    fim: DateTime.utc(2026, 12, 11, 8, 20),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MemoryHistoricoStorage', () {
    test('salva e recarrega as sessões', () async {
      final storage = MemoryHistoricoStorage();
      final List<SessaoOrdenha> sessoes = <SessaoOrdenha>[
        _sessao('Mimosa', 12),
        _sessao('Estrela', 8),
      ];

      await storage.salvar(sessoes);
      final List<SessaoOrdenha> carregadas = await storage.carregar();

      expect(carregadas, sessoes);
    });
  });

  group('SharedPreferencesHistoricoStorage', () {
    test('persiste e recupera JSON das sessões', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final storage = SharedPreferencesHistoricoStorage();

      await storage.salvar(<SessaoOrdenha>[_sessao('Mimosa', 12)]);
      final List<SessaoOrdenha> carregadas = await storage.carregar();

      expect(carregadas.length, 1);
      expect(carregadas.single.vaca, 'Mimosa');
      expect(carregadas.single.litros, 12);
    });

    test('retorna lista vazia quando não há dados', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final storage = SharedPreferencesHistoricoStorage();

      expect(await storage.carregar(), isEmpty);
    });
  });

  group('OrdenhaRepository + persistência', () {
    test('histórico sobrevive a uma nova instância (reinício do app)',
        () async {
      final storage = MemoryHistoricoStorage();

      final source1 = FakeOrdenhaSource(autoIniciar: false);
      final repo1 = OrdenhaRepository(source: source1, storage: storage);

      source1.emitir(
        const LeituraOrdenha(vaca: 'Mimosa', litros: 12, racao: 2, lucro: 20),
      );
      await pumpEventQueue();
      await repo1.finalizar();
      await repo1.dispose();

      final source2 = FakeOrdenhaSource(autoIniciar: false);
      final repo2 = OrdenhaRepository(source: source2, storage: storage);
      await repo2.carregarHistorico();

      expect(repo2.historico.length, 1);
      expect(repo2.historico.single.vaca, 'Mimosa');

      await repo2.dispose();
    });
  });
}
