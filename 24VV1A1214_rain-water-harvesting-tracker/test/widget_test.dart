import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('RainWaterApp smoke test and navigation test', (
    WidgetTester tester,
  ) async {
    // Set viewport size
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    // Build RainWaterApp and trigger a frame.
    await tester.pumpWidget(const RainWaterApp());

    // Verify that Dashboard is displayed
    expect(find.text('Rain Water Tracker'), findsWidgets);
    expect(find.text('Harvest Every Drop'), findsOneWidget);
    expect(find.text('Overview & Impact'), findsOneWidget);

    // Verify Navigation Bar items
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Calculator'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Usage & Guide'), findsOneWidget);

    // Navigate to Calculator tab via NavigationBar destination
    await tester.tap(find.text('Calculator'));
    await tester.pumpAndSettle();

    expect(find.text('Harvest Potential Calculator'), findsOneWidget);

    // Navigate to History tab via NavigationBar destination
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(find.text('Calculation History'), findsOneWidget);

    // Navigate to Usage & Guide tab via NavigationBar destination
    await tester.tap(find.text('Usage & Guide'));
    await tester.pumpAndSettle();

    expect(find.text('Water Usage & Coverage'), findsOneWidget);
    expect(find.text('Household Demand Planner'), findsOneWidget);
  });
}
