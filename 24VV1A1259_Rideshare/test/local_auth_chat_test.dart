import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:portfolio/database/database_helper.dart';
import 'package:portfolio/models/location_selection.dart';
import 'package:portfolio/models/ride.dart';
import 'package:portfolio/services/session_controller.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final helper = DatabaseHelper.instance;
  var sequence = 0;
  late String databasePath;

  setUp(() async {
    SessionController.instance.signOut();
    sequence++;
    databasePath = path.join(
      await getDatabasesPath(),
      'rideshare_auth_chat_$sequence.db',
    );
    await deleteDatabase(databasePath);
    await helper.configureDatabasePathForTesting(databasePath);
  });

  tearDown(() async {
    await helper.configureDatabasePathForTesting('$databasePath.closed');
    await deleteDatabase(databasePath);
  });

  Future<String> createAccount(String name, String suffix) async {
    final user = await helper.createUser(
      name: name,
      email: '$suffix@example.test',
      phone: '',
      password: 'secure-pass-$suffix',
    );
    return user.id;
  }

  Future<void> signInAs(String userId, String name) async {
    SessionController.instance.signIn(
      email: '$name@example.test',
      userId: userId,
    );
  }

  test('registration hashes passwords with unique per-account salts', () async {
    final firstId = await createAccount('First User', 'first');
    final secondId = await createAccount('Second User', 'second');
    final db = await helper.database;
    final users = await db.query(
      DatabaseHelper.tableUsers,
      columns: [
        'password',
        'password_hash',
        'password_salt',
        'password_scheme',
      ],
      where: 'id IN (?, ?)',
      whereArgs: [firstId, secondId],
      orderBy: 'id',
    );

    expect(users, hasLength(2));
    expect(users.map((row) => row['password']).toSet(), {''});
    expect(users.map((row) => row['password_hash']).toSet().length, 2);
    expect(users.map((row) => row['password_salt']).toSet().length, 2);
    expect(users.map((row) => row['password_scheme']).toSet(), {
      'pbkdf2-sha256-v1',
    });
  });

  test(
    'registration rejects duplicate email and invalid credentials input',
    () async {
      await createAccount('First User', 'duplicate');
      await expectLater(
        helper.createUser(
          name: 'Another User',
          email: 'DUPLICATE@example.test',
          phone: '',
          password: 'another-secure-pass',
        ),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        helper.createUser(
          name: 'Invalid Email',
          email: 'not-an-email',
          phone: '',
          password: 'another-secure-pass',
        ),
        throwsArgumentError,
      );
      await expectLater(
        helper.createUser(
          name: 'Short Password',
          email: 'short@example.test',
          phone: '',
          password: 'short',
        ),
        throwsArgumentError,
      );
    },
  );

  test(
    'registered credentials authenticate and incorrect passwords fail',
    () async {
      final userId = await createAccount('First User', 'first');

      expect(
        (await helper.authenticate(
          email: 'FIRST@example.test',
          password: 'secure-pass-first',
        ))?.id,
        userId,
      );
      expect(
        await helper.authenticate(
          email: 'missing@example.test',
          password: 'secure-pass-first',
        ),
        isNull,
      );
      expect(
        await helper.authenticate(
          email: 'first@example.test',
          password: 'incorrect-password',
        ),
        isNull,
      );
    },
  );

  test('session is restored from SQLite and cleared on logout', () async {
    final userId = await createAccount('First User', 'first');
    final user = await helper.authenticate(
      email: 'first@example.test',
      password: 'secure-pass-first',
    );
    expect(user, isNotNull);

    await helper.saveSession(userId);
    SessionController.instance.signIn(email: user!.email, userId: userId);
    expect((await helper.restoreSession())?.id, userId);

    await helper.clearSession();
    SessionController.instance.signOut();
    expect(SessionController.instance.isAuthenticated, isFalse);
    expect(await helper.restoreSession(), isNull);
  });

  test(
    'schema migration preserves existing rides, bookings, and users',
    () async {
      final oldDatabase = await openDatabase(
        databasePath,
        version: 8,
        onCreate: (db, _) async {
          await db.execute('''
          CREATE TABLE users (
            id TEXT PRIMARY KEY, name TEXT NOT NULL, email TEXT NOT NULL,
            phone TEXT NOT NULL DEFAULT '', password TEXT NOT NULL DEFAULT '',
            password_hash TEXT, password_salt TEXT
          )
        ''');
          await db.execute('''
          CREATE TABLE rides (
            id INTEGER PRIMARY KEY AUTOINCREMENT, userId TEXT NOT NULL,
            driverName TEXT NOT NULL, rating REAL NOT NULL, vehicle TEXT NOT NULL,
            fromLocation TEXT NOT NULL, toLocation TEXT NOT NULL, date TEXT NOT NULL,
            time TEXT NOT NULL, seatsAvailable INTEGER NOT NULL, price REAL NOT NULL
          )
        ''');
          await db.execute('''
          CREATE TABLE bookings (
            id INTEGER PRIMARY KEY AUTOINCREMENT, ride_id INTEGER NOT NULL,
            user_id TEXT NOT NULL, seats_booked INTEGER NOT NULL,
            total_price REAL NOT NULL, status TEXT NOT NULL, created_at TEXT NOT NULL,
            FOREIGN KEY (ride_id) REFERENCES rides (id)
          )
        ''');
          await db.insert('users', {
            'id': 'existing-user',
            'name': 'Existing User',
            'email': 'existing@example.test',
            'password': 'legacy-password',
          });
          await db.insert('rides', {
            'id': 42,
            'userId': 'existing-user',
            'driverName': 'Existing Driver',
            'rating': 4.5,
            'vehicle': 'Existing Car',
            'fromLocation': 'Old Origin',
            'toLocation': 'Old Destination',
            'date': 'Tomorrow',
            'time': '10:00 AM',
            'seatsAvailable': 2,
            'price': 35.0,
          });
          await db.insert('bookings', {
            'id': 51,
            'ride_id': 42,
            'user_id': 'existing-user',
            'seats_booked': 1,
            'total_price': 35.0,
            'status': 'confirmed',
            'created_at': '2026-01-01T10:00:00.000',
          });
        },
      );
      await oldDatabase.close();

      final migrated = await helper.database;
      expect(
        await migrated.query('rides', where: 'id = ?', whereArgs: [42]),
        hasLength(1),
      );
      expect(
        await migrated.query('bookings', where: 'id = ?', whereArgs: [51]),
        hasLength(1),
      );
      final rideColumns = await migrated.rawQuery('PRAGMA table_info(rides)');
      expect(
        rideColumns.map((column) => column['name']),
        containsAll([
          'fromLatitude',
          'fromLongitude',
          'toLatitude',
          'toLongitude',
        ]),
      );
      expect(
        await migrated.query(DatabaseHelper.tableRideSearchState),
        isEmpty,
      );
      expect(
        (await helper.authenticate(
          email: 'existing@example.test',
          password: 'legacy-password',
        ))?.id,
        'existing-user',
      );
      final migratedUser = (await migrated.query(
        'users',
        where: 'id = ?',
        whereArgs: ['existing-user'],
      )).single;
      expect(migratedUser['password'], '');
      expect(migratedUser['password_scheme'], 'pbkdf2-sha256-v1');
    },
  );

  test('selected endpoints and ride coordinates persist in SQLite', () async {
    const pickup = LocationSelection(
      address: 'Central Station, Sample City',
      latitude: 12.34,
      longitude: 56.78,
    );
    const dropoff = LocationSelection(
      address: 'Airport, Sample City',
      latitude: 22.56,
      longitude: 88.36,
    );
    const locations = RideSearchLocations(pickup: pickup, dropoff: dropoff);
    await helper.saveRideSearchLocations(locations);

    final restoredLocations = await helper.getRideSearchLocations();
    expect(restoredLocations.pickup?.latitude, pickup.latitude);
    expect(restoredLocations.dropoff?.longitude, dropoff.longitude);

    SessionController.instance.signIn(
      email: 'driver@example.test',
      userId: 'driver',
    );
    final rideId = await helper.insertRide(
      const Ride(
        driverName: 'Demo Driver',
        rating: 4.5,
        vehicle: 'Demo car',
        fromLocation: 'Central Station',
        toLocation: 'Airport',
        fromLatitude: 12.35,
        fromLongitude: 56.79,
        toLatitude: 22.57,
        toLongitude: 88.37,
        date: 'Tomorrow',
        time: '10:00 AM',
        seatsAvailable: 2,
        price: 25,
      ),
    );

    final matches = await helper.findRides(
      fromLocation: pickup.address,
      toLocation: dropoff.address,
      fromLatitude: pickup.latitude,
      fromLongitude: pickup.longitude,
      toLatitude: dropoff.latitude,
      toLongitude: dropoff.longitude,
    );
    expect(matches.map((ride) => ride.id), contains(rideId));
    final storedRide = await helper.getRideById(rideId);
    expect(storedRide?.fromLatitude, 12.35);
    expect(storedRide?.toLongitude, 88.37);
  });

  test(
    'conversation creation is unique per participant pair and ride context',
    () async {
      final firstId = await createAccount('First User', 'first');
      final secondId = await createAccount('Second User', 'second');
      await signInAs(firstId, 'first');
      final rideId = await helper.insertRide(
        const Ride(
          driverName: 'First User',
          rating: 4.5,
          vehicle: 'Demo car',
          fromLocation: 'Origin',
          toLocation: 'Destination',
          date: 'Tomorrow',
          time: '10:00 AM',
          seatsAvailable: 2,
          price: 20,
        ),
      );

      final first = await helper.startConversation(
        contactId: secondId,
        rideId: rideId,
      );
      final duplicate = await helper.startConversation(
        contactId: secondId,
        rideId: rideId,
      );
      final reversed = await helper.startConversation(
        contactId: secondId,
        rideId: rideId,
      );
      final general = await helper.startConversation(contactId: secondId);

      expect(duplicate.id, first.id);
      expect(reversed.id, first.id);
      expect(general.id, isNot(first.id));
      await expectLater(
        helper.startConversation(contactId: firstId),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        helper.startConversation(contactId: 'missing-user'),
        throwsA(isA<StateError>()),
      );
    },
  );

  test(
    'messages persist, update latest text, and unread counts clear on read',
    () async {
      final firstId = await createAccount('First User', 'first');
      final secondId = await createAccount('Second User', 'second');
      await signInAs(firstId, 'first');
      final conversation = await helper.startConversation(contactId: secondId);
      final sent = await helper.sendMessage(
        conversationId: conversation.id,
        body: '  Hello from the first account  ',
      );

      expect(sent.body, 'Hello from the first account');
      await expectLater(
        helper.sendMessage(conversationId: conversation.id, body: '   '),
        throwsArgumentError,
      );
      final storedConversation = (await helper.getConversations()).single;
      expect(storedConversation.lastMessage, 'Hello from the first account');
      expect(storedConversation.lastMessageAt, sent.createdAt);

      await signInAs(secondId, 'second');
      expect((await helper.getConversations()).single.unreadCount, 1);
      final messages = await helper.getMessages(conversation.id);
      expect(messages.map((message) => message.body), [
        'Hello from the first account',
      ]);
      expect(messages.single.isRead, isTrue);
      expect((await helper.getConversations()).single.unreadCount, 0);

      final db = await helper.database;
      expect(
        await db.query(
          DatabaseHelper.tableMessages,
          where: 'id = ?',
          whereArgs: [sent.id],
        ),
        hasLength(1),
      );
    },
  );

  test(
    'conversations are isolated by participant pair and guests are restricted',
    () async {
      final firstId = await createAccount('First User', 'first');
      final secondId = await createAccount('Second User', 'second');
      final thirdId = await createAccount('Third User', 'third');
      await signInAs(firstId, 'first');
      final withSecond = await helper.startConversation(contactId: secondId);
      final withThird = await helper.startConversation(contactId: thirdId);
      await helper.sendMessage(
        conversationId: withSecond.id,
        body: 'Only for the second account',
      );

      final firstConversations = await helper.getConversations();
      expect(firstConversations, hasLength(2));
      expect(
        firstConversations
            .singleWhere((item) => item.id == withThird.id)
            .lastMessage,
        isNull,
      );
      SessionController.instance.signOut();
      await expectLater(helper.getConversations(), throwsA(isA<StateError>()));
      await expectLater(
        helper.sendMessage(
          conversationId: withSecond.id,
          body: 'Guest message',
        ),
        throwsA(isA<StateError>()),
      );
    },
  );
}
