import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/domain/repositories.dart';
import 'discover_state.dart';

class DiscoverNotifier extends Notifier<DiscoverState> {
  @override
  DiscoverState build() => const DiscoverState();

  DiscoverRepository get _repository => ref.read(discoverRepositoryProvider);

  Future<void> load(String uid) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profiles = (await _repository.load(uid))
          .where((profile) => profile.uid != uid)
          .map(
            (profile) => DiscoverProfile(
              uid: profile.uid,
              fullName: profile.fullName,
              age: profile.age,
              city: profile.city,
              bio: profile.bio,
              interests: profile.interests,
              lookingFor: profile.lookingFor,
              avatarUrl: profile.avatarUrl,
              photoUrls: profile.photoUrls,
              avatarPlaceholder: profile.avatarPlaceholder,
            ),
          )
          .toList();

      state = DiscoverState(hasLoaded: true, profiles: profiles);
    } on RepositoryException catch (e) {
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        error: e.message,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        error: 'Could not load profiles',
      );
    }
  }

  Future<void> swipe({
    required String actorUid,
    required DiscoverProfile target,
    required String decision,
  }) async {
    if (!['accept', 'decline'].contains(decision)) return;
    final targetIndex = state.profiles.indexWhere(
      (profile) => profile.uid == target.uid,
    );
    if (targetIndex < 0) return;

    // Remove immediately so the card cannot reappear while the swipe is being
    // saved or while the outgoing-card animation is still running.
    state = state.copyWith(
      isSwiping: true,
      clearError: true,
      clearNotice: true,
      profiles: state.profiles
          .where((profile) => profile.uid != target.uid)
          .toList(),
    );

    try {
      final createdMatch = await _repository.saveSwipe(
        actorUid: actorUid,
        targetUid: target.uid,
        decision: decision,
      );

      state = state.copyWith(
        isSwiping: false,
        notice: createdMatch
            ? 'It’s a match!'
            : (decision == 'accept' ? 'Like/request sent' : 'Declined'),
      );
    } on RepositoryException catch (e) {
      final profiles = [...state.profiles];
      if (!profiles.any((profile) => profile.uid == target.uid)) {
        final restoreIndex = targetIndex > profiles.length
            ? profiles.length
            : targetIndex;
        profiles.insert(restoreIndex, target);
      }
      state = state.copyWith(
        isSwiping: false,
        error: e.message,
        profiles: profiles,
      );
    } catch (_) {
      final profiles = [...state.profiles];
      if (!profiles.any((profile) => profile.uid == target.uid)) {
        final restoreIndex = targetIndex > profiles.length
            ? profiles.length
            : targetIndex;
        profiles.insert(restoreIndex, target);
      }
      state = state.copyWith(
        isSwiping: false,
        error: 'Could not save swipe',
        profiles: profiles,
      );
    }
  }

  void dismissNotice() {
    state = state.copyWith(clearNotice: true);
  }
}

final discoverNotifierProvider =
    NotifierProvider<DiscoverNotifier, DiscoverState>(DiscoverNotifier.new);
