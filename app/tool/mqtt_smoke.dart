import 'dart:async';
import 'dart:io';

import 'package:milksense/services/mqtt_server_client_adapter.dart';
import 'package:milksense/services/mqtt_service.dart';

/// Verificação manual da T9 contra o broker público do projeto.
///
/// Uso: `dart run tool/mqtt_smoke.dart`
///
/// Conecta, assina os tópicos, testa o eco de uma mensagem em
/// `milksense/vaca` e publica um comando em `milksense/comando`.
Future<void> main() async {
  final MqttServerClientAdapter adapter = MqttServerClientAdapter(
    clientId: 'milksense_smoke_${DateTime.now().millisecondsSinceEpoch}',
  );
  final MqttService service = MqttService(client: adapter);

  final StreamSubscription<bool> conexao =
      service.conexao.listen((bool ativo) => stdout.writeln('conexão: $ativo'));
  final StreamSubscription<MqttMensagem> mensagens = service.mensagens
      .listen((MqttMensagem m) =>
          stdout.writeln('mensagem ${m.topico}: ${m.payload}'));

  try {
    stdout.writeln('conectando em broker.hivemq.com:1883...');
    await service.conectar().timeout(const Duration(seconds: 15));
    stdout.writeln('conectado: ${service.conectado}');
    if (!service.conectado) {
      throw StateError('serviço não ficou conectado');
    }

    // Eco de telemetria: publica e espera a mensagem voltar pelo broker.
    final Future<MqttMensagem> eco = service.mensagens
        .firstWhere((MqttMensagem m) => m.topico == MqttService.topicoVaca)
        .timeout(const Duration(seconds: 10));
    adapter.publicar(MqttService.topicoVaca, '{"teste":"ping"}');
    stdout.writeln('publicado ping em ${MqttService.topicoVaca}');
    final MqttMensagem recebida = await eco;
    stdout.writeln('eco recebido: ${recebida.payload}');

    // Comando no caminho real do serviço.
    adapter.inscrever(MqttService.topicoComando);
    final Future<MqttMensagem> comando = service.mensagens
        .firstWhere((MqttMensagem m) => m.topico == MqttService.topicoComando)
        .timeout(const Duration(seconds: 10));
    final bool publicado = service.publicarComando('FINALIZAR');
    stdout.writeln('publicarComando retornou: $publicado');
    if (!publicado) throw StateError('comando não foi publicado');
    stdout.writeln('comando ecoado: ${(await comando).payload}');

    stdout.writeln('OK: conexão, assinatura, publicação e comando funcionando.');
  } catch (erro) {
    stderr.writeln('FALHOU: $erro');
    exitCode = 1;
  } finally {
    await conexao.cancel();
    await mensagens.cancel();
    await service.dispose();
  }
}
