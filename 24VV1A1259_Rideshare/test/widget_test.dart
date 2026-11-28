import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:portfolio/screens/login_screen.dart';
import 'package:portfolio/services/session_controller.dart';

void main() {
  setUp(() {
    SessionController.instance.signOut();
  });

  testWidgets('starts on the Welcome screen', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));
    await tester.pump();

    expect(find.text('Share the ride.'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('validates password confirmation during sign up', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SignUpScreen()));
    await tester.pump();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Test User');
    await tester.enterText(fields.at(1), 'test-${DateTime.now().microsecondsSinceEpoch}@example.com');
    await tester.enterText(fields.at(2), '9876543210');
    await tester.enterText(fields.at(3), 'password');
    await tester.enterText(fields.at(4), 'different');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create Account'));
    await tester.pump();

    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(find.text('Your details'), findsOneWidget);
  });

  testWidgets('renders the complete sign up form', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SignUpScreen()));
    await tester.pump();

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(5));
    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
  });

  testWidgets('renders sign in form', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen(fromWelcome: true)));
    await tester.pump();
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });
}
