# Water Consumption Tracker Implementation Plan

## Audit summary

The current project is a working local Flutter application, not yet a MongoDB-backed backend service.

What is already present:
- Flutter app structure with login, registration, onboarding, dashboard, history, stats, profile, and settings screens.
- SQLite-based data layer in `lib/database/app_database.dart`.
- Repositories for users, water entries, app state, and settings.
- Local notification setup in `lib/services/notification_service.dart`.
- Password hashing and active-user session logic in `lib/repositories/user_repository.dart`.
- Dashboard logic and hydration analytics routines in `lib/services/hydration_service.dart`.

What is not present:
- No Node.js / Express backend.
- No MongoDB schema or connection layer.
- No JWT authentication flow.
- No secure REST API protecting user-owned records.
- No backend email delivery or refresh-token strategy.
- No production-ready API client integration in the Flutter app.
- No Firebase or Firebase-specific configuration. The project is not using Firebase.

## Current architecture constraints

The app is currently using local SQLite and keeps state entirely on-device. This is suitable for a prototype or offline-first product, but it does not meet the master specification that requires:
- MongoDB as the primary database.
- Express-based backend APIs.
- JWT access tokens and secure password hashing.
- User authorization on every protected endpoint.
- Secure, server-side record ownership enforcement.

The plan below preserves the working Flutter screens and app logic while migrating toward the production architecture required by the product specification.

## Phase 1 — Backend foundation and database design

Priority: Highest

1. Create a dedicated backend workspace, such as `server/`, separate from the Flutter app.
2. Initialize a Node.js + Express project with `npm init`, `express`, `mongoose`, `dotenv`, `bcrypt`, `jsonwebtoken`, `cors`, and `nodemailer`.
3. Create a MongoDB database named `water_consumption_tracker`.
4. Define the primary collections:
   - `users`
   - `waterEntries`
   - `sessions` (optional if refresh-token rotation is used)
5. Add environment variables for:
   - `MONGODB_URI`
   - `JWT_ACCESS_SECRET`
   - `JWT_REFRESH_SECRET`
   - `EMAIL_SERVICE_*`
   - `PORT`
6. Add secure Mongo schema validation for user fields and water entry fields.
7. Add indexes for user email lookup and per-user date-based water queries.

## Phase 2 — Authentication and user management API

Priority: Highest

1. Implement `/api/auth/register` with:
   - name, email, password validation
   - bcrypt hashing on the server
   - duplicate email rejection
   - default daily goal and user settings creation
2. Implement `/api/auth/login` with:
   - email/password verification
   - JWT access token issuance
   - refresh-token issuance if enabled
3. Implement `/api/auth/refresh` and `/api/auth/logout`.
4. Implement protected `/api/users/me` endpoints for:
   - profile read
   - profile update
   - password change
   - account deletion
5. Add middleware to enforce JWT authentication on all protected endpoints.
6. Ensure all water entries and settings endpoints use `req.user._id` from the server-authenticated token rather than trusting a client-supplied `userId`.
7. Add clear validation errors and status codes for invalid input and unauthorized access.

## Phase 3 — Onboarding and settings API

Priority: High

1. Create `/api/onboarding` endpoints to persist:
   - display name
   - daily hydration goal (mL)
   - preferred display unit
   - wake-up time
   - bedtime
   - reminder preferences
   - onboarding completion flag
2. Create `/api/settings` endpoints for:
   - daily goal
   - measurement unit
   - theme mode
   - reminder enable/disable
   - reminder interval and time windows
3. Ensure the settings and onboarding payloads persist server-side and are restored on app startup.
4. Add validation so daily goals are positive and reminder windows are consistent.

## Phase 4 — Water intake CRUD and analytics endpoints

Priority: High

1. Implement `/api/water` CRUD endpoints:
   - create intake
   - list intake for a date or date range
   - update intake
   - delete intake
2. Enforce ownership checks on every update/delete route.
3. Ensure all amounts are stored in milliliters and converted only at the display layer.
4. Add analytics endpoints for:
   - daily totals
   - weekly totals
   - monthly trends
   - average daily intake
   - goal completion percentage
   - streak statistics
5. Use date-range queries instead of fetching the full user history when clients request summaries.
6. Protect all endpoints with authenticated user context and server-side filtering by `userId`.

## Phase 5 — Flutter app integration

Priority: High

1. Introduce a typed API client for the backend endpoints.
2. Replace or wrap the current SQLite repositories with backend-backed repositories that call the Express API.
3. Add secure token persistence using a Flutter secure storage package.
4. Implement app bootstrap logic that restores an active session after restart.
5. Handle loading, success, and error states for authentication and hydration operations.
6. Add auth guards for protected screens and redirect unauthenticated users to login.
7. Preserve the current visual design while adapting the data flow to API responses.

## Phase 6 — Reminder system and local notifications

Priority: Medium

1. Request notification permission when needed.
2. Persist reminder preferences server-side and sync them on app startup.
3. Reschedule local notifications whenever reminder settings change.
4. Cancel all reminders when the feature is disabled.
5. Handle platform restrictions and gracefully degrade when notifications are unavailable.
6. Keep the reminder logic local to the device while the preference model remains server-driven.

## Phase 7 — Security, QA, and production hardening

Priority: Medium

1. Review endpoint authorization and record-scoping for every route.
2. Remove direct database access from the Flutter client.
3. Validate JWT expiry and refresh policy.
4. Verify password reset and account deletion flows work correctly.
5. Add automated tests for:
   - user registration and login
   - JWT authorization failures
   - water-entry ownership enforcement
   - date-range analytics queries
   - reminder scheduling edge cases
6. Run integration tests against a local MongoDB instance and the Express app.
7. Prepare production deployment settings, environment guards, and HTTPS-only configuration.

## Recommended implementation order in this repo

1. Document the audit and installation status (this file).
2. Keep the current app screens and local database code stable.
3. Add a server-side backend branch or separate workspace for MongoDB/Express work.
4. Introduce API contracts before refactoring the Flutter repositories.
5. Migrate settings and onboarding persistence to backend-backed models.
6. Replace local-only water ingestion with authenticated API requests.
7. Finish with notifications, analytics, and QA verification.

## Acceptance checklist

The target state should satisfy all of the following:
- No Firebase dependencies or Firebase configuration are present.
- Flutter frontend communicates with a secure Express REST API.
- MongoDB stores the canonical app data.
- Passwords are hashed server-side and never stored in plaintext.
- JWT-authenticated requests enforce per-user authorization.
- Water entries are protected by user ownership checks.
- All analytics are derived from persisted records.
- Onboarding, settings, reminder preferences, and account management persist via the backend.
- The application restores sessions after reopening.
- The project is testable, maintainable, and production-ready.

## Implementation note for this workspace

This repository currently contains a polished local SQLite prototype, and it should be treated as the foundation rather than replaced wholesale. The path to the final MongoDB architecture is to add the backend layer in parallel, then migrate the data access layer and API calls without discarding the current UX and feature work already in place.
