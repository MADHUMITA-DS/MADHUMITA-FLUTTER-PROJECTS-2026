import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:portfolio/database/database_helper.dart';
import 'package:portfolio/models/ride.dart';
import 'package:portfolio/services/session_controller.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final database = DatabaseHelper.instance;
  var sequence = 0;

  setUp(() {
    SessionController.instance.signOut();
    sequence++;
  });

  Future<int> createRide({
    required String ownerId,
    int seatsAvailable = 3,
  }) async {
    SessionController.instance.signIn(
      email: '$ownerId@example.com',
      userId: ownerId,
    );
    return database.insertRide(
      Ride(
        driverName: ownerId,
        rating: 4.5,
        vehicle: 'Test Car',
        fromLocation: 'Test Origin $sequence',
        toLocation: 'Test Destination $sequence',
        date: 'Tomorrow',
        time: '9:00 AM',
        seatsAvailable: seatsAvailable,
        price: 50,
      ),
    );
  }

  test('a user can edit their own ride', () async {
    final rideId = await createRide(ownerId: 'user-A');

    final updated = await database.updateRide(
      Ride(
        id: rideId,
        userId: 'user-A',
        driverName: 'Updated Driver',
        rating: 4.8,
        vehicle: 'Updated Car',
        fromLocation: 'Updated Origin',
        toLocation: 'Updated Destination',
        date: 'Tomorrow',
        time: '10:00 AM',
        seatsAvailable: 2,
        price: 60,
      ),
    );

    expect(updated, 1);
    expect((await database.getRideById(rideId))?.driverName, 'Updated Driver');
  });

  test('a user cannot edit another user\'s ride', () async {
    final rideId = await createRide(ownerId: 'user-A');
    SessionController.instance.signIn(
      email: 'user-B@example.com',
      userId: 'user-B',
    );

    expect(
      () => database.updateRide(
        Ride(
          id: rideId,
          userId: 'user-A',
          driverName: 'Unauthorized Update',
          rating: 1,
          vehicle: 'Unauthorized Car',
          fromLocation: 'Origin',
          toLocation: 'Destination',
          date: 'Tomorrow',
          time: '9:00 AM',
          seatsAvailable: 1,
          price: 1,
        ),
      ),
      throwsA(isA<StateError>()),
    );
    expect((await database.getRideById(rideId))?.driverName, 'user-A');
  });

  test('a user can delete their own ride', () async {
    final rideId = await createRide(ownerId: 'user-A');

    expect(await database.deleteRide(rideId), 1);
    expect(await database.getRideById(rideId), isNull);
  });

  test('a user cannot delete another user\'s ride', () async {
    final rideId = await createRide(ownerId: 'user-A');
    SessionController.instance.signIn(
      email: 'user-B@example.com',
      userId: 'user-B',
    );

    expect(() => database.deleteRide(rideId), throwsA(isA<StateError>()));
    expect(await database.getRideById(rideId), isNotNull);
  });

  test('booking creation uses the current session user', () async {
    final rideId = await createRide(ownerId: 'user-A');
    SessionController.instance.signIn(
      email: 'user-B@example.com',
      userId: 'user-B',
    );

    final booking = await database.createBooking(
      rideId: rideId,
      seatsBooked: 1,
    );

    expect(booking.userId, 'user-B');
    await database.cancelBooking(booking.id!);
  });

  test('a user can cancel their own booking and restore a seat', () async {
    final rideId = await createRide(ownerId: 'user-A');
    SessionController.instance.signIn(
      email: 'user-B@example.com',
      userId: 'user-B',
    );
    final booking = await database.createBooking(
      rideId: rideId,
      seatsBooked: 1,
    );

    final cancelled = await database.cancelBooking(booking.id!);

    expect(cancelled.isCancelled, isTrue);
    expect((await database.getRideById(rideId))?.seatsAvailable, 3);
  });

  test('a user cannot cancel another user\'s booking', () async {
    final rideId = await createRide(ownerId: 'user-A');
    SessionController.instance.signIn(
      email: 'user-B@example.com',
      userId: 'user-B',
    );
    final booking = await database.createBooking(
      rideId: rideId,
      seatsBooked: 1,
    );
    SessionController.instance.signIn(
      email: 'user-A@example.com',
      userId: 'user-A',
    );

    expect(
      () => database.cancelBooking(booking.id!),
      throwsA(isA<StateError>()),
    );
    expect((await database.getRideById(rideId))?.seatsAvailable, 2);
    expect((await database.getBookingById(booking.id!))?.status, 'confirmed');

    SessionController.instance.signIn(
      email: 'user-B@example.com',
      userId: 'user-B',
    );
    await database.cancelBooking(booking.id!);
  });

  test('ride creation uses the current session user', () async {
    SessionController.instance.signIn(
      email: 'user-A@example.com',
      userId: 'user-A',
    );
    final rideId = await database.insertRide(
      Ride(
        userId: 'different-user',
        driverName: 'Session Owner',
        rating: 4,
        vehicle: 'Test Car',
        fromLocation: 'Session Origin $sequence',
        toLocation: 'Session Destination $sequence',
        date: 'Tomorrow',
        time: '9:00 AM',
        seatsAvailable: 2,
        price: 40,
      ),
    );

    expect((await database.getRideById(rideId))?.userId, 'user-A');
  });

  test('failed booking does not decrement seats or create a booking', () async {
    final rideId = await createRide(ownerId: 'user-A', seatsAvailable: 1);
    SessionController.instance.signIn(
      email: 'user-B@example.com',
      userId: 'user-B',
    );

    expect(
      () => database.createBooking(rideId: rideId, seatsBooked: 2),
      throwsA(isA<StateError>()),
    );
    expect((await database.getRideById(rideId))?.seatsAvailable, 1);
    expect(
      (await database.getAllBookings()).where((item) => item.rideId == rideId),
      isEmpty,
    );
  });
}
