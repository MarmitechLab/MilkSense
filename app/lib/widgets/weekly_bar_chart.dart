import 'package:material_ui/material_ui.dart';

import '../domain/producao.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Gráfico de barras simples de produção dos últimos 7 dias.
class WeeklyBarChart extends StatelessWidget {
  const WeeklyBarChart({
    super.key,
    required this.valores,
    this.dias = Producao.diasDaSemana,
    this.corDestaque,
  });

  final List<double> valores;
  final List<String> dias;

  /// Índice da barra destacada (ex.: o menor dia, em laranja).
  final int? corDestaque;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final double maximo = valores.isEmpty
        ? 1
        : valores.reduce((double a, double b) => a > b ? a : b).clamp(1, 9999);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List<Widget>.generate(valores.length, (int i) {
        final double valor = valores[i];
        final double altura = 10 + (80 * (valor / maximo));
        final bool destaque = corDestaque == i;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  _rotulo(valor),
                  style: text.labelSmall!.copyWith(
                    color: destaque
                        ? AppColors.feedOrangeText
                        : AppColors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Container(
                  key: Key('bar-$i'),
                  height: altura,
                  width: 22,
                  decoration: BoxDecoration(
                    color: destaque
                        ? AppColors.feedOrange
                        : AppColors.milkBlue,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  dias.length > i ? dias[i] : '',
                  style: text.labelSmall!.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  static String _rotulo(double valor) {
    final String texto = valor == valor.roundToDouble()
        ? valor.toInt().toString()
        : valor.toStringAsFixed(1);
    return texto.replaceAll('.', ',');
  }
}
