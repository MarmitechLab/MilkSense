import 'package:material_ui/material_ui.dart';

import 'screens/main_shell.dart';
import 'services/historico_storage.dart';
import 'services/mqtt_ordenha_source.dart';
import 'services/mqtt_server_client_adapter.dart';
import 'services/mqtt_service.dart';
import 'services/ordenha_controller.dart';
import 'services/ordenha_repository.dart';
import 'services/ordenha_scope.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const MilkSenseApp());
}

/// Raiz do aplicativo MilkSense.
class MilkSenseApp extends StatefulWidget {
  const MilkSenseApp({super.key, this.controller});

  /// Controller injetável (usado em testes); se nulo, cria o padrão.
  final OrdenhaController? controller;

  @override
  State<MilkSenseApp> createState() => _MilkSenseAppState();
}

class _MilkSenseAppState extends State<MilkSenseApp> {
  late final OrdenhaController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        OrdenhaController(
          repository: OrdenhaRepository(
            source: MqttOrdenhaSource(
              mqtt: MqttService(client: MqttServerClientAdapter()),
            ),
            storage: SharedPreferencesHistoricoStorage(),
          ),
        );
    _controller.iniciar();
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return OrdenhaScope(
      controller: _controller,
      child: MaterialApp(
        title: 'MilkSense',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const MainShell(),
      ),
    );
  }
}
