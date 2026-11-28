import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recycling_tracker/main.dart';
import 'package:recycling_tracker/services/local_data_service.dart';

void main() {
  testWidgets('welcome screen is shown first', (WidgetTester tester) async {
    await tester.pumpWidget(
      RecyclingTrackerApp(dataService: LocalDataService()),
    );

    expect(find.text('Recycling Tracker'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('login button opens the login screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      RecyclingTrackerApp(dataService: LocalDataService()),
    );

    final loginButton = find.widgetWithText(OutlinedButton, 'Login');
    await tester.ensureVisible(loginButton);
    await tester.pumpAndSettle();
    await tester.tap(loginButton);
    await tester.pumpAndSettle();

    expect(find.text('Welcome back!'), findsOneWidget);
    expect(find.text('Email / Username'), findsOneWidget);
  });

  test('the dummy login data is loaded', () {
    final data = LocalDataService();

    expect(data.login(email: 'user@test.com', password: '123456'), isNull);
    expect(data.currentUser?.role.name, 'user');
    expect(data.login(email: 'admin@test.com', password: 'wrong'), isNotNull);

    expect(data.login(email: 'admin@test.com', password: 'admin123'), isNull);
    expect(data.currentUser?.role.name, 'admin');
  });
}
