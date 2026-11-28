# Firebase setup

Firebase is not currently configured in this workspace. No Firebase project ID,
API key, application registration, or credentials have been assumed. Until the
platform configuration exists, the app stops at the Firebase setup screen and
does not offer a demo login.

## Connect Android and iOS

1. Create a Firebase project in the Firebase console (or select your existing
   project). Register the Android application using the package name from
   `android/app/build.gradle.kts` (`com.example.green_points`) and register the
   iOS bundle ID shown in Xcode's Runner target.
2. In Firebase Authentication, enable the Email/Password provider.
3. Create the default Cloud Firestore database and Firebase Storage bucket.
4. Install Node.js 22, the Firebase CLI, and FlutterFire CLI, sign in, then
   run:

   ```powershell
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

   Select the project and Android/iOS platforms. Place the Android config at
   `android/app/google-services.json` and the Apple config at
   `ios/Runner/GoogleService-Info.plist`. The Google Services Gradle plugin is
   applied automatically when `android/app/google-services.json` exists. This
   app initializes using each platform's native Firebase configuration. Web is
   not configured.
5. In project root, set the Firebase project for the CLI and deploy the
   included policies and trusted functions:

   ```powershell
   firebase login
   firebase use --add
   cd functions
   npm install
   npm run build
   cd ..
   firebase deploy --only firestore:rules,storage,functions
   ```

   Cloud Functions deployment requires a Firebase project with billing enabled
   (the Blaze plan). Do not relax the rules or replace the callable functions
   with client-side balance updates if billing is unavailable.

## Seed the shared catalogue

The UI has clearly labelled local sample catalogue entries so it remains
previewable before catalogue setup. Redemption is disabled while sample entries
are in use. Create documents in Firestore collections `activities` and
`rewards` to publish the real catalogue. Activity document IDs must match the
IDs in activity submissions. Each activity should include `title`, `category`,
`description`, `points` (positive integer), `verification`, `icon`,
`timeEstimate`, `isSelfReportAllowed`, and `dailyLimit`. Each reward should
include `name`, `description`, `points` (positive integer), `category`,
`isAvailable`, `stock` (non-negative integer), and `image`.

Cloud Functions use activity `points` and reward `points`/`stock` from these
Firestore documents as the trusted source. Do not grant catalogue write access
to regular users.

## Admin review

Submission review is restricted to authenticated users with the Firebase
custom claim `admin: true`. Assign that claim only from a trusted Admin SDK
environment (for example, Firebase Cloud Shell), never from the Flutter app.
After setting the claim, the user must refresh their sign-in token or sign in
again. The `reviewActivitySubmission` callable awards points only when an
admin approves a pending submission.

## Data model and safeguards

- `users/{uid}` holds that user's profile and backend-managed point totals.
- `users/{uid}/submissions`, `redemptions`, and `transactions` are private to
  that user; submissions are created as pending and cannot award points from
  the client.
- `activities` and `rewards` are shared catalogue collections.
- Evidence images are uploaded to
  `users/{uid}/activity-evidence/{fileName}` and restricted to the owner,
  image content, and 10 MB.
- Point awards, review decisions, reward stock changes, and redemptions are
  performed transactionally in Cloud Functions.

Until you connect a real Firebase project, authentication, persistence, image
uploads, and backend operations cannot be exercised from this workstation.
