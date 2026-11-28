import 'package:flutter_test/flutter_test.dart';

import 'package:vastradaan/main.dart';

void main() {
  testWidgets('displays the VastraDaan splash screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const VastraDaanApp());

    expect(find.text('VastraDaan'), findsOneWidget);
    expect(find.text('Share Clothes. Spread Hope.'), findsOneWidget);
  });
}
