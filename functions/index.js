const { onDocumentWritten } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

admin.initializeApp();

const firestore = admin.firestore();

exports.syncMutualMatch = onDocumentWritten("swipes/{swipeId}", async (event) => {
  const swipe = event.data?.after?.data();
  if (!swipe) return;

  const actorId = swipe.actorId;
  const targetId = swipe.targetId;
  const decision = swipe.decision;
  if (
    typeof actorId !== "string" ||
    typeof targetId !== "string" ||
    !["accept", "decline"].includes(decision)
  ) {
    return;
  }

  const members = [actorId, targetId].sort();
  const matchId = `${members[0]}_${members[1]}`;
  const matchRef = firestore.collection("matches").doc(matchId);
  const reverseRef = firestore
    .collection("swipes")
    .doc(`${targetId}_${actorId}`);

  await firestore.runTransaction(async (transaction) => {
    const reverse = await transaction.get(reverseRef);
    const match = await transaction.get(matchRef);

    if (decision === "decline") {
      if (match.exists) transaction.delete(matchRef);
      return;
    }

    if (
      reverse.exists &&
      reverse.data()?.decision === "accept" &&
      !match.exists
    ) {
      transaction.set(matchRef, {
        members,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  });
});
