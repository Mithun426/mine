const express = require("express");
const admin = require("firebase-admin");

const projectId = process.env.GOOGLE_CLOUD_PROJECT || "mini-dating-app-26c8d";
admin.initializeApp({ projectId });

const app = express();
app.set("json spaces", 2);
const firestore = admin.firestore();

function bearerToken(req) {
  const header = req.get("authorization") || "";
  const match = header.match(/^Bearer\s+(.+)$/i);
  return match ? match[1].trim() : null;
}

function timestampToIso(value) {
  if (value && typeof value.toDate === "function") {
    return value.toDate().toISOString();
  }
  if (value instanceof Date) return value.toISOString();
  return null;
}

app.get("/matches", async (req, res) => {
  const token = bearerToken(req);
  if (!token) {
    return res.status(401).json({
      error: "Missing Firebase ID token",
    });
  }

  let decoded;
  try {
    decoded = await admin.auth().verifyIdToken(token);
  } catch (error) {
    console.error(
      "Firebase ID token verification failed:",
      error && error.code ? error.code : "unknown",
      error && error.message ? error.message : error,
    );
    return res.status(401).json({
      error: "Invalid Firebase ID token",
    });
  }

  try {
    const matchesSnapshot = await firestore
      .collection("matches")
      .where("users", "array-contains", decoded.uid)
      .get();

    const matches = [];
    for (const matchDoc of matchesSnapshot.docs) {
      const matchData = matchDoc.data();
      const users = Array.isArray(matchData.users)
        ? matchData.users.map(String)
        : [];
      if (
        users.length !== 2 ||
        new Set(users).size !== 2 ||
        !users.includes(decoded.uid)
      ) {
        continue;
      }
      const otherUid = users.find((uid) => uid !== decoded.uid);
      if (!otherUid) continue;

      const profileDoc = await firestore.collection("profiles").doc(otherUid).get();
      if (!profileDoc.exists) continue;

      const profile = profileDoc.data();
      const age = typeof profile.age === "number" ? profile.age : null;
      matches.push({
        matchId: matchDoc.id,
        uid: otherUid,
        fullName: String(profile.fullName || ""),
        age,
        city: String(profile.city || ""),
        avatarUrl: String(profile.avatarUrl || ""),
        avatarPlaceholder: String(profile.avatarPlaceholder || "avatar_1"),
        matchedAt: timestampToIso(matchData.createdAt),
      });
    }

    matches.sort((a, b) => {
      if (!a.matchedAt && !b.matchedAt) return 0;
      if (!a.matchedAt) return 1;
      if (!b.matchedAt) return -1;
      return new Date(b.matchedAt) - new Date(a.matchedAt);
    });

    return res.status(200).json(matches);
  } catch (error) {
    console.error("Failed to load matches", error);
    console.error(
      "Database error details:",
      error && error.code ? error.code : "unknown",
      error && error.message ? error.message : error,
    );
    return res.status(500).json({
      error: "Failed to load matches from database",
    });
  }
});

if (require.main === module) {
  const port = Number(process.env.PORT) || 3000;
  app.listen(port, () => {
    console.log(`Matches API listening on http://localhost:${port}`);
  });
}

module.exports = app;
