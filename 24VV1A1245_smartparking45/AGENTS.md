# smart_parking

Flutter app (Dart SDK ^3.13.2). Smart Parking System — a college project mimicking a commercial parking app.

## Commands

```bash
flutter analyze        # lint (flutter_lints/flutter.yaml)
flutter test           # unit/widget tests
flutter run -d chrome  # dev on Chrome
flutter build apk      # signed release APK (uses ANDROID_HOME=C:\Users\rohit\AppData\Local\Android\Sdk)
```

Run `flutter pub get` after any `pubspec.yaml` change.

## Architecture

- `lib/main.dart` — entrypoint; runs `SmartParkingApp`
- `lib/app/` — `app.dart` (root MaterialApp + MultiProvider), `theme.dart` (M3 indigo theme), `routes.dart` (all named routes here, toggle switch in `generateRoute`)
- `lib/models/` — strongly typed models (`User`, `ParkingLocation`, `ParkingSlot`, `Vehicle`, `Booking`, `Payment`, `AppNotification`, `ChatMessage`, `BookingDraft`, enums `SlotStatus`/`SlotType`/`ParkingType`/`BookingStatus`/`PaymentMethod`/`NotificationType`)
- `lib/data/mock_data.dart` — all mock data; **slot counts are derived** from the actual slot list (never pass `totalSlots`/`availableSlots` into `ParkingLocation` manually)
- `lib/services/` — mock services (auth, parking, booking, notification, ai) with small delays to simulate network. `ParkingService` is the single shared, mutable source (reserve/release/add/update/delete); `AIService` + abstract `AiEngine` (swap `LocalAiEngine` for a real API later)
- `lib/providers/` — `ChangeNotifier` state (auth, parking, booking, notification). Simple, no state-mgmt framework beyond `provider`. `BookingProvider` owns the booking draft + fee calc (`parkingFee + 5% service fee`) and mutates the shared `ParkingService`
- `lib/screens/` — feature folders (splash, onboarding, auth, home, parking, booking, payment, history, ai_assistant, admin). Home uses a bottom-nav shell with tab widgets
- `lib/widgets/` — reusable widgets (`ParkingCard`, `SlotWidget`, `EmptyState`, `AppLoadingIndicator`, `BookingTile`, `BookingHistoryView`, ...)
- `lib/utils/` — constants, formatters (₹/distance/date), validators

## Key conventions

- **Navigation:** all routes via `AppRoutes` static strings + `generateRoute`; screens that need data receive it via `settings.arguments`. `parkingDetail`/`slotSelection` take a String locationId; `booking` takes a Map `{locationId, slotId}`; `confirmation` takes a String bookingId. Push with `Navigator.pushNamed(AppRoutes.x, arguments: ...)`.
- **State:** screens read providers via `context.watch`/`context.read` from `provider` package. Providers registered once in `app.dart` MultiProvider — `ParkingService` and `NotificationService` are provided as singletons there so booking/notification mutations are shared app-wide.
- **Currency:** use `Formatters.currency()` (₹) — India locale crowd.
- **No Firebase / backend / real payments.** Everything is mock. No API keys.
- **Design:** Material 3, white cards, rounded corners, indigo `AppColors.primary`. Use existing theme tokens rather than hardcoding colors.
- **Android signing:** release builds use `android/key.properties` + `android/app/upload-keystore.jks` (both git-ignored). `build.gradle.kts` loads the keystore and signs release builds.
- **Animations that keep tests alive:** loading indicators/shimmer keep `pumpAndSettle` advancing fake time through mocked service delays (e.g. AI recommendation, payment processing), so they double as test-safe timers.

## Testing

- `test/widget_test.dart` drives the full flow: splash → onboarding → login → home → parking detail → slot selection → full booking (form → payment → confirmation) → history → cancel. 7 tests.
- Widget tests must `pumpAndSettle` past the splash timer (2s) to avoid pending-timer failures.
- On the home tab the AI recommendation card pushes content below the fold — `tester.ensureVisible` before tapping cards in tests.

## Status

Completed: 2 (theme/nav/splash/onboarding), 3 (auth + home dashboard), 4 (parking list/detail/slot selection), 5 (booking → payment → confirmation), 6 (booking history + notifications + profile), 7 (AI assistant chat + home recommendation), 8 (admin dashboard + manage parking), 9 (polish + 7 widget tests; `flutter analyze` clean, web build + Chrome run verified). Android SDK installed via cmdline-tools; signed release APK builds at `build/app/outputs/flutter-apk/app-release.apk`.