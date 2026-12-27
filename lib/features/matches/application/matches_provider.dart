import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/entities.dart';
import '../../../core/providers/firebase_providers.dart';

typedef MatchProfile = MatchProfileEntity;
typedef PendingMatchRequest = PendingMatchRequestEntity;

final matchesProvider = StreamProvider.family<List<MatchProfile>, String>((
  ref,
  uid,
) {
  return ref.watch(matchRepositoryProvider).watchMatches(uid);
});

final pendingMatchRequestsProvider =
    StreamProvider.family<List<PendingMatchRequest>, String>((ref, uid) {
      return ref.watch(matchRepositoryProvider).watchRequests(uid);
    });

Future<void> acceptMatchRequest({
  required WidgetRef ref,
  required String uid,
  required String actorUid,
}) {
  return ref
      .read(matchRepositoryProvider)
      .acceptRequest(uid: uid, actorUid: actorUid);
}

Future<void> declineMatchRequest({
  required WidgetRef ref,
  required String uid,
  required String actorUid,
}) {
  return ref
      .read(matchRepositoryProvider)
      .declineRequest(uid: uid, actorUid: actorUid);
}
