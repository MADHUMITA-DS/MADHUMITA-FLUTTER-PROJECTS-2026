import 'package:flutter_test/flutter_test.dart';
import 'package:skillx/main.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUpAll(() async {
    await Supabase.initialize(
      url: 'https://gmjkglhvggmcjtlxjslw.supabase.co',
      publishableKey: 'sb_publishable_1W2ZR-zNoIiaHLG0uO6MzA_duYNPDEr',
    );
  });

  testWidgets('SkillX app loads', (WidgetTester tester) async {
    await tester.pumpWidget(
      const SkillXApp(),
    );

    await tester.pump();

    expect(find.byType(SkillXApp), findsOneWidget);
  });
}