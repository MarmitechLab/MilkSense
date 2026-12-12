import 'package:material_ui/material_ui.dart';

import '../services/ordenha_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/milksense_logo.dart';
import '../widgets/status_badge.dart';
import 'grafico_screen.dart';
import 'historico_screen.dart';
import 'home_screen.dart';
import 'vacas_screen.dart';

/// Shell principal com bottom navigation de 4 destinos.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const List<_NavItem> _items = <_NavItem>[
    _NavItem(label: 'Home', icon: Icons.home),
    _NavItem(label: 'Histórico', icon: Icons.history),
    _NavItem(label: 'Vacas', icon: Icons.pets),
    _NavItem(label: 'Gráfico', icon: Icons.bar_chart),
  ];

  @override
  Widget build(BuildContext context) {
    final controller = OrdenhaScope.of(context);
    final bool conectado = controller.conectado;

    final List<Widget> screens = <Widget>[
      HomeScreen(onVerHistorico: () => setState(() => _index = 1)),
      const HistoricoScreen(),
      const VacasScreen(),
      const GraficoScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.lg,
        title: Row(
          children: <Widget>[
            const MilkSenseLogo(size: 32, semanticLabel: null),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                'MilkSense',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium!.copyWith(
                  color: AppColors.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: Center(
              child: StatusBadge(
                label: conectado ? 'Conectado' : 'Desconectado',
                backgroundColor: conectado
                    ? AppColors.secondary
                    : AppColors.errorContainer,
                foregroundColor: conectado
                    ? AppColors.onSecondary
                    : AppColors.onErrorContainer,
                dotColor: conectado ? AppColors.primary : AppColors.error,
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: _BottomNav(
        items: _items,
        selectedIndex: _index,
        onSelected: (int index) => setState(() => _index = index),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<_NavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: List<Widget>.generate(items.length, (int index) {
              final bool selected = index == selectedIndex;
              final _NavItem item = items[index];

              return Expanded(
                child: Semantics(
                  selected: selected,
                  button: true,
                  label: item.label,
                  child: InkWell(
                    key: Key('nav-${item.label.toLowerCase()}'),
                    onTap: () => onSelected(index),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.secondary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            item.icon,
                            size: 20,
                            color: selected
                                ? AppColors.primary
                                : AppColors.onSurfaceVariant,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            item.label,
                            style: text.bodySmall!.copyWith(
                              color: selected
                                  ? AppColors.onSecondary
                                  : AppColors.onSurfaceVariant,
                              fontWeight: selected
                                  ? FontWeight.w500
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
