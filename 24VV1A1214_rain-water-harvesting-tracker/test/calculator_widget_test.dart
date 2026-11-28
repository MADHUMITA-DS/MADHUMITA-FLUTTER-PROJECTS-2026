import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/screens/calculator_screen.dart';

void main() {
  testWidgets('CalculatorScreen renders inputs and computes result', (
    WidgetTester tester,
  ) async {
    // Set a large enough surface size so all elements are rendered
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const MaterialApp(home: CalculatorScreen()));

    // Initial state: area = 120, rainfall = 50, metalSheet (0.90) -> 120 * 50 * 0.9 = 5400.0 L
    expect(find.byKey(const Key('roof_area_field')), findsOneWidget);
    expect(find.byKey(const Key('rainfall_field')), findsOneWidget);
    expect(find.text('5400.0 Liters'), findsOneWidget);

    // Enter new rainfall: 100
    await tester.enterText(find.byKey(const Key('rainfall_field')), '100');
    await tester.pump();

    // 120 * 100 * 0.9 = 10800.0 L
    expect(find.text('10800.0 Liters'), findsOneWidget);

    // Scroll to and tap Save to History
    await tester.ensureVisible(find.byKey(const Key('save_history_button')));
    await tester.tap(find.byKey(const Key('save_history_button')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // Verify snackbar feedback
    expect(find.text('Calculation saved to History!'), findsOneWidget);
  });
}
