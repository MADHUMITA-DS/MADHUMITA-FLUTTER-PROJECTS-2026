# RideShare

<p align="center">
  <strong>A local-first Flutter prototype for finding, posting, and booking shared rides.</strong>
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-app-02569B?logo=flutter&logoColor=white">
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.12.2%2B-0175C2?logo=dart&logoColor=white">
  <img alt="SQLite" src="https://img.shields.io/badge/SQLite-local%20persistence-003B57?logo=sqlite&logoColor=white">
</p>

RideShare brings the core carpool journey into one app: browse available rides,
choose pickup and drop-off points, publish a trip, and reserve seats. It is a
hands-on Flutter project for exploring app navigation, local persistence,
location selection, and the state changes behind a booking flow.

> **Project status:** This is a functional local demo, not a production
> ridesharing service. App data and conversations stay in the local database;
> there is no remote backend or cross-device synchronization.

## Contents

- [Project overview](#project-overview)
- [Features](#features)
- [Screenshots](#screenshots)
- [Technology and architecture](#technology-and-architecture)
- [Getting started](#getting-started)
- [Maps and location](#maps-and-location)
- [Database and persistence](#database-and-persistence)
- [Using the app](#using-the-app)
- [Development and tests](#development-and-tests)
- [Potential roadmap](#potential-roadmap)
- [Contributing](#contributing)
- [License and acknowledgements](#license-and-acknowledgements)

## Project overview

RideShare is a Flutter carpooling prototype for people who want to offer or find
a seat on a trip. It demonstrates an end-to-end ride workflow, from selecting
locations and comparing local ride listings to booking seats and managing
bookings.

The project is technically interesting because the flow is backed by a versioned
SQLite database rather than static screen-only data. Booking and cancellation
update seat availability transactionally, while ownership checks restrict who
can edit a ride or cancel a booking. A map-based location picker combines
OpenStreetMap tiles, address lookup, and optional device geolocation.

The product-facing features are deliberately local demos: account credentials,
rides, bookings, settings, and chat are not sent to a RideShare server. Public
OpenStreetMap services are used only for map tiles and geocoding.

## Features

### Find and offer rides

- Browse sample rides and rides created in the app; browsing is available as a
  guest.
- Search using a pickup point, a drop-off point, or both. When both a saved
  ride location and a selected point have coordinates, matching uses a 20 km
  radius; otherwise it falls back to address text matching.
- Filter results by maximum price, minimum driver rating, and minimum available
  seats.
- Post a ride with driver and vehicle details, route, date, time, available
  seats, and price per seat. Edit your own rides and delete rides that have no
  bookings.
- Select pickup and drop-off locations on an interactive map, search for an
  address, or explicitly choose to use the device's current location.

### Accounts and bookings

- Create an account and sign in locally. Passwords are stored as salted
  PBKDF2-HMAC-SHA256 hashes; this demo authentication is **not a substitute for
  production authentication**.
- Book one or more available seats. The booking is saved in a SQLite
  transaction that decrements the ride's available seats.
- Review and cancel your bookings. Cancellation marks the booking cancelled
  and restores the booked seats.
- View and edit your profile and saved vehicle information.

### Local preferences and chat

- Start conversations and send messages between registered demo accounts.
  Conversations and messages are stored only on the current device; they are
  not delivered to another device.
- Choose a preferred payment label (`UPI`, `Cash`, or `Other`). This is a saved
  preference only—**no payment is collected or processed**.
- Toggle booking, reminder, and general notification preferences. These
  settings are saved locally; the app does not send push notifications.
- Submit and review support requests saved on the device; they are not sent to
  an external support service.

## Screenshots

No in-app screenshots are included in the repository yet. Add genuine captures
to a `screenshots/` directory and reference them here when they are available;
the platform icons and launch images in the project are not app screenshots.

## Technology and architecture

### Stack

| Area | Project technologies |
| --- | --- |
| App and UI | Flutter, Dart (`pubspec.yaml` requires Dart `^3.12.2`) |
| Local data | SQLite through `sqflite`; `sqflite_common_ffi_web` supplies the web database factory |
| Maps and coordinates | `flutter_map`, `latlong2`, OpenStreetMap tiles |
| Location and geocoding | `geolocator`; `http` requests to the public Nominatim service |
| Supporting packages | `crypto` for password hashing, `path` for database paths, `cupertino_icons` |
| Development and tests | `flutter_lints`, `flutter_test`, `sqflite_common_ffi` |

### Application structure

```text
.
├── android/                 # Android platform project and location permissions
├── ios/                     # iOS platform project and location usage description
├── web/                     # Flutter web entry point and SQLite web assets
├── linux/                   # Linux platform scaffolding
├── macos/                   # macOS platform scaffolding
├── windows/                 # Windows platform scaffolding
├── lib/
│   ├── database/
│   │   └── database_helper.dart
│   ├── models/               # Ride, booking, user, chat, and location models
│   ├── screens/              # Welcome, ride, booking, profile, and chat flows
│   ├── services/             # Local auth/session and Nominatim client
│   ├── theme/                # Shared colors and app theme
│   ├── widgets/              # Ride cards, route visuals, and location picker
│   └── main.dart             # App entry point and session restoration
├── test/                     # Widget and database-backed tests
├── analysis_options.yaml
├── pubspec.yaml
└── README.md
```

`main.dart` configures the SQLite web factory when running in a browser, restores
the saved local session, and starts the welcome or home flow. Screens and
widgets call `DatabaseHelper` for app data; model classes convert database rows
to Dart objects. `SessionController` exposes the active local account to
authenticated flows. Location lookup is the exception to the local data flow:
the picker requests map tiles and address results from OpenStreetMap services.

## Getting started

### Prerequisites

- Git
- Flutter SDK with a Dart SDK version compatible with the project's
  `^3.12.2` constraint
- An Android or iOS emulator, a connected device, or Chrome for web

Check your Flutter installation and available devices:

```sh
flutter doctor -v
flutter devices
```

### Clone and run

```sh
git clone https://github.com/lohithanarayan1407-sys/Rideshare.git
cd Rideshare
flutter pub get
flutter run
```

Flutter runs on the selected/default available device. To choose a device
explicitly, use `flutter devices` to find its ID and run
`flutter run -d <device-id>`. To launch the web build in Chrome:

```sh
flutter run -d chrome
```

## Maps and location

The location picker uses `flutter_map` with the standard OpenStreetMap tile
service and Nominatim for manual address search and reverse geocoding. **No map
API key, billing account, or app-specific environment variable is required.**
The picker starts with a fixed map viewport, not a detected device location.
Users can pan or tap the map, search for an address, or tap **Use my current
location**; only the last action requests device location.

Android location permissions are declared in
[`AndroidManifest.xml`](./android/app/src/main/AndroidManifest.xml), and iOS
explains location use in [`Info.plist`](./ios/Runner/Info.plist). Allow location
access when prompted to use the current-location action. On web, browser
geolocation requires permission and a secure context (HTTPS or localhost).
Without permission or location services, users can still choose a point on the
map or search manually. Internet access is needed for map tiles and online
address lookup.

The map displays OpenStreetMap attribution. Nominatim requests are manually
submitted, queued at least one second apart, and cached in memory; reverse
geocoding is debounced while the map moves. The public tile and geocoding
services are community resources with usage limits, not a production mapping
backend. Follow the [OpenStreetMap tile usage
policy](https://operations.osmfoundation.org/policies/tiles/) and
[Nominatim usage policy](https://operations.osmfoundation.org/policies/nominatim/).
For a deployed, high-traffic app, arrange an appropriate provider or host a
service instead of relying on the public endpoints.

## Database and persistence

`DatabaseHelper` initializes and migrates schema version 11 of the SQLite
database named `rideshare.db`. A new database is populated with demo ride
listings. It stores rides, bookings, local user accounts and sessions, vehicles,
payment and notification preferences, support requests, conversations,
messages, and the saved ride-search locations.

Data is local to the app installation (or browser environment for web); it is
not synchronized with a server or other devices. The app uses `sqflite` on
native platforms and configures `sqflite_common_ffi_web` for web. Chat is
therefore useful for exercising the conversation UI locally, but it does not
provide real-time or cross-device messaging. Likewise, payment and notification
screens save preferences only.

## Using the app

1. Start the app and choose **Browse as Guest** to explore rides, or create a
   local account and sign in.
2. In **Find Rides**, choose a pickup and/or drop-off point with the location
   picker. Run the search, then optionally filter by price, rating, or seats.
3. Open a ride to review its driver, vehicle, route, date, time, and fare. Sign
   in if prompted, choose the number of seats, and confirm the booking.
4. Open **My Bookings** to see or cancel a reservation. The available seat count
   is restored when a booking is cancelled.
5. To offer a trip, sign in and use **Post Ride**. Manage your own listings from
   **My Rides**.
6. To try local chat with both sides of a conversation, create two demo accounts
   on the same installation and use **Switch demo account** in the profile
   screen to switch between them. Messages remain on that installation.

## Development and tests

Run static analysis and the existing test suite from the repository root:

```sh
flutter analyze
flutter test
```

The test files cover local authentication and chat, ride and booking ownership
and seat updates, location selection, and authentication-screen widgets. To run
the web build:

```sh
flutter build web
```

## Potential roadmap

These are ideas for future work, not implemented features:

- Add a backend for shared accounts, rides, bookings, and cross-device chat.
- Replace demo authentication with a production identity and account recovery
  flow.
- Integrate a real payment provider and a notification-delivery service.
- Add integration tests for end-to-end ride search and booking flows.
- Add genuine app screenshots and document the intended deployment platforms.

## Contributing

Contributions and constructive feedback are welcome. For a larger change, open
an issue first to discuss the scope. For a focused change:

1. Create a branch for the change.
2. Keep the change scoped and follow the existing Flutter/Dart patterns.
3. Run `flutter analyze` and `flutter test`.
4. Describe the behavior changed and include relevant test results in your
   pull request.

Please do not include credentials, private user data, or API secrets in
commits. Map and geocoding changes should preserve OpenStreetMap attribution
and comply with the linked service policies.

## License and acknowledgements

There is currently no `LICENSE` file in the repository, so no open-source
license is specified. Add a license before relying on or granting reuse rights.

RideShare is built with [Flutter](https://flutter.dev/) and its Dart ecosystem.
The map uses [OpenStreetMap](https://www.openstreetmap.org/copyright) data and
the public [Nominatim](https://nominatim.org/) geocoding service; please retain
attribution and follow their usage policies.

---

Thanks for exploring RideShare. Browse the code, try the local booking flow,
and contribute improvements that make the prototype clearer and more useful.
