# Flutter

Flutter projects & artifacts.

## Contents

| Path | Description |
|------|-------------|
| [`snrassist/`](./snrassist) | **SnrAssist** — "Your Senior Care Companion". Dual-login (senior / caregiver) Flutter + Firebase app: medication reminders & logs, emergency voice alerts with caregiver push notifications, and a benefits vault. |
| [`snrassist_schema_and_data.sql`](./snrassist_schema_and_data.sql) | Relational (SQLite-compatible) export of the app's Firestore data — schema, seed records, and indexes. |
| [`72flutter.pdf`](./72flutter.pdf) | Flutter notes / reference. |

## SnrAssist — quick start

```bash
cd snrassist
flutter pub get
flutter run
```

Requires a configured Firebase project (see `lib/firebase_options.dart`).
