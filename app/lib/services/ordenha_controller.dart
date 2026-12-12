import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/estado_ordenha.dart';
import '../models/sessao_ordenha.dart';
import 'ordenha_repository.dart';

/// Ponte entre o [OrdenhaRepository] e a árvore de widgets.
class OrdenhaController extends ChangeNotifier {
  OrdenhaController({required this.repository}) {
    _estado = repository.estado;
    _subscription = repository.estados.listen(_onEstado);
  }

  final OrdenhaRepository repository;

  late final StreamSubscription<EstadoOrdenha> _subscription;
  EstadoOrdenha _estado = const EstadoOrdenha();

  EstadoOrdenha get estado => _estado;

  bool get conectado => _estado.conectado;

  /// Carrega o histórico persistido.
  Future<void> iniciar() => repository.carregarHistorico();

  /// Finaliza a ordenha atual e devolve a sessão registrada.
  Future<SessaoOrdenha?> finalizar() => repository.finalizar();

  void _onEstado(EstadoOrdenha novo) {
    _estado = novo;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription.cancel();
    repository.dispose();
    super.dispose();
  }
}
