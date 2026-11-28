import 'package:flutter_test/flutter_test.dart';
import 'package:food_develop_app/main.dart';

void main() {
  testWidgets('FoodShare app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const FoodShareApp());

    expect(find.text('FoodShare'), findsOneWidget);
    expect(find.text('Share Food. Share Hope.'), findsOneWidget);
    expect(find.text('LOGIN'), findsOneWidget);
    expect(
      find.text("Don't have an account? Register"),
      findsOneWidget,
    );
  });
}