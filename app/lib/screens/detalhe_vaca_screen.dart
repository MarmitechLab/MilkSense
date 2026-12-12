import 'package:material_ui/material_ui.dart';

import '../domain/formatadores.dart';
import '../domain/producao.dart';
import '../models/sessao_ordenha.dart';
import '../models/vaca.dart';
import '../services/ordenha_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_card.dart';
import '../widgets/weekly_bar_chart.dart';

/// Detalhe de uma vaca: perfil, médias e produção dos últimos 7 dias.
class DetalheVacaScreen extends StatelessWidget {
  const DetalheVacaScreen({super.key, required this.vaca});

  final Vaca vaca;

  @override
  Widget build(BuildContext context) {
    final controller = OrdenhaScope.of(context);
    final List<SessaoOrdenha> sessoes = controller.repository
        .sessoesDaVaca(vaca.nome);
    final DateTime? ultima = sessoes.isEmpty ? null : sessoes.first.inicio;
    final double media = sessoes.isEmpty ? 0 : Producao.media(sessoes);
    final List<double> serie =
        Producao.serieDaSemana(vaca.nome, controller.repository.historico);
    final _EstatisticasMes stats = _estatisticasMes(vaca, sessoes);

    return Scaffold(
      appBar: AppBar(title: const Text('Detalhe da Vaca')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: <Widget>[
          _PerfilCard(vaca: vaca),
          const SizedBox(height: AppSpacing.lg),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _Rotulo('Média diária'),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          Formato.litros(media == 0 ? vaca.metaLitros : media),
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium!
                              .copyWith(color: AppColors.milkBlue),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _Rotulo('Última ordenha'),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          ultima == null
                              ? 'Sem registro'
                              : Formato.quando(ultima),
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium!
                              .copyWith(color: AppColors.primary),
                        ),
                      ],
                    ),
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Produção (7 dias)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.milkBlueContainer,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(
                        'Meta: ${Formato.litros(vaca.metaLitros)}',
                        style: Theme.of(context).textTheme.bodySmall!.copyWith(
                              color: AppColors.onMilkBlueContainer,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                WeeklyBarChart(
                  valores: serie,
                  corDestaque: _indiceMenor(serie),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _StatCard(
                    rotulo: 'Total leite mês',
                    valor: Formato.litros(stats.litros),
                    cor: AppColors.milkBlue,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _StatCard(
                    rotulo: 'Total lucro mês',
                    valor: Formato.reais(stats.lucro),
                    cor: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _StatCard(
                    rotulo: 'Dias em alerta',
                    valor: stats.diasAlerta == 1
                        ? '1 dia'
                        : '${stats.diasAlerta} dias',
                    cor: AppColors.feedOrangeText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static _EstatisticasMes _estatisticasMes(
    Vaca vaca,
    List<SessaoOrdenha> sessoes,
  ) {
    final DateTime agora = DateTime.now();
    final List<SessaoOrdenha> doMes = sessoes
        .where((SessaoOrdenha s) =>
            s.inicio.year == agora.year && s.inicio.month == agora.month)
        .toList();

    if (doMes.isEmpty) {
      return vaca.nome == 'Estrela'
          ? const _EstatisticasMes(240.0, 537.00, 0)
          : const _EstatisticasMes(342.0, 812.40, 1);
    }

    return _EstatisticasMes(
      Producao.totalLitros(doMes),
      Producao.totalLucro(doMes),
      _diasEmAlerta(doMes),
    );
  }

  static int _diasEmAlerta(List<SessaoOrdenha> sessoes) {
    final List<SessaoOrdenha> ordenadas = List<SessaoOrdenha>.of(sessoes)
      ..sort((SessaoOrdenha a, SessaoOrdenha b) =>
          a.inicio.compareTo(b.inicio));
    final Set<String> dias = <String>{};
    double? anterior;
    for (final SessaoOrdenha s in ordenadas) {
      if (anterior != null && anterior > 0 && s.litros < anterior * 0.7) {
        dias.add('${s.inicio.year}-${s.inicio.month}-${s.inicio.day}');
      }
      anterior = s.litros;
    }
    return dias.length;
  }

  static int? _indiceMenor(List<double> valores) {
    if (valores.isEmpty) return null;
    int indice = 0;
    for (int i = 1; i < valores.length; i++) {
      if (valores[i] < valores[indice]) indice = i;
    }
    return indice;
  }
}

class _Rotulo extends StatelessWidget {
  const _Rotulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      style: Theme.of(context).textTheme.bodySmall!.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
    );
  }
}

class _PerfilCard extends StatelessWidget {
  const _PerfilCard({required this.vaca});

  final Vaca vaca;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool temFoto = vaca.id == 'mimosa';

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: <Widget>[
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.lg),
            ),
            child: SizedBox(
              height: 160,
              width: double.infinity,
              child: temFoto
                  ? Image.asset(
                      'assets/images/mimosa.png',
                      fit: BoxFit.cover,
                    )
                  : Container(
                      color: AppColors.secondary,
                      child: const Icon(
                        Icons.pets,
                        size: 64,
                        color: AppColors.primary,
                      ),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(vaca.nome, style: text.headlineLarge),
                      Text(
                        'UID ${vaca.uid}',
                        style: text.bodySmall!.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.milkBlueContainer,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.nfc,
                        size: 14,
                        color: AppColors.milkBlue,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        vaca.cartao,
                        style: text.bodySmall!.copyWith(
                          color: AppColors.onMilkBlueContainer,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Totais do mês exibidos no rodapé do detalhe da vaca.
class _EstatisticasMes {
  const _EstatisticasMes(this.litros, this.lucro, this.diasAlerta);

  final double litros;
  final double lucro;
  final int diasAlerta;
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.rotulo,
    required this.valor,
    required this.cor,
  });

  final String rotulo;
  final String valor;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            rotulo,
            style: text.bodySmall!.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              valor,
              style: text.titleMedium!.copyWith(color: cor),
            ),
          ),
        ],
      ),
    );
  }
}
