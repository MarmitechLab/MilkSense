import 'package:material_ui/material_ui.dart';

import 'ordenha_controller.dart';

/// Disponibiliza o [OrdenhaController] para toda a árvore de widgets.
class OrdenhaScope extends InheritedNotifier<OrdenhaController> {
  const OrdenhaScope({
    super.key,
    required OrdenhaController controller,
    required super.child,
  }) : super(notifier: controller);

  static OrdenhaController of(BuildContext context) {
    final OrdenhaScope? scope =
        context.dependOnInheritedWidgetOfExactType<OrdenhaScope>();
    assert(scope != null, 'OrdenhaScope não encontrado na árvore.');
    return scope!.notifier!;
  }
}
