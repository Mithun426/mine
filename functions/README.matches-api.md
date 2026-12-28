# Local Matches API - Submission README

This API is a local Node.js/Express service for submission and Postman
demonstration. It is not connected to the Flutter app.

## Setup

1. Install Node.js 20 (recommended) and run:

   ```powershell
   cd C:\projets\mine\functions
   npm install
   ```

2. Create or obtain a Firebase service-account key from Firebase Console:
   **Project settings > Service accounts > Generate new private key**.
   Store the JSON outside the repository, for example
   `C:\keys\mine-service-account.json`.

3. Start the API in PowerShell:

   ```powershell
   cd C:\projets\mine\functions
   $env:GOOGLE_APPLICATION_CREDENTIALS="C:\keys\mine-service-account.json"
   $env:GOOGLE_CLOUD_PROJECT="mini-dating-app-26c8d"
   npm start
   ```

   The server should print:
   `Matches API listening on http://localhost:3000`.

4. Obtain a Firebase ID token from a signed-in Flutter app user (or Firebase
   Authentication REST API), and in Postman configure:

   - Method/URL: `GET http://localhost:3000/matches`
   - Authorization: type **Bearer Token**
   - Token: the Firebase ID token only (no `Bearer ` prefix)

   If using the Headers tab, add `Authorization: Bearer <token>`.

## Key decisions

- Express exposes `GET /matches` locally; Firebase Admin verifies the bearer
  Firebase ID token and derives the signed-in UID from the verified token.
- Flutter and the deployed swipe trigger both use the same `users` match
  schema; duplicate match creation is prevented by the sorted match ID.
- Firestore matches are queried using `users array-contains <uid>`, then each
  matched user's profile is loaded.
- The response includes `matchId`, `uid`, `fullName`, `age`, `city`,
  `avatarUrl`, `avatarPlaceholder`, and `matchedAt`, matching the app's
  match-card fields.
- Missing or invalid tokens return `401`; database failures return `500`; no
  matches return `[]`.
- JSON output is pretty-printed for easier Postman inspection.

## Limitations

- Runs locally and is not deployed or integrated with Flutter.
- Requires valid local Application Default Credentials or a service-account
  key, and Firestore access.
- Firebase ID tokens expire and exposed tokens should be discarded.
- No real-time updates are implemented in this API; the app's live updates,
  if present, are separate.
- Local clock differences and revoked/expired tokens can affect verification.
- The repository should not contain service-account credentials or tokens.

## AI tools used

- GitHub Copilot/Copilot SDK in VS Code assisted with code generation,
  repository inspection, debugging guidance, and README preparation.
