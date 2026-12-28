# Local matches API

From `functions/`:

1. Configure Application Default Credentials, for example with
   `gcloud auth application-default login`, or set
   `GOOGLE_APPLICATION_CREDENTIALS` to a service-account JSON file.
2. Set `GOOGLE_CLOUD_PROJECT=mini-dating-app-26c8d` if the project is not
   inferred from your credentials.
3. Run `npm start`.

Send `GET http://localhost:3000/matches` in Postman with:

- Header: `Authorization: Bearer <Firebase ID token>`

The response is a JSON array. It uses `matchId`, `uid`, `fullName`, `age`,
`city`, `avatarUrl`, `avatarPlaceholder`, and `matchedAt`.
