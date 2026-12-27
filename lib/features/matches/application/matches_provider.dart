import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/utils/pair_id.dart';

class PendingMatchRequest {
  const PendingMatchRequest({
    required this.actorUid,
    required this.fullName,
    required this.age,
    required this.city,
    required this.avatarUrl,
  });

  final String actorUid;
  final String fullName;
  final int? age;
  final String city;
  final String avatarUrl;
}

class MatchProfile {
  const MatchProfile({
    required this.matchId,
    required this.uid,
    required this.fullName,
    required this.age,
    required this.city,
    required this.avatarUrl,
    required this.avatarPlaceholder,
    required this.matchedAt,
  });

  final String matchId;
  final String uid;
  final String fullName;
  final int? age;
  final String city;
  final String avatarUrl;
  final String avatarPlaceholder;
  final DateTime? matchedAt;
}

final matchesProvider = StreamProvider.family<List<MatchProfile>, String>((
  ref,
  uid,
) async* {
  final firestore = ref.watch(firebaseFirestoreProvider);
  final auth = ref.watch(firebaseAuthProvider);
  final user = auth.currentUser;
  if (user == null || user.uid != uid) return;
  await user.getIdToken();

  await for (final snapshot
      in firestore
          .collection('matches')
          .where('members', arrayContains: uid)
          .snapshots()) {
    final seenMatchIds = <String>{};
    final matches = <MatchProfile>[];

    for (final matchDoc in snapshot.docs) {
      if (!seenMatchIds.add(matchDoc.id)) continue;
      final data = matchDoc.data();
      final members = (data['members'] as List<dynamic>? ?? const [])
          .map((value) => value.toString())
          .toList();
      final otherUid = members.firstWhere(
        (member) => member != uid,
        orElse: () => '',
      );
      if (otherUid.isEmpty) continue;

      final profileDoc = await firestore
          .collection('profiles')
          .doc(otherUid)
          .get();
      final profile = profileDoc.data();
      if (profile == null) continue;

      final age = profile['age'];
      final matchedAtValue = data['createdAt'];
      final matchedAt = matchedAtValue is Timestamp
          ? matchedAtValue.toDate()
          : matchedAtValue is DateTime
          ? matchedAtValue
          : null;

      matches.add(
        MatchProfile(
          matchId: matchDoc.id,
          uid: otherUid,
          fullName: profile['fullName']?.toString() ?? '',
          age: age is num ? age.toInt() : null,
          city: profile['city']?.toString() ?? '',
          avatarUrl: profile['avatarUrl']?.toString() ?? '',
          avatarPlaceholder:
              profile['avatarPlaceholder']?.toString() ?? 'avatar_1',
          matchedAt: matchedAt,
        ),
      );
    }
    matches.sort((a, b) {
      final aDate = a.matchedAt;
      final bDate = b.matchedAt;
      if (aDate == null && bDate == null) return 0;
      if (aDate == null) return 1;
      if (bDate == null) return -1;
      return bDate.compareTo(aDate);
    });
    yield matches;
  }
});

final pendingMatchRequestsProvider =
    StreamProvider.family<List<PendingMatchRequest>, String>((ref, uid) async* {
      final firestore = ref.watch(firebaseFirestoreProvider);
      final auth = ref.watch(firebaseAuthProvider);
      final user = auth.currentUser;
      if (user == null || user.uid != uid) return;

      await for (final snapshot
          in firestore
              .collection('swipes')
              .where('targetId', isEqualTo: uid)
              .snapshots()) {
        final requests = <PendingMatchRequest>[];
        for (final swipeDoc in snapshot.docs) {
          final swipe = swipeDoc.data();
          if (swipe['decision'] != 'accept') continue;
          final actorUid = swipe['actorId']?.toString() ?? '';
          if (actorUid.isEmpty) continue;

          final reverse = await firestore
              .collection('swipes')
              .doc(swipeDocId(uid, actorUid))
              .get();
          if (reverse.exists &&
              (reverse.data()?['decision'] == 'accept' ||
                  reverse.data()?['decision'] == 'decline')) {
            continue;
          }

          final profile = await firestore
              .collection('profiles')
              .doc(actorUid)
              .get();
          final data = profile.data();
          if (data == null) continue;
          final age = data['age'];
          requests.add(
            PendingMatchRequest(
              actorUid: actorUid,
              fullName: data['fullName']?.toString() ?? '',
              age: age is num ? age.toInt() : null,
              city: data['city']?.toString() ?? '',
              avatarUrl: data['avatarUrl']?.toString() ?? '',
            ),
          );
        }
        yield requests;
      }
    });

Future<void> acceptMatchRequest({
  required FirebaseFirestore firestore,
  required String uid,
  required String actorUid,
}) async {
  final incomingRef = firestore
      .collection('swipes')
      .doc(swipeDocId(actorUid, uid));
  final outgoingRef = firestore
      .collection('swipes')
      .doc(swipeDocId(uid, actorUid));

  await firestore.runTransaction((transaction) async {
    final incoming = await transaction.get(incomingRef);
    if (!incoming.exists || incoming.data()?['decision'] != 'accept') {
      return;
    }
    transaction.set(outgoingRef, {
      'actorId': uid,
      'targetId': actorUid,
      'decision': 'accept',
      'action': 'accept',
      'accept': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
    transaction.set(
      firestore.collection('matches').doc(sortedPairId(uid, actorUid)),
      {
        'members': [uid, actorUid]..sort(),
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
  });
}

Future<void> declineMatchRequest({
  required FirebaseFirestore firestore,
  required String uid,
  required String actorUid,
}) async {
  await firestore.collection('swipes').doc(swipeDocId(uid, actorUid)).set({
    'actorId': uid,
    'targetId': actorUid,
    'decision': 'decline',
    'action': 'decline',
    'createdAt': FieldValue.serverTimestamp(),
  });
  await firestore
      .collection('matches')
      .doc(sortedPairId(uid, actorUid))
      .delete();
}
