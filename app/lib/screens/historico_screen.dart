import 'package:material_ui/material_ui.dart';

import '../domain/formatadores.dart';
import '../domain/producao.dart';
import '../models/sessao_ordenha.dart';
import '../services/ordenha_scope.dart';
import '../services/ordenha_source.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_card.dart';
import '../widgets/app_filter_chip.dart';
import 'detalhe_vaca_screen.dart';

/// Tela de histórico com resumo do dia e filtro por vaca.
class HistoricoScreen extends StatefulWidget {
  const HistoricoScreen({super.key});

  @override
  State<HistoricoScreen> createState() => _HistoricoScreenState();
}

class _HistoricoScreenState extends State<HistoricoScreen> {
  String _filtro = 'Todas';

  @override
  Widget build(BuildContext context) {
    final controller = OrdenhaScope.of(context);
    final List<SessaoOrdenha> sessoes = controller.estado.historico;

    final DateTime hoje = DateTime.now();
    final List<SessaoOrdenha> doDia = sessoes
        .where((SessaoOrdenha s) =>
            s.inicio.year == hoje.year &&
            s.inicio.month == hoje.month &&
            s.inicio.day == hoje.day)
        .toList();

    final List<SessaoOrdenha> filtradas = _filtro == 'Todas'
        ? sessoes
        : sessoes.where((SessaoOrdenha s) => s.vaca == _filtro).toList();

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: <Widget>[
        Text(
          'Histórico da Ordenha',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        Text(
          'Registros enviados em tempo real pelo ESP32',
          style: Theme.of(context).textTheme.bodySmall!.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _ResumoCard(
          litros: Producao.totalLitros(doDia),
          lucro: Producao.totalLucro(doDia),
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            AppFilterChip(
              label: 'Todas',
              selected: _filtro == 'Todas',
              onTap: () => setState(() => _filtro = 'Todas'),
            ),
            AppFilterChip(
              label: 'Mimosa',
              selected: _filtro == 'Mimosa',
              dotColor: AppColors.milkBlue,
              onTap: () => setState(() => _filtro = 'Mimosa'),
            ),
            AppFilterChip(
              label: 'Estrela',
              selected: _filtro == 'Estrela',
              dotColor: AppColors.primary,
              onTap: () => setState(() => _filtro = 'Estrela'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (filtradas.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(
              child: Text(
                'Nenhuma ordenha registrada ainda',
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
              ),
            ),
          )
        else
          ...filtradas.map(
            (SessaoOrdenha sessao) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _SessaoItem(sessao: sessao),
            ),
          ),
      ],
    );
  }
}

class _ResumoCard extends StatelessWidget {
  const _ResumoCard({required this.litros, required this.lucro});

  final double litros;
  final double lucro;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return AppCard(
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(Icons.summarize, color: AppColors.primary),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Resumo do dia',
                  style: text.bodySmall!.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                Text(
                  'Hoje: ${Formato.litros(litros)} | Lucro: ${Formato.reais(lucro)}',
                  style: text.titleLarge,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SessaoItem extends StatelessWidget {
  const _SessaoItem({required this.sessao});

  final SessaoOrdenha sessao;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool mimosa = sessao.vaca == 'Mimosa';
    final Color avatarBg =
        mimosa ? AppColors.milkBlueContainer : AppColors.secondary;
    final Color avatarFg =
        mimosa ? AppColors.onMilkBlueContainer : AppColors.onSecondary;
    final Color dot = mimosa ? AppColors.milkBlue : AppColors.primary;

    return AppCard(
      onTap: () {
        final vaca = vacaPorNome(sessao.vaca);
        if (vaca == null) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DetalheVacaScreen(vaca: vaca),
          ),
        );
      },
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: avatarBg, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(
              sessao.vaca.isEmpty ? '?' : sessao.vaca[0],
              style: text.titleLarge!.copyWith(color: avatarFg),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        sessao.vaca,
                        style: text.titleLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: dot,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                Text(
                  Formato.quando(sessao.inicio),
                  style: text.bodySmall!.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(Formato.litros(sessao.litros), style: text.titleLarge),
              Text(
                Formato.reais(sessao.lucro),
                style: text.bodySmall!.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
