import 'package:flutter_test/flutter_test.dart';

import 'package:eco_challenge_app/main.dart';

void main() {
  testWidgets('app shows eco challenge home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const EcoChallengeApp());

    expect(find.text('Eco Challenge'), findsOneWidget);
    expect(find.text('Hello, Eco Warrior! 👋'), findsOneWidget);
  });
}
