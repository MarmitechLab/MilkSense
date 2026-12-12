import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:milksense/widgets/milksense_logo.dart';

void main() {
  testWidgets('usa o asset oficial no tamanho solicitado', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: MilkSenseLogo(size: 40))),
      ),
    );

    final Finder imageFinder = find.descendant(
      of: find.byType(MilkSenseLogo),
      matching: find.byType(Image),
    );
    final Image image = tester.widget<Image>(imageFinder);
    final AssetImage provider = image.image as AssetImage;

    expect(provider.assetName, MilkSenseLogo.assetPath);
    expect(tester.getSize(imageFinder), const Size(40, 40));
  });
}
