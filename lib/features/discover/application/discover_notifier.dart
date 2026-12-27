import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/domain/repositories.dart';
import 'discover_state.dart';

class DiscoverNotifier extends Notifier<DiscoverState> {
  @override
  DiscoverState build() => const DiscoverState();

  DiscoverRepository get _repository => ref.read(discoverRepositoryProvider);

  Future<void> load(String uid) async {
    state = const DiscoverState(isLoading: true);
    try {
      final profiles = (await _repository.load(uid))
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

      state = DiscoverState(profiles: profiles);
    } on RepositoryException catch (e) {
      state = DiscoverState(error: e.message);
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
      await _repository.saveSwipe(
        actorUid: actorUid,
        targetUid: target.uid,
        decision: decision,
      );

      state = state.copyWith(
        isSwiping: false,
        notice: decision == 'accept' ? 'Like/request sent' : 'Declined',
        profiles: state.profiles
            .where((profile) => profile.uid != target.uid)
            .toList(),
      );
    } on RepositoryException catch (e) {
      state = state.copyWith(isSwiping: false, error: e.message);
    } catch (_) {
      state = state.copyWith(isSwiping: false, error: 'Could not save swipe');
    }
  }

  void dismissNotice() {
    state = state.copyWith(clearNotice: true);
  }
}

final discoverNotifierProvider =
    NotifierProvider<DiscoverNotifier, DiscoverState>(DiscoverNotifier.new);
