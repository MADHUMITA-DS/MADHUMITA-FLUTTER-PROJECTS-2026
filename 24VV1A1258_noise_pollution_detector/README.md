# NoiseGuard

NoiseGuard is a Flutter noise-monitoring app with local measurement storage and
an optional Express/MySQL backend for sync and account features.

## Run locally

1. Configure the database settings in `backend/.env` (`DB_HOST`, `DB_PORT`,
   `DB_USER`, `DB_PASSWORD`, and `DB_NAME`).
2. Start the API from the `backend` directory:

   ```powershell
   npm install
   npm start
   ```

3. Check that `http://127.0.0.1:3000/api/health` responds with `status: "ok"`.
4. From the project root, fetch Flutter dependencies and run the app:

   ```powershell
   flutter pub get
   flutter run -d windows
   ```

The desktop and web builds default to `http://127.0.0.1:3000/api`; the Android
emulator defaults to `http://10.0.2.2:3000/api`. For a physical phone, use your
computer's current LAN IP in **Settings → API base URL** and keep the phone and
computer on the same network. Saved API URLs override these defaults. You can
also override the default at build time with `--dart-define=API_BASE_URL=...`.
Measurements remain stored locally when the backend is unavailable.

## Tests

```powershell
flutter analyze
flutter test
```

The backend integration suite is run from `backend` with `npm test`.
