import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:animalrescue/models/animal_listing.dart';
import 'package:animalrescue/models/rescue_pet.dart';
import 'package:animalrescue/models/rescue_report.dart';
import 'package:animalrescue/screens/admin_dashboard_page.dart';
import 'package:animalrescue/screens/add_animal_page.dart';
import 'package:animalrescue/screens/pet_card.dart';
import 'package:animalrescue/screens/pet_details_page.dart';
import 'package:animalrescue/screens/profile_page.dart';
import 'package:animalrescue/main.dart';
import 'package:animalrescue/services/animal_rescue_database.dart';

void main() {
  testWidgets('sign in opens the rescue home and logout returns to sign in', (
    tester,
  ) async {
    await tester.pumpWidget(
      AnimalRescueApp(database: AnimalRescueDatabase.inMemory()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Find your\nnew best friend'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('login-email')),
      'alex@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'rescue123',
    );
    await tester.ensureVisible(find.byKey(const Key('login-submit')));
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Hello, Alex 👋'), findsOneWidget);
    expect(find.text('Meet your match'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('alex@example.com'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Log out'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ProfilePage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Find your\nnew best friend'), findsOneWidget);
  });

  testWidgets('registration form validates required information', (
    tester,
  ) async {
    await tester.pumpWidget(
      AnimalRescueApp(database: AnimalRescueDatabase.inMemory()),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Register'));
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('login-submit')));
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your name'), findsOneWidget);
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Use at least 6 characters'), findsOneWidget);
  });

  testWidgets('animal listing requires its rescue details and real photo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var submitted = false;
    await tester.pumpWidget(
      MaterialApp(home: AddAnimalPage(onSubmit: (_) async => submitted = true)),
    );

    tester
        .widget<FilledButton>(find.byKey(const Key('animal-submit')))
        .onPressed!
        .call();
    await tester.pumpAndSettle();

    expect(submitted, isFalse);
    expect(find.text('Enter the breed'), findsOneWidget);
    expect(find.text('Enter the age'), findsOneWidget);
    expect(find.text('Enter the animal’s condition'), findsOneWidget);
    expect(find.text('Enter a weight greater than zero'), findsOneWidget);
    expect(find.text('Enter where the animal was found'), findsOneWidget);
    expect(find.text('Enter a valid HTTPS image URL'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Enter a name')).dy, greaterThan(0));
    expect(
      find.text('Please complete the highlighted fields.'),
      findsOneWidget,
    );
  });

  testWidgets('animal submissions are reviewed before appearing in Explore', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      AnimalRescueApp(database: AnimalRescueDatabase.inMemory()),
    );
    await tester.pumpAndSettle();
    await _signIn(tester);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Add an animal for adoption'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ProfilePage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Add an animal for adoption'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('animal-pick-photo')), findsOneWidget);
    await _enterAnimalField(tester, 'animal-name', 'Maple');
    await _enterAnimalField(tester, 'animal-breed', 'Border collie');
    await _enterAnimalField(tester, 'animal-age', '2 years');
    await _enterAnimalField(
      tester,
      'animal-condition',
      'Healthy and vaccinated',
    );
    await _enterAnimalField(tester, 'animal-weight', '18.5');
    await _enterAnimalField(tester, 'animal-location', 'Central Park');
    await _enterAnimalField(
      tester,
      'animal-description',
      'Friendly and playful.',
    );
    await _enterAnimalField(
      tester,
      'animal-image-url',
      'https://example.com/maple.jpg',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    tester
        .widget<FilledButton>(find.byKey(const Key('animal-submit')))
        .onPressed!
        .call();
    await tester.pumpAndSettle();

    expect(find.byType(AddAnimalPage), findsNothing);
    expect(find.text('Listing submitted'), findsOneWidget);
    await tester.tap(find.text('Back to the app'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Admin dashboard'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ProfilePage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Admin dashboard'));
    await tester.pumpAndSettle();

    expect(find.text('Pending submissions (1)'), findsOneWidget);
    expect(find.text('Border collie · 2 years'), findsOneWidget);
    expect(find.text('Found: Central Park   •   18.5 kg'), findsOneWidget);
    expect(find.text('Condition: Healthy and vaccinated'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Approve'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(AdminDashboardPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();
    expect(find.text('Reviewed (1)'), findsOneWidget);
    expect(find.text('Maple · Border collie'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Maple');
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(PetCard), matching: find.text('Maple')),
      findsOneWidget,
    );
    expect(find.text('2 years · Border collie'), findsOneWidget);
    await tester.tap(
      find.descendant(of: find.byType(PetCard), matching: find.text('Maple')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PetDetailsPage), findsOneWidget);
    expect(find.text('Found at: '), findsOneWidget);
    expect(find.text('Weight: '), findsOneWidget);
    expect(find.text('Condition: '), findsOneWidget);
    expect(find.text('18.5 kg'), findsWidgets);
    expect(find.text('Healthy and vaccinated'), findsWidgets);
  });

  testWidgets(
    'rescue report saves and opens the confirmation and report list',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        AnimalRescueApp(database: AnimalRescueDatabase.inMemory()),
      );
      await tester.pumpAndSettle();
      await _signIn(tester);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Report an animal in need'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('report-animal')),
        'Injured dog',
      );
      await tester.enterText(
        find.byKey(const Key('report-location')),
        'Riverside Park',
      );
      await tester.enterText(
        find.byKey(const Key('report-details')),
        'The dog appears injured and needs help.',
      );
      await tester.tap(find.byKey(const Key('report-submit')));
      await tester.pumpAndSettle();

      expect(find.text('Report saved'), findsOneWidget);
      await tester.tap(find.text('Back to the app'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('My rescue reports'),
        300,
        scrollable: find
            .descendant(
              of: find.byType(ProfilePage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('My rescue reports'));
      await tester.pumpAndSettle();
      expect(find.text('Injured dog'), findsOneWidget);
      expect(find.text('Location: Riverside Park'), findsOneWidget);
    },
  );

  test(
    'local database persists listing moderation and rescue reports',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'animalrescue-db-test-',
      );
      addTearDown(() async {
        if (directory.existsSync()) await directory.delete(recursive: true);
      });

      final database = await AnimalRescueDatabase.openAt(directory.path);
      final listing = AnimalListing(
        pet: RescuePet(
          id: 'database-test-pet',
          name: 'Clover',
          type: 'Cat',
          breed: 'Tabby',
          age: '1 year',
          gender: 'Female',
          location: 'Riverside Park',
          emoji: '🐱',
          background: Color(0xFFE3EEE5),
          description: 'Gentle and curious.',
          condition: 'Healthy',
          weightKg: 4.2,
          imageUrl: 'https://example.com/clover.jpg',
          imageBytes: Uint8List.fromList([1, 2, 3, 4]),
        ),
        submittedBy: 'Alex',
      );
      final report = RescueReport(
        id: 'database-test-report',
        animalType: 'Dog',
        location: 'Riverside Park',
        details: 'An injured dog needs help.',
        submittedAt: DateTime(2026, 10, 31),
      );
      await database.saveListing(listing);
      await database.saveListing(
        listing.copyWith(status: ListingStatus.approved),
      );
      await database.saveReport(report);
      await database.close();

      final reopened = await AnimalRescueDatabase.openAt(directory.path);
      addTearDown(reopened.close);
      final listings = await reopened.loadListings();
      final reports = await reopened.loadReports();

      expect(listings, hasLength(1));
      expect(listings.single.status, ListingStatus.approved);
      expect(listings.single.pet.name, 'Clover');
      expect(listings.single.pet.weightKg, 4.2);
      expect(listings.single.pet.imageBytes, [1, 2, 3, 4]);
      expect(reports, hasLength(1));
      expect(reports.single.details, report.details);
    },
  );
}

Future<void> _signIn(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('login-email')),
    'alex@example.com',
  );
  await tester.enterText(find.byKey(const Key('login-password')), 'rescue123');
  await tester.ensureVisible(find.byKey(const Key('login-submit')));
  await tester.tap(find.byKey(const Key('login-submit')));
  await tester.pumpAndSettle();
}

Future<void> _enterAnimalField(
  WidgetTester tester,
  String key,
  String value,
) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.enterText(finder, value);
}
