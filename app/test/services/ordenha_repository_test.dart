import 'package:flutter_test/flutter_test.dart';
import 'package:milksense/domain/estado_ordenha.dart';
import 'package:milksense/domain/regras_ordenha.dart';
import 'package:milksense/models/leitura_ordenha.dart';
import 'package:milksense/services/fake_ordenha_source.dart';
import 'package:milksense/services/ordenha_repository.dart';

LeituraOrdenha _leitura(String vaca, double litros) {
  return LeituraOrdenha(
    vaca: vaca,
    litros: litros,
    racao: 2,
    lucro: RegrasOrdenha.calcularLucro(litros: litros, racao: 2),
  );
}

void main() {
  late FakeOrdenhaSource source;
  late OrdenhaRepository repo;
  late DateTime agora;

  setUp(() {
    agora = DateTime.utc(2026, 12, 11, 8);
    source = FakeOrdenhaSource(
      autoIniciar: false,
      relogio: () => agora,
    );
    repo = OrdenhaRepository(source: source);
  });

  tearDown(() async {
    await repo.dispose();
  });

  test('roteiro padrão alterna Mimosa/Estrela e inclui uma queda', () {
    final List<LeituraOrdenha> roteiro = FakeOrdenhaSource.roteiroPadrao();

    expect(roteiro.map((LeituraOrdenha l) => l.vaca), contains('Mimosa'));
    expect(roteiro.map((LeituraOrdenha l) => l.vaca), contains('Estrela'));
    expect(roteiro.any((LeituraOrdenha l) => l.litros == 7.5), isTrue);
  });

  test('emite leituras ao vivo pelo stream de estados', () async {
    final List<EstadoOrdenha> eventos = <EstadoOrdenha>[];
    final sub = repo.estados.listen(eventos.add);
    addTearDown(sub.cancel);

    source.emitir(_leitura('Mimosa', 12));
    await pumpEventQueue();

    expect(repo.estado.atual?.vaca, 'Mimosa');
    expect(repo.estado.atual?.litros, 12);
    expect(eventos.last.atual?.vaca, 'Mimosa');
  });

  test('marca alerta quando a produção cai mais de 30%', () async {
    source.emitir(_leitura('Mimosa', 12));
    await pumpEventQueue();
    expect(repo.estado.atual?.alerta, isFalse);

    source.emitir(_leitura('Mimosa', 8));
    await pumpEventQueue();
    expect(repo.estado.atual?.alerta, isTrue);
  });

  test('não marca alerta em variação pequena', () async {
    source.emitir(_leitura('Mimosa', 12));
    await pumpEventQueue();

    source.emitir(_leitura('Mimosa', 11));
    await pumpEventQueue();

    expect(repo.estado.atual?.alerta, isFalse);
  });

  test('finalizar cria sessão no histórico e limpa a leitura atual', () async {
    source.emitir(_leitura('Mimosa', 12));
    await pumpEventQueue();

    final sessao = await repo.finalizar();
    await pumpEventQueue();

    expect(sessao, isNotNull);
    expect(sessao!.vaca, 'Mimosa');
    expect(repo.historico.length, 1);
    expect(repo.estado.atual, isNull);
  });

  test('sessão guarda início na primeira leitura e fim na finalização',
      () async {
    source.emitir(_leitura('Mimosa', 12));
    await pumpEventQueue();

    agora = DateTime.utc(2026, 12, 11, 8, 10);
    source.emitir(_leitura('Mimosa', 12.5));
    await pumpEventQueue();

    final sessao = await repo.finalizar();

    expect(sessao!.inicio, DateTime.utc(2026, 12, 11, 8));
    expect(sessao.fim, DateTime.utc(2026, 12, 11, 8, 10));
  });

  test('leitura vazia usa o instante do firmware como fim da sessão',
      () async {
    source.emitir(_leitura('Mimosa', 12));
    await pumpEventQueue();

    agora = DateTime.utc(2026, 12, 11, 8, 30);
    source.emitir(
      const LeituraOrdenha(vaca: '', litros: 0, racao: 0, lucro: 0),
    );
    await pumpEventQueue();

    expect(repo.historico.single.inicio, DateTime.utc(2026, 12, 11, 8));
    expect(repo.historico.single.fim, DateTime.utc(2026, 12, 11, 8, 30));
  });

  test('não finaliza sem leitura válida', () async {
    final sessao = await repo.finalizar();

    expect(sessao, isNull);
    expect(repo.historico, isEmpty);
  });

  test('leitura vazia do firmware encerra a sessão ativa no histórico', () async {
    source.emitir(_leitura('Mimosa', 12));
    await pumpEventQueue();

    source.emitir(
      const LeituraOrdenha(vaca: '', litros: 0, racao: 0, lucro: 0),
    );
    await pumpEventQueue();

    expect(repo.historico.length, 1);
    expect(repo.historico.single.vaca, 'Mimosa');
    expect(repo.historico.single.litros, 12);
    expect(repo.estado.atual, isNull);
  });

  test('leitura vazia sem ordenha ativa não cria sessão', () async {
    source.emitir(
      const LeituraOrdenha(vaca: '', litros: 0, racao: 0, lucro: 0),
    );
    await pumpEventQueue();

    expect(repo.historico, isEmpty);
    expect(repo.estado.atual, isNull);
  });

  test('filtra sessões por vaca', () async {
    source.emitir(_leitura('Mimosa', 12));
    await pumpEventQueue();
    await repo.finalizar();

    source.emitir(_leitura('Estrela', 8));
    await pumpEventQueue();
    await repo.finalizar();

    expect(repo.sessoesDaVaca('Mimosa').length, 1);
    expect(repo.sessoesDaVaca('Estrela').length, 1);
    expect(repo.sessoesDaVaca('Mimosa').single.litros, 12);
  });

  test('setConectado reflete no estado', () async {
    repo.setConectado(false);
    await pumpEventQueue();

    expect(repo.estado.conectado, isFalse);
  });
}
