import 'package:hive_flutter/hive_flutter.dart';

import 'app_models.dart';

class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  static const _usersBoxName = 'users';
  static const _servicesBoxName = 'services';
  static const _bookingsBoxName = 'bookings';
  static const _savedBoxName = 'saved_providers';

  late Box _users;
  late Box _services;
  late Box _bookings;
  late Box _savedProviders;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    await Hive.initFlutter();
    _users = await Hive.openBox(_usersBoxName);
    _services = await Hive.openBox(_servicesBoxName);
    _bookings = await Hive.openBox(_bookingsBoxName);
    _savedProviders = await Hive.openBox(_savedBoxName);
    _initialized = true;
    await _seedServices();
  }

  Future<void> _ensureInitialized() async {
    if (!_initialized) await initialize();
  }

  Future<void> _seedServices() async {
    if (_services.isNotEmpty) return;
    for (final service in services) {
      await _services.put(service.name, {
        'name': service.name,
        'count': service.count,
        'active': true,
      });
    }
  }

  Future<void> saveUser({
    required String name,
    required String email,
    required String role,
  }) async {
    await _ensureInitialized();
    await _users.put(email.toLowerCase(), {
      'name': name,
      'email': email.toLowerCase(),
      'role': role,
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  Map<String, dynamic>? getUser(String email) {
    if (!_initialized) return null;
    final value = _users.get(email.toLowerCase());
    if (value is! Map) return null;
    return Map<String, dynamic>.from(value);
  }

  List<Map<String, dynamic>> get users => !_initialized
      ? const []
      : _users.values
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

  Future<void> updateUser({
    required String email,
    required String name,
    required String phone,
    required String location,
  }) async {
    await _ensureInitialized();
    final existing = getUser(email) ?? <String, dynamic>{};
    await _users.put(email.toLowerCase(), {
      ...existing,
      'name': name,
      'email': email.toLowerCase(),
      'phone': phone,
      'location': location,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> saveBooking({
    required Provider provider,
    required String address,
    required DateTime date,
    required String note,
  }) async {
    await _ensureInitialized();
    await _bookings.add({
      'provider': provider.name,
      'service': provider.job,
      'address': address,
      'date': date.toIso8601String(),
      'note': note,
      'status': 'Requested',
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  List<Map<String, dynamic>> get bookings => !_initialized
      ? const []
      : _bookings.values
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList()
            .reversed
            .toList();

  List<Map<String, dynamic>> get bookingRecords => !_initialized
      ? const []
      : _bookings.keys
            .map(
              (key) => {
                'id': key,
                ...Map<String, dynamic>.from(_bookings.get(key) as Map),
              },
            )
            .toList()
            .reversed
            .toList();

  Future<void> updateBookingStatus(Object id, String status) async {
    await _ensureInitialized();
    final booking = _bookings.get(id);
    if (booking is! Map) return;
    await _bookings.put(id, {
      ...Map<String, dynamic>.from(booking),
      'status': status,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> setProviderSaved(String providerName, bool saved) async {
    await _ensureInitialized();
    if (saved) {
      await _savedProviders.put(providerName, true);
    } else {
      await _savedProviders.delete(providerName);
    }
  }

  bool isProviderSaved(String providerName) =>
      _initialized && _savedProviders.get(providerName) == true;

  List<Map<String, dynamic>> get serviceRecords => !_initialized
      ? const []
      : _services.values
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

  Future<void> addService(String name) async {
    await _ensureInitialized();
    await _services.put(name, {'name': name, 'count': 'New', 'active': true});
  }

  Future<void> setServiceActive(String name, bool active) async {
    await _ensureInitialized();
    final service = _services.get(name);
    if (service is! Map) return;
    await _services.put(name, {
      ...Map<String, dynamic>.from(service),
      'active': active,
    });
  }
}
