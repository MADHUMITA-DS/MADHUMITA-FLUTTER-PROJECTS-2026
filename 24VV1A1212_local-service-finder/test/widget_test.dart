import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sramic/main.dart';

void main() {
  testWidgets('SRAMIC home screen renders key discovery content', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SramicApp());

    expect(find.text('SRAMIC'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('What can we help with?'), findsOneWidget);
    expect(find.text('Browse services'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Popular near you'), findsOneWidget);
    await tester.tap(find.text('Maya’s Home Care'));
    await tester.pumpAndSettle();
    expect(find.text('Professional profile'), findsOneWidget);
    expect(find.text('Availability'), findsOneWidget);
    expect(find.text('Request a booking'), findsOneWidget);
  });

  testWidgets('bottom navigation opens the explore page', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SramicApp());

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();

    expect(find.text('Find trusted people for every task.'), findsOneWidget);
  });
}
