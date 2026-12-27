import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/utils/pair_id.dart';
import 'discover_state.dart';

class DiscoverNotifier extends Notifier<DiscoverState> {
  @override
  DiscoverState build() => const DiscoverState();

  FirebaseFirestore get _firestore => ref.read(firebaseFirestoreProvider);

  Future<void> load(String uid) async {
    state = const DiscoverState(isLoading: true);
    try {
      final swipeSnapshot = await _firestore
          .collection('swipes')
          .where('actorId', isEqualTo: uid)
          .get();
      final swipedIds = swipeSnapshot.docs
          .map((doc) => doc.data()['targetId']?.toString())
          .whereType<String>()
          .toSet();

      final profilesSnapshot = await _firestore.collection('profiles').get();
      var profiles = profilesSnapshot.docs
          .where(
            (doc) =>
                doc.id != uid &&
                !swipedIds.contains(doc.id) &&
                doc.data()['onboardingComplete'] == true &&
                (doc.data()['fullName']?.toString().trim().isNotEmpty ?? false),
          )
          .map((doc) {
            final data = doc.data();
            final fullName = data['fullName']?.toString() ?? '';
            final interests = (data['interests'] as List<dynamic>? ?? const [])
                .map((value) => value.toString())
                .toList();
            final photoUrls = (data['photoUrls'] as List<dynamic>? ?? const [])
                .map((value) => value.toString())
                .where((url) => url.isNotEmpty)
                .toList();
            final age = data['age'];
            return DiscoverProfile(
              uid: doc.id,
              fullName: fullName,
              age: age is num ? age.toInt() : null,
              city: data['city']?.toString() ?? '',
              bio: data['bio']?.toString() ?? '',
              interests: interests,
              avatarUrl: data['avatarUrl']?.toString() ?? '',
              photoUrls: photoUrls,
              avatarPlaceholder:
                  data['avatarPlaceholder']?.toString() ?? 'avatar_1',
            );
          })
          .toList();

      state = DiscoverState(profiles: profiles);
    } on FirebaseException catch (e) {
      state = DiscoverState(error: e.message ?? e.code);
    } catch (_) {
      state = const DiscoverState(error: 'Could not load profiles');
    }
  }

  Future<void> swipe({
    required String actorUid,
    required DiscoverProfile target,
    required String decision,
  }) async {
    if (!['accept', 'decline'].contains(decision)) return;
    state = state.copyWith(
      isSwiping: true,
      clearError: true,
      clearNotice: true,
    );

    try {
      if (decision == 'accept') {
        await _accept(actorUid, target.uid);
      } else {
        await _firestore
            .collection('swipes')
            .doc(swipeDocId(actorUid, target.uid))
            .set({
              'actorId': actorUid,
              'targetId': target.uid,
              'decision': 'decline',
              'action': 'decline',
              'createdAt': FieldValue.serverTimestamp(),
            });
        await _firestore
            .collection('matches')
            .doc(sortedPairId(actorUid, target.uid))
            .delete();
      }

      state = state.copyWith(
        isSwiping: false,
        notice: decision == 'accept' ? 'Like/request sent' : 'Declined',
      );
    } on FirebaseException catch (e) {
      state = state.copyWith(isSwiping: false, error: e.message ?? e.code);
    } catch (_) {
      state = state.copyWith(isSwiping: false, error: 'Could not save swipe');
    }
  }

  void dismissNotice() {
    state = state.copyWith(clearNotice: true);
  }

  Future<void> _accept(String actorUid, String targetUid) async {
    final swipeRef = _firestore
        .collection('swipes')
        .doc(swipeDocId(actorUid, targetUid));
    final reverseSwipeRef = _firestore
        .collection('swipes')
        .doc(swipeDocId(targetUid, actorUid));

    try {
      final reverseAccept = await _firestore.runTransaction((
        transaction,
      ) async {
        final reverseSwipeSnapshot = await transaction.get(reverseSwipeRef);
        transaction.set(swipeRef, {
          'actorId': actorUid,
          'targetId': targetUid,
          'decision': 'accept',
          'action': 'accept',
          'accept': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return reverseSwipeSnapshot.exists &&
            reverseSwipeSnapshot.data()?['decision'] == 'accept';
      });
      if (reverseAccept) await _ensureMatch(actorUid, targetUid);
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        await _firestore.runTransaction((transaction) async {
          transaction.set(swipeRef, {
            'actorId': actorUid,
            'targetId': targetUid,
            'decision': 'accept',
            'action': 'accept',
            'accept': true,
            'createdAt': FieldValue.serverTimestamp(),
          });
        });
        final reverseSwipe = await reverseSwipeRef.get();
        if (reverseSwipe.exists &&
            reverseSwipe.data()?['decision'] == 'accept') {
          await _ensureMatch(actorUid, targetUid);
        }
        return;
      }
      rethrow;
    }
  }

  Future<void> _ensureMatch(String actorUid, String targetUid) async {
    final forwardSwipe = await _firestore
        .collection('swipes')
        .doc(swipeDocId(actorUid, targetUid))
        .get();
    final reverseSwipe = await _firestore
        .collection('swipes')
        .doc(swipeDocId(targetUid, actorUid))
        .get();
    if (forwardSwipe.data()?['decision'] != 'accept' ||
        reverseSwipe.data()?['decision'] != 'accept') {
      return;
    }

    final matchRef = _firestore
        .collection('matches')
        .doc(sortedPairId(actorUid, targetUid));
    final members = [actorUid, targetUid]..sort();
    await matchRef.set({
      'members': members,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

final discoverNotifierProvider =
    NotifierProvider<DiscoverNotifier, DiscoverState>(DiscoverNotifier.new);
