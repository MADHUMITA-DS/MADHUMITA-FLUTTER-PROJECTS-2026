import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recycling_tracker/main.dart';
import 'package:recycling_tracker/screens/admin/admin_pickup_requests_screen.dart';
import 'package:recycling_tracker/services/local_data_service.dart';

/// These tests drive the app like a user would, to make sure that every
/// screen can be reached and that adding waste / a pickup really updates
/// the local (in memory) data.
void main() {
  /// A tall phone sized viewport. The test font renders wider than a real one,
  /// so a bit of extra width keeps the layout assertions meaningful.
  void usePhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 2;
    // The app only repeats an animation forever when nothing asked for reduced
    // motion, so the "live" pulse never blocks pumpAndSettle here.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  Future<void> pumpApp(WidgetTester tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      RecyclingTrackerApp(dataService: LocalDataService()),
    );
    await tester.pumpAndSettle();
  }

  /// Taps a bottom navigation tab (the label also appears elsewhere).
  Future<void> tapTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Taps a menu entry inside a scrollable list, scrolling it into view.
  Future<void> scrollAndTap(WidgetTester tester, String label) async {
    final finder = find.text(label).last;
    await tester.scrollUntilVisible(
      finder,
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Welcome -> Login -> fill the form -> press Login.
  Future<void> login(WidgetTester tester, String email, String password) async {
    final loginButton = find.widgetWithText(OutlinedButton, 'Login');
    await tester.ensureVisible(loginButton);
    await tester.pumpAndSettle();
    await tester.tap(loginButton);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email / Username'),
      email,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      password,
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pumpAndSettle();
  }

  testWidgets('user login opens the user dashboard', (tester) async {
    await pumpApp(tester);
    await login(tester, 'user@test.com', '123456');

    expect(find.text('Hello, Ananya 👋'), findsOneWidget);
    expect(
      find.text('Madhurawada - Flat 12, Sunrise Apartments, 3rd Cross'),
      findsOneWidget,
    );
  });

  testWidgets('wrong password shows an error message', (tester) async {
    await pumpApp(tester);
    await login(tester, 'user@test.com', 'wrongpass');

    expect(find.text('Incorrect password. Please try again.'), findsOneWidget);
    expect(find.text('Hello, Ananya 👋'), findsNothing);
  });

  testWidgets('every user tab and detail screen is reachable', (tester) async {
    await pumpApp(tester);
    await login(tester, 'user@test.com', '123456');

    // Bottom navigation tabs.
    for (final tab in ['Add Waste', 'Pickup', 'History', 'Profile']) {
      await tapTab(tester, tab);
      expect(find.byType(NavigationBar), findsOneWidget);
    }

    // Home again -> trackers.
    await tapTab(tester, 'Home');

    for (final entry in const {
      'Area Recycling Tracker': 'Area Recycling Tracker',
      'Recycling Bus Tracker': 'Recycling Bus Tracker',
    }.entries) {
      await scrollAndTap(tester, entry.key);
      expect(find.text(entry.value), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }

    // Profile options.
    await tapTab(tester, 'Profile');
    for (final option in const [
      'Edit Profile',
      'Change Password',
      'About App',
    ]) {
      await scrollAndTap(tester, option);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('adding waste increases the points and the history', (
    tester,
  ) async {
    await pumpApp(tester);
    await login(tester, 'user@test.com', '123456');

    expect(find.text('250 recycling points'), findsOneWidget);

    await tapTab(tester, 'Add Waste');

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Weight in kg'),
      '2.5',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Submit Waste'));
    await tester.pumpAndSettle();

    // Back on the dashboard with 25 extra points (2.5 kg x 10).
    expect(find.text('Hello, Ananya 👋'), findsOneWidget);
    expect(find.text('275 recycling points'), findsOneWidget);

    await tapTab(tester, 'History');
    expect(find.text('7'), findsWidgets);
  });

  testWidgets('a pickup request is created with the pending status', (
    tester,
  ) async {
    await pumpApp(tester);
    await login(tester, 'user@test.com', '123456');

    await tapTab(tester, 'Pickup');
    expect(find.text('5'), findsWidgets);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Request Pickup'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Approximate weight (kg)'),
      '3',
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(ElevatedButton, 'Request Pickup').last,
    );
    await tester.pumpAndSettle();

    expect(find.text('Pickup request submitted successfully.'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // The new request is listed with the "Pending" status.
    expect(find.text('6'), findsWidgets);
    expect(find.text('Pending'), findsWidgets);
  });

  testWidgets('admin can open every management screen', (tester) async {
    await pumpApp(tester);
    await login(tester, 'admin@test.com', 'admin123');

    expect(find.text('Admin Dashboard'), findsWidgets);

    const screens = {
      'Users': 'Users',
      'Areas': 'Areas',
      'Recycling Buses': 'Recycling Buses',
      'Pickup Requests': 'Pickup Requests',
      'Waste Verification': 'Waste Verification',
      'Area Tracker': 'Area Recycling Tracker',
      'Reports': 'Reports',
      'Admin Profile': 'Admin Profile',
    };

    for (final entry in screens.entries) {
      await scrollAndTap(tester, entry.key);
      expect(
        find.text(entry.value),
        findsWidgets,
        reason: 'screen "${entry.value}" did not open',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('admin can verify a waste record', (tester) async {
    await pumpApp(tester);
    await login(tester, 'admin@test.com', 'admin123');

    await scrollAndTap(tester, 'Waste Verification');

    // Filter on the pending records and verify the first one.
    await tester.tap(find.text('Pending (3)'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Verify').first);
    await tester.pumpAndSettle();

    expect(find.text('Record WR-1005 verified.'), findsOneWidget);
  });

  testWidgets('admin can assign a bus to a pending request', (tester) async {
    await pumpApp(tester);
    await login(tester, 'admin@test.com', 'admin123');

    await scrollAndTap(tester, 'Pickup Requests');

    await tester.tap(find.text('Assign').first);
    await tester.pumpAndSettle();
    // The bus number appears in the list and in the row subtitle.
    final busOption = find.descendant(
      of: find.byType(AssignBusDialog),
      matching: find.text('Bus RT-102'),
    );
    await tester.tap(busOption.first);
    await tester.pumpAndSettle();

    expect(find.text('Request PK-2001 assigned to RT-102.'), findsOneWidget);
  });
}
