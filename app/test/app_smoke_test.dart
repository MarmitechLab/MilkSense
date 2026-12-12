import 'package:flutter_test/flutter_test.dart';
import 'package:milksense/widgets/milksense_logo.dart';

import 'helpers/test_harness.dart';

void main() {
  testWidgets('o app monta e mostra o nome MilkSense', (tester) async {
    final harness = TestHarness();
    addTearDown(harness.dispose);

    await tester.pumpWidget(harness.app());

    expect(find.text('MilkSense'), findsOneWidget);
    expect(find.byType(MilkSenseLogo), findsOneWidget);
  });
}
