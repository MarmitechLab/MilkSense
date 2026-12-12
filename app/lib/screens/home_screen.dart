import 'package:material_ui/material_ui.dart';

import '../domain/estado_ordenha.dart';
import '../domain/formatadores.dart';
import '../domain/regras_ordenha.dart';
import '../models/leitura_ordenha.dart';
import '../models/vaca.dart';
import '../services/ordenha_controller.dart';
import '../services/ordenha_scope.dart';
import '../services/ordenha_source.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/alert_card.dart';
import '../widgets/app_card.dart';
import '../widgets/metric_tile.dart';
import '../widgets/primary_button.dart';
import '../widgets/status_badge.dart';
import 'detalhe_vaca_screen.dart';

/// Tela Home — telemetria da ordenha ao vivo.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onVerHistorico});

  /// Callback opcional para abrir a aba de histórico.
  final VoidCallback? onVerHistorico;

  @override
  Widget build(BuildContext context) {
    final controller = OrdenhaScope.of(context);
    final EstadoOrdenha estado = controller.estado;
    final LeituraOrdenha? leitura = estado.atual;
    final Vaca? vaca = leitura == null ? null : vacaPorNome(leitura.vaca);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: <Widget>[
        _StatusCard(vaca: vaca, leitura: leitura),
        const SizedBox(height: AppSpacing.lg),
        _MetricGrid(leitura: leitura, vaca: vaca),
        if (leitura != null && leitura.alerta) ...<Widget>[
          const SizedBox(height: AppSpacing.lg),
          AlertCard(
            title:
                'ALERTA: ${leitura.vaca} caiu mais de 30%! Verificar saúde.',
            message: 'Queda de 30% - Verificar saúde (ESP32 MQTT)',
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: 'Finalizar Ordenha',
          icon: Icons.check_circle,
          onPressed: leitura == null
              ? null
              : () => _finalizar(context, controller),
        ),
      ],
    );
  }

  Future<void> _finalizar(
    BuildContext context,
    OrdenhaController controller,
  ) async {
    final sessao = await controller.finalizar();
    if (sessao == null || !context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Ordenha registrada no histórico!'),
        action: onVerHistorico == null
            ? null
            : SnackBarAction(label: 'Ver', onPressed: onVerHistorico!),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.vaca, required this.leitura});

  final Vaca? vaca;
  final LeituraOrdenha? leitura;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool ordenhando = leitura != null;

    return AppCard(
      onTap: vaca == null
          ? null
          : () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DetalheVacaScreen(vaca: vaca!),
                ),
              ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                StatusBadge(
                  label: ordenhando ? 'Ordenhando...' : 'Aguardando',
                  backgroundColor:
                      ordenhando ? AppColors.secondary : AppColors.surfaceContainer,
                  dotColor:
                      ordenhando ? AppColors.primary : AppColors.outline,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  vaca?.nome ?? 'Aproxime a vaca',
                  style: text.displayMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                if (vaca != null)
                  Row(
                    children: <Widget>[
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: _corDoCartao(vaca!),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          '${vaca!.cartao} - ${vaca!.uid}',
                          style: text.bodyMedium!.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  )
                else
                  Text(
                    'Nenhuma leitura do ESP32',
                    style: text.bodyMedium!.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.milkBlueContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.sensors, color: AppColors.milkBlue),
          ),
        ],
      ),
    );
  }

  static Color _corDoCartao(Vaca vaca) {
    return vaca.cartao.toLowerCase().contains('blue')
        ? AppColors.milkBlue
        : AppColors.primary;
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.leitura, required this.vaca});

  final LeituraOrdenha? leitura;
  final Vaca? vaca;

  @override
  Widget build(BuildContext context) {
    final double litros = leitura?.litros ?? 0;
    final double racao = leitura?.racao ?? 0;
    final double lucro = leitura?.lucro ?? 0;
    final double meta = vaca?.metaLitros ?? 12.0;

    final List<Widget> tiles = <Widget>[
      MetricTile(
        label: 'Leite',
        value: Formato.litros(litros),
        subtitle: 'Meta: ${Formato.litros(meta)}',
        icon: Icons.water_drop,
        accentColor: AppColors.milkBlue,
        iconBackground: AppColors.milkBlueContainer,
      ),
      MetricTile(
        label: 'Lucro',
        value: Formato.reais(lucro),
        subtitle: 'Líquido atual',
        icon: Icons.payments,
        accentColor: AppColors.primary,
        iconBackground: AppColors.secondary,
        valueColor: AppColors.primary,
      ),
      MetricTile(
        label: 'Ração',
        value: Formato.racao(racao),
        subtitle:
            '${Formato.reais(RegrasOrdenha.precoRacaoKgPadrao)} / kg',
        icon: Icons.grass,
        accentColor: AppColors.feedOrangeText,
        iconBackground: AppColors.feedOrangeContainer,
      ),
      MetricTile(
        label: 'Preço/L',
        value: Formato.reais(RegrasOrdenha.precoLitroPadrao),
        subtitle: 'Valor do litro',
        icon: Icons.trending_up,
        accentColor: AppColors.pricePurple,
        iconBackground: AppColors.pricePurpleContainer,
        valueColor: AppColors.pricePurple,
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AppSpacing.md,
      crossAxisSpacing: AppSpacing.md,
      childAspectRatio: 0.9,
      children: tiles,
    );
  }
}
