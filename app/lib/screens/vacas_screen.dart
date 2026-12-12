import 'package:material_ui/material_ui.dart';

import '../domain/formatadores.dart';
import '../domain/producao.dart';
import '../models/leitura_ordenha.dart';
import '../models/sessao_ordenha.dart';
import '../models/vaca.dart';
import '../services/ordenha_scope.dart';
import '../services/ordenha_source.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_card.dart';
import 'detalhe_vaca_screen.dart';

/// Tela "Vacas do Rebanho": cartões das vacas monitoradas por RFID.
class VacasScreen extends StatelessWidget {
  const VacasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = OrdenhaScope.of(context);
    final List<SessaoOrdenha> historico = controller.estado.historico;
    final LeituraOrdenha? atual = controller.estado.atual;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: <Widget>[
        Text(
          'Vacas do Rebanho',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        Text(
          '${vacasConhecidas.length} vacas monitoradas via cartão RFID',
          style: Theme.of(context).textTheme.bodySmall!.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final Vaca vaca in vacasConhecidas) ...<Widget>[
          _VacaCard(
            vaca: vaca,
            sessoes: historico
                .where((SessaoOrdenha s) => s.vaca == vaca.nome)
                .toList(),
            atual: atual,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _VacaCard extends StatelessWidget {
  const _VacaCard({
    required this.vaca,
    required this.sessoes,
    required this.atual,
  });

  final Vaca vaca;
  final List<SessaoOrdenha> sessoes;
  final LeituraOrdenha? atual;

  bool get _mimosa => vaca.cartao.toLowerCase().contains('blue');

  Color get _containerColor =>
      _mimosa ? AppColors.milkBlueContainer : AppColors.secondary;

  Color get _onContainerColor =>
      _mimosa ? AppColors.onMilkBlueContainer : AppColors.onSecondary;

  Color get _accent => _mimosa ? AppColors.milkBlue : AppColors.primary;

  double get _media =>
      sessoes.isEmpty ? vaca.metaLitros : Producao.media(sessoes);

  bool get _emAlerta {
    final LeituraOrdenha? leitura = atual;
    if (leitura != null && leitura.vaca == vaca.nome && leitura.alerta) {
      return true;
    }
    if (sessoes.length >= 2) {
      final double ultima = sessoes.first.litros;
      final double anterior = sessoes[1].litros;
      return anterior > 0 && ultima < anterior * 0.7;
    }
    // Estado de demonstração do protótipo (Mimosa em alerta).
    return vaca.id == 'mimosa';
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DetalheVacaScreen(vaca: vaca),
        ),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _containerColor,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  vaca.nome.characters.first,
                  style: text.headlineMedium!.copyWith(
                    color: _onContainerColor,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(vaca.nome, style: text.titleMedium),
                    Text(
                      'UID ${vaca.uid}',
                      style: text.bodySmall!.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _Pill(
                label: vaca.cartao,
                background: _containerColor,
                foreground: _onContainerColor,
                dotColor: _accent,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.outlineVariant),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Média anterior',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall!.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      Formato.litros(_media),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium!.copyWith(color: _accent),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (_emAlerta)
                _Pill(
                  label: 'Alerta 30%',
                  background: AppColors.errorContainer,
                  foreground: AppColors.onErrorContainer,
                  icon: Icons.warning_rounded,
                  iconColor: AppColors.error,
                )
              else
                _Pill(
                  label: 'Saudável',
                  background: AppColors.secondary,
                  foreground: AppColors.onSecondary,
                  icon: Icons.check_circle,
                  iconColor: AppColors.primary,
                ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(
                Icons.chevron_right,
                color: AppColors.onSurfaceVariant,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
    this.iconColor,
    this.dotColor,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;
  final Color? iconColor;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (dotColor != null) ...<Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          if (icon != null) ...<Widget>[
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall!.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ),
    );
  }
}
