import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:snrassist/app.dart';

void main() {
  testWidgets('app boots to splash with logo and Get Started button',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: SnrAssistApp()),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 900));

    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Care for your family, one tap at a time.'),
        findsOneWidget);
  });

  testWidgets('tapping Get Started opens the role selection landing page',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: SnrAssistApp()),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 900));

    await tester.ensureVisible(find.text('Get Started'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Get Started'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Who is this app for?'), findsOneWidget);
    expect(find.text('I am a Senior'), findsOneWidget);
    expect(find.text('I am a Caregiver / Admin'), findsOneWidget);
  });
}