import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/formatadores.dart';
import '../domain/producao.dart';
import '../models/sessao_ordenha.dart';
import '../services/ordenha_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_card.dart';

/// Tela de gráficos: produção vs lucro.
class GraficoScreen extends StatelessWidget {
  const GraficoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = OrdenhaScope.of(context);
    final List<SessaoOrdenha> historico = controller.estado.historico;

    final List<double> serieMimosa =
        Producao.serieDaSemana('Mimosa', historico);
    final List<double> serieEstrela =
        Producao.serieDaSemana('Estrela', historico);

    final double lucroMimosa = _lucroVaca(historico, 'Mimosa');
    final double lucroEstrela = _lucroVaca(historico, 'Estrela');
    final double lucroTotal = lucroMimosa + lucroEstrela;

    final bool temDados = lucroTotal > 0;
    final bool mimosaMaisLucrativa = lucroMimosa >= lucroEstrela;
    final String destaque = mimosaMaisLucrativa ? 'Mimosa' : 'Estrela';

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: <Widget>[
        Text(
          'Produção vs Lucro',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        Text(
          'Comparativo semanal do rebanho',
          style: Theme.of(context).textTheme.bodySmall!.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Mimosa vs Estrela (L/dia)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const _Legenda(),
                  ],
                ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 180,
                child: LineChart(
                  _lineData(serieMimosa, serieEstrela),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '💰 Lucro por vaca',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: <Widget>[
                  SizedBox(
                    width: 128,
                    height: 128,
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        PieChart(
                          PieChartData(
                            sections: <PieChartSectionData>[
                              PieChartSectionData(
                                value: lucroMimosa,
                                color: AppColors.milkBlue,
                                radius: 22,
                                showTitle: false,
                              ),
                              PieChartSectionData(
                                value: lucroEstrela,
                                color: AppColors.primary,
                                radius: 22,
                                showTitle: false,
                              ),
                            ],
                            centerSpaceRadius: 34,
                            sectionsSpace: 0,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              Formato.reais(lucroTotal),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontSize: 14),
                            ),
                            Text(
                              'Semana',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        _LinhaLucro(
                          nome: 'Mimosa',
                          cor: AppColors.milkBlue,
                          lucro: lucroMimosa,
                          total: lucroTotal,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _LinhaLucro(
                          nome: 'Estrela',
                          cor: AppColors.primary,
                          lucro: lucroEstrela,
                          total: lucroTotal,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          color: AppColors.secondary,
          onTap: null,
          child: Row(
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.emoji_events,
                  color: AppColors.onPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Destaque da semana',
                      style: Theme.of(context).textTheme.bodySmall!.copyWith(
                            color: AppColors.onSecondary,
                          ),
                    ),
                    Text(
                      temDados
                          ? 'Vaca mais lucrativa: $destaque'
                          : 'Sem dados na semana',
                      style: Theme.of(context).textTheme.titleLarge!.copyWith(
                            color: AppColors.onSecondary,
                          ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.primary),
            ],
          ),
        ),
      ],
    );
  }

  static double _lucroVaca(
    List<SessaoOrdenha> historico,
    String vaca,
  ) {
    return Producao.totalLucro(
      historico.where((SessaoOrdenha s) => s.vaca == vaca),
    );
  }

  static LineChartData _lineData(
    List<double> mimosa,
    List<double> estrela,
  ) {
    return LineChartData(
      minX: 0,
      maxX: 6,
      minY: 0,
      maxY: 14,
      gridData: FlGridData(
        drawVerticalLine: false,
        horizontalInterval: 4,
        getDrawingHorizontalLine: (double value) => FlLine(
          color: AppColors.outlineVariant,
          strokeWidth: 1,
        ),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(),
        rightTitles: const AxisTitles(),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 28,
            interval: 4,
            getTitlesWidget: (double value, TitleMeta meta) => Text(
              '${value.toInt()}L',
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 24,
            interval: 1,
            getTitlesWidget: (double value, TitleMeta meta) {
              final int i = value.toInt();
              if (i < 0 || i >= Producao.diasDaSemana.length) {
                return const SizedBox.shrink();
              }
              return Text(
                Producao.diasDaSemana[i],
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.onSurfaceVariant,
                ),
              );
            },
          ),
        ),
      ),
      lineBarsData: <LineChartBarData>[
        _linha(mimosa, AppColors.milkBlue),
        _linha(estrela, AppColors.primary),
      ],
    );
  }

  static LineChartBarData _linha(List<double> valores, Color cor) {
    return LineChartBarData(
      spots: List<FlSpot>.generate(
        valores.length,
        (int i) => FlSpot(i.toDouble(), valores[i]),
      ),
      isCurved: true,
      curveSmoothness: 0.2,
      color: cor,
      barWidth: 3,
      dotData: const FlDotData(show: true),
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: const <Widget>[
        _LegendaItem(cor: AppColors.milkBlue, texto: 'Mimosa'),
        SizedBox(width: AppSpacing.sm),
        _LegendaItem(cor: AppColors.primary, texto: 'Estrela'),
      ],
    );
  }
}

class _LegendaItem extends StatelessWidget {
  const _LegendaItem({required this.cor, required this.texto});

  final Color cor;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          texto,
          style: Theme.of(context).textTheme.bodySmall!.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}

class _LinhaLucro extends StatelessWidget {
  const _LinhaLucro({
    required this.nome,
    required this.cor,
    required this.lucro,
    required this.total,
  });

  final String nome;
  final Color cor;
  final double lucro;
  final double total;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final int percentual = total == 0 ? 0 : ((lucro / total) * 100).round();

    return Row(
      children: <Widget>[
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(child: Text(nome, style: text.bodyMedium)),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Text('$percentual%', style: text.titleLarge!.copyWith(fontSize: 14)),
            Text(Formato.reais(lucro), style: text.bodySmall),
          ],
        ),
      ],
    );
  }
}
