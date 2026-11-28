import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:green_habit_tracker/database/database_helper.dart';
import 'package:green_habit_tracker/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    DatabaseHelper.ensureFfiInitialized();
  });

  testWidgets('Green Habit App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const GreenHabitApp());
    expect(find.byType(MaterialApp), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
  });
}
