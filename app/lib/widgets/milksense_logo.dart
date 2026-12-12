import 'package:material_ui/material_ui.dart';

/// Ícone oficial do MilkSense para uso em superfícies do aplicativo.
class MilkSenseLogo extends StatelessWidget {
  const MilkSenseLogo({
    super.key,
    this.size = 32,
    this.semanticLabel = 'Logo MilkSense',
  });

  static const String assetPath = 'assets/images/milksense-icon.png';

  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.23),
      child: Image.asset(
        assetPath,
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
        semanticLabel: semanticLabel,
      ),
    );
  }
}
