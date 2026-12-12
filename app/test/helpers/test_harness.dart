import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:milksense/main.dart';
import 'package:milksense/models/leitura_ordenha.dart';
import 'package:milksense/models/sessao_ordenha.dart';
import 'package:milksense/services/fake_ordenha_source.dart';
import 'package:milksense/services/historico_storage.dart';
import 'package:milksense/services/ordenha_controller.dart';
import 'package:milksense/services/ordenha_repository.dart';
import 'package:milksense/services/ordenha_scope.dart';
import 'package:milksense/services/ordenha_source.dart';
import 'package:milksense/theme/app_theme.dart';

/// Monta o app com dados controlados para testes de widget.
class TestHarness {
  TestHarness({
    List<SessaoOrdenha> historico = const <SessaoOrdenha>[],
    OrdenhaSource? fonte,
  }) {
    source = fonte ??
        FakeOrdenhaSource(
          autoIniciar: false,
          relogio: () => DateTime.utc(2026, 12, 11, 8),
        );
    repository = OrdenhaRepository(
      source: source,
      storage: MemoryHistoricoStorage(historico),
      historicoInicial: historico,
    );
    controller = OrdenhaController(repository: repository);
  }

  late final OrdenhaSource source;
  late final OrdenhaRepository repository;
  late final OrdenhaController controller;

  /// Usa a viewport de celular do design system (390x884).
  void usarTelaDeCelular(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 884);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// App completo (shell + navegação).
  Widget app() => MilkSenseApp(controller: controller);

  /// Tela isolada dentro de um MaterialApp/Scaffold.
  Widget screen(Widget child, {bool scaffold = true}) {
    return OrdenhaScope(
      controller: controller,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: scaffold ? Scaffold(body: child) : child,
      ),
    );
  }

  Future<void> emitir(WidgetTester tester, LeituraOrdenha leitura) async {
    final FakeOrdenhaSource fake = source as FakeOrdenhaSource;
    fake.emitir(leitura);
    // Processa a entrega do stream e o rebuild provocado pelo controller.
    await tester.pump();
    await tester.pump();
  }

  void dispose() => controller.dispose();
}

LeituraOrdenha leitura(
  String vaca,
  double litros, {
  double racao = 2,
  bool alerta = false,
}) {
  return LeituraOrdenha(
    vaca: vaca,
    litros: litros,
    racao: racao,
    lucro: litros * 2.8 - racao * 2.5,
    alerta: alerta,
  );
}

SessaoOrdenha sessao(
  String vaca,
  double litros,
  DateTime inicio, {
  double racao = 2,
}) {
  return SessaoOrdenha(
    vaca: vaca,
    litros: litros,
    racao: racao,
    lucro: litros * 2.8 - racao * 2.5,
    inicio: inicio,
    fim: inicio.add(const Duration(minutes: 20)),
  );
}
