import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/app/app.dart';
import 'package:smart_parking/models/parking_slot.dart';
import 'package:smart_parking/widgets/slot_widget.dart';

Future<void> _login(WidgetTester tester) async {
  await tester.pumpWidget(const SmartParkingApp());
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();

  // Click through onboarding
  await tester.tap(find.text('Next'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Next'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Get Started'));
  await tester.pumpAndSettle();

  // Login with pre-filled demo credentials
  await tester.tap(find.text('Login'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('App launches and shows splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartParkingApp());
    expect(find.text('Smart Parking'), findsOneWidget);

    // Let the splash timer (2s) and navigation complete so no timers remain pending.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });

  testWidgets('Splash navigates to onboarding then login', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartParkingApp());

    // Advance past splash
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    // Onboarding screen visible
    expect(find.text('Find Parking Easily'), findsOneWidget);

    // Click through onboarding
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    // Login screen visible
    expect(find.text('Welcome Back'), findsOneWidget);
  });

  testWidgets('Login leads to home dashboard with parking cards', (WidgetTester tester) async {
    await _login(tester);

    // Home dashboard greeting
    expect(find.textContaining('Hello,'), findsOneWidget);
    expect(find.text('Nearby Parking'), findsOneWidget);

    // Parking card from mock data visible
    expect(find.text('City Center Parking'), findsOneWidget);
  });

  testWidgets('Parking card opens detail screen', (WidgetTester tester) async {
    await _login(tester);

    // Open first parking card
    await tester.ensureVisible(find.text('City Center Parking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('City Center Parking'));
    await tester.pumpAndSettle();

    // Detail screen visible
    expect(find.text('Parking Details'), findsOneWidget);
    expect(find.text('Select Slot'), findsOneWidget);
    expect(find.text('Facilities'), findsOneWidget);
  });

  testWidgets('Slot selection shows parking grid and legend', (WidgetTester tester) async {
    await _login(tester);

    await tester.ensureVisible(find.text('City Center Parking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('City Center Parking'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Select Slot'));
    await tester.pumpAndSettle();

    // Slot selection screen with legend
    expect(find.text('Available'), findsOneWidget);
    expect(find.text('Occupied'), findsOneWidget);
    expect(find.text('Ground'), findsOneWidget);
  });

  testWidgets('Full booking flow ends on confirmation screen', (WidgetTester tester) async {
    await _login(tester);

    await tester.ensureVisible(find.text('City Center Parking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('City Center Parking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select Slot'));
    await tester.pumpAndSettle();

    // Select first available slot
    final availableSlot = tester
        .widgetList<SlotWidget>(find.byType(SlotWidget))
        .firstWhere((w) => w.slot.status == SlotStatus.available);
    await tester.tap(find.byWidget(availableSlot));
    await tester.pumpAndSettle();

    // Booking form
    await tester.tap(find.text('Continue Booking'));
    await tester.pumpAndSettle();
    expect(find.text('Book Parking'), findsOneWidget);
    expect(find.text('Booking Summary'), findsOneWidget);

    // Proceed to payment
    await tester.tap(find.text('Proceed to Payment'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pay Now'), findsOneWidget);

    // Pay (UPI selected by default)
    await tester.tap(find.textContaining('Pay Now'));
    await tester.pumpAndSettle();

    // Confirmation screen (heading also appears in the success snackbar)
    expect(find.text('Booking Confirmed!'), findsNWidgets(2));
    expect(find.text('SPB-1002'), findsOneWidget);
    expect(find.byIcon(Icons.qr_code_2_rounded), findsOneWidget);
  });

  testWidgets('Booking appears in history and can be cancelled', (WidgetTester tester) async {
    await _login(tester);

    await tester.ensureVisible(find.text('City Center Parking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('City Center Parking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select Slot'));
    await tester.pumpAndSettle();

    final availableSlot = tester
        .widgetList<SlotWidget>(find.byType(SlotWidget))
        .firstWhere((w) => w.slot.status == SlotStatus.available);
    await tester.tap(find.byWidget(availableSlot));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue Booking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Proceed to Payment'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Pay Now'));
    await tester.pumpAndSettle();

    // Open booking history from confirmation
    await tester.ensureVisible(find.text('View Booking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View Booking'));
    await tester.pumpAndSettle();
    expect(find.text('Booking History'), findsOneWidget);

    // Let the previous "Booking Confirmed!" snackbar expire so the cancel
    // snackbar can be shown (ScaffoldMessenger queues snackbars).
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // The new upcoming booking has a cancel option
    final cancelButton = find.text('Cancel');
    expect(cancelButton, findsOneWidget);

    await tester.tap(cancelButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel Booking'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Booking cancelled'), findsOneWidget);
  });
}