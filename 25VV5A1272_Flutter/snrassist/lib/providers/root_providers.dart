import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tracks whether Firebase was successfully initialized during startup.
/// Feature providers gate their work on this value once Firebase config is
/// added for each platform.
final firebaseReadyProvider = StateProvider<bool>((ref) => false);