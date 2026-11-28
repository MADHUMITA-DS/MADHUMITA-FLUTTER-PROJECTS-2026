import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:water_consumption_tracker/screens/login_screen.dart';

void main() {
  testWidgets('app loads into the login flow', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });
}
