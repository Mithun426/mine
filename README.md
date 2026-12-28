# Mine

Mine is a Flutter dating app with Firebase Authentication, Cloud Firestore,
Firebase Storage, profile/discover flows, swipes, matches, and a local
Node.js/Express matches API for Postman submission.

## Assessment areas

### Usability

- Firebase email/password authentication signs users into the app.
- Discover displays eligible profiles and excludes the signed-in user's own
  profile and previously swiped profiles.
- Matches are displayed through a Firestore match stream.
- The local `/matches` endpoint returns matched profiles as JSON and reports
  missing/invalid tokens and database failures clearly.
- For the live submission, run the Express API locally and call it from
  Postman with a Firebase ID token.

### Code quality

- Flutter uses Riverpod, repository abstractions, dependency injection, and
  separated application/presentation/data layers.
- Firebase interactions are centralized in repository implementations.
- Repository exceptions provide user-facing error handling.
- The local API is kept in `functions/` and syntax can be checked with
  `node --check`.
- Keep real-time app updates in Firestore streams; the local Express endpoint
  is a separate read API and is not deployed or integrated into Flutter.

#### SOLID principles used

- **Single Responsibility Principle (SRP):** Firebase data access is separated
  into repository classes, Riverpod notifiers manage application state,
  presentation widgets render UI, and Express route handling remains in the
  local API. Individual files/classes therefore have focused responsibilities.
- **Open/Closed Principle (OCP):** Repository abstractions allow Firebase
  implementations to be replaced or extended without rewriting every UI
  consumer, although this project has one concrete implementation per
  repository.
- **Liskov Substitution Principle (LSP):** `FirebaseAuthRepository`,
  `FirebaseProfileRepository`, `FirebaseDiscoverRepository`, and
  `FirebaseMatchRepository` implement their corresponding repository
  interfaces and can be supplied wherever those abstractions are expected.
- **Interface Segregation Principle (ISP):** Authentication, profile,
  discovery, and match operations are separated into purpose-specific
  repository interfaces instead of one large repository contract.
- **Dependency Inversion Principle (DIP):** Flutter features depend on
  repository interfaces/providers rather than directly owning every Firebase
  implementation detail. `GetIt` wiring and Riverpod providers connect those
  abstractions to Firebase implementations at runtime.

### Database design

- `profiles/{uid}` stores public profile fields.
- `swipes/{actorUid_targetUid}` stores directional swipe decisions.
- `matches/{sortedPairId}` stores mutual matches using a two-element `users`
  array and `createdAt`.
- Match IDs are deterministic, using the two sorted member IDs.
- The API and app use the `users` match schema consistently.

### Access controls

- Firestore rules require authentication for profile, swipe, and match access.
- Match reads and deletes are limited to participants.
- Swipe writes are restricted to the authenticated actor and immutable fields.
- Match creation is validated to require mutual accepted swipes and the
  sorted pair document ID.
- The Express API verifies a Firebase ID token and derives the UID from the
  verified token rather than trusting a request UID.
- Service-account keys, refresh tokens, and Firebase ID tokens must remain
  outside source control and should never be pasted into Flutter or Postman
  documentation.

### Matching logic

- A directional swipe document records `actorId`, `targetId`, and `decision`.
- A match is created only when both directional swipes have `accept`.
- The match document uses the sorted pair's deterministic ID, preventing
  duplicate participant pairs.
- Flutter and the Cloud Function both support the `users` match schema; the
  Firestore rules validate mutual acceptance and the expected document ID.
- Own-profile filtering is applied at both the repository and notifier
  boundaries.

## Flutter setup

1. Install Flutter/Dart and Firebase CLI where needed.
2. Run:

   ```powershell
   flutter pub get
   flutter analyze
   flutter run
   ```

3. Place the Android `google-services.json` in
   `android/app/google-services.json`.
4. Add iOS `GoogleService-Info.plist` to the iOS Runner target if running on
   iOS.
5. Configure Authentication and Firestore for the same Firebase project.

Firebase app configuration files are intentionally local/ignored in this
repository. Obtain them from the project owner or Firebase Console rather
than committing credentials or private keys.

## Local matches API setup

See [functions/README.matches-api.md](functions/README.matches-api.md) for the
one-page submission README.

1. Install Node.js 20.
2. Run:

   ```powershell
   cd functions
   npm install
   ```

3. Create a Firebase service-account key and store it outside the repository.
4. Set local credentials and project:

   ```powershell
   $env:GOOGLE_APPLICATION_CREDENTIALS="C:\keys\mine-service-account.json"
   $env:GOOGLE_CLOUD_PROJECT="mini-dating-app-26c8d"
   npm start
   ```

5. In Postman call:

   - `GET http://localhost:3000/matches`
   - Authorization type: `Bearer Token`
   - Token: Firebase ID token only

A valid request returns a JSON array of matched profiles. No matches returns
`[]`, missing/invalid tokens return `401`, and database failures return
`500`.

## Deployment

From the repository root:

```powershell
firebase deploy --only firestore:rules,functions
```

Deployment was not validated as part of static repository analysis.
Verify the target project, enabled APIs, function runtime, IAM permissions,
and live Firestore behavior before the live round.

## Limitations

- The Express API is local-only and is not integrated into Flutter.
- Firebase ID tokens expire and exposed tokens should be revoked/replaced.
- Real-time app updates remain separate from the local API request/response
  flow.
- Local clock drift can cause Firebase token verification failures.
- Service-account setup and database roles are required for the local API.
- No automated API or match integration test suite is included.
- Desktop generated plugin files may show line-ending-only changes on Windows.

## AI tools used

GitHub Copilot/Copilot SDK in VS Code assisted with repository inspection,
code changes, debugging, documentation, and static validation.
