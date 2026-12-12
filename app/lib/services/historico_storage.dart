import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/sessao_ordenha.dart';

/// Contrato de persistência do histórico de ordenhas.
abstract interface class HistoricoStorage {
  Future<List<SessaoOrdenha>> carregar();

  Future<void> salvar(List<SessaoOrdenha> sessoes);
}

/// Persistência real via `shared_preferences` (lista de JSON).
class SharedPreferencesHistoricoStorage implements HistoricoStorage {
  SharedPreferencesHistoricoStorage({this.chave = _chavePadrao});

  static const String _chavePadrao = 'milksense.sessoes.v1';

  final String chave;

  @override
  Future<List<SessaoOrdenha>> carregar() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> linhas = prefs.getStringList(chave) ?? <String>[];

    return linhas
        .map((String linha) =>
            SessaoOrdenha.fromJson(jsonDecode(linha) as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> salvar(List<SessaoOrdenha> sessoes) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> linhas = sessoes
        .map((SessaoOrdenha s) => jsonEncode(s.toJson()))
        .toList();
    await prefs.setStringList(chave, linhas);
  }
}

/// Storage em memória, usado em testes e como fallback offline.
class MemoryHistoricoStorage implements HistoricoStorage {
  MemoryHistoricoStorage([List<SessaoOrdenha> iniciais = const <SessaoOrdenha>[]])
      : _sessoes = List<SessaoOrdenha>.of(iniciais);

  List<SessaoOrdenha> _sessoes;

  @override
  Future<List<SessaoOrdenha>> carregar() async =>
      List<SessaoOrdenha>.of(_sessoes);

  @override
  Future<void> salvar(List<SessaoOrdenha> sessoes) async {
    _sessoes = List<SessaoOrdenha>.of(sessoes);
  }
}
