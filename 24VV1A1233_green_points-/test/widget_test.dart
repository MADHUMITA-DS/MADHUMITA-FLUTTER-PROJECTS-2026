import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:green_points/app.dart';
import 'package:green_points/models.dart';
import 'package:green_points/repository.dart';

void main() {
  testWidgets('logged-out users see the login form', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AuthScreen())),
    );

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);

    await tester.tap(find.text('Log In'));
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
  });

  testWidgets('registration and forgot-password screens are reachable', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AuthScreen())),
    );

    await tester.tap(find.text('Register').last);
    await tester.pumpAndSettle();
    expect(find.text('Confirm password'), findsOneWidget);
    expect(find.text('Create account'), findsNWidgets(2));
    final createButton = find.text('Create account').last;
    await tester.ensureVisible(createButton);
    await tester.tap(createButton);
    await tester.pumpAndSettle();
    expect(find.text('Enter your name.'), findsOneWidget);

    await tester.tap(find.text('Login').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Forgot password?'));
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Reset password'), findsOneWidget);
    expect(find.text('Send reset link'), findsOneWidget);
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
  });

  testWidgets('splash animation completes after its display interval', (
    tester,
  ) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(home: SplashScreen(onComplete: () => completed = true)),
    );

    expect(find.text('Small Actions. Greener Future.'), findsOneWidget);
    expect(completed, isFalse);

    await tester.pump(const Duration(milliseconds: 2399));
    expect(completed, isFalse);
    await tester.pump(const Duration(milliseconds: 10));
    expect(completed, isTrue);
  });

  testWidgets('startup shows splash before Firebase setup guidance', (
    tester,
  ) async {
    await tester.pumpWidget(
      const GreenPointsApp(
        firebaseConfigurationError: 'Firebase configuration is missing.',
      ),
    );

    expect(find.text('Green Points & Rewards'), findsOneWidget);
    expect(find.text('Small Actions. Greener Future.'), findsOneWidget);
    expect(find.text('Connect Firebase to continue'), findsNothing);

    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('Connect Firebase to continue'), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
  });

  test('email validation rejects malformed addresses', () {
    expect(AppRepository.isValidEmail('person@example.org'), isTrue);
    expect(AppRepository.isValidEmail('not-an-email'), isFalse);
  });

  test('new profile model defaults to zero points and no achievements', () {
    final user = AppUser(
      uid: 'new-user',
      fullName: 'New User',
      email: 'new@example.org',
      photoUrl: '',
      createdAt: DateTime(2026),
    );

    expect(user.availablePoints, 0);
    expect(user.lifetimePoints, 0);
    expect(user.totalPointsSpent, 0);
    expect(user.achievements, isEmpty);
  });
}
