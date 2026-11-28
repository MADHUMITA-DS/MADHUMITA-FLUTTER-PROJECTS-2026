# water_consumption_tracker

A Flutter hydration tracking app prototype with local SQLite persistence and notification support.

## Current status

This repository is currently a working local-first Flutter application with:
- user registration and login flow
- onboarding flow
- hydration dashboard and quick-add actions
- data persistence in SQLite
- reminder scheduling support via local notifications
- history/stat/profile/settings screens

This project does not yet include the MongoDB + Express backend described in the product specification. The migration roadmap and phased implementation plan are documented in [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).

## Security and architecture note

- No Firebase dependencies are currently present.
- The app is built around a local SQLite layer and does not yet expose a secure backend API.
- For the production architecture, the app should move to a server-driven API model with MongoDB on the backend and JWT-based authentication.

## Getting started

```bash
flutter pub get
flutter test
```

For the full migration plan and phased build strategy, see [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).
