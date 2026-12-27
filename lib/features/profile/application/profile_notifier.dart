import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/domain/repositories.dart';
import 'profile_state.dart';

class ProfileNotifier extends Notifier<ProfileState> {
  String? _activeUid;

  @override
  ProfileState build() => const ProfileState();

  ProfileRepository get _repository => ref.read(profileRepositoryProvider);

  Future<void> load(String uid) async {
    _activeUid = uid;
    state = ProfileState(uid: uid, isLoading: true);
    try {
      final profile = await _repository.load(uid);
      if (_activeUid != uid) return;
      state = ProfileState(
        uid: uid,
        loaded: true,
        fullName: profile.fullName,
        gender: profile.gender,
        city: profile.city,
        bio: profile.bio,
        avatarUrl: profile.avatarUrl,
        avatarPlaceholder: profile.avatarPlaceholder,
        interests: profile.interests,
        lookingFor: profile.lookingFor,
        photoUrls: profile.photoUrls,
        age: profile.age,
      );
    } on RepositoryException catch (e) {
      if (_activeUid != uid) return;
      state = ProfileState(error: e.message);
    } catch (_) {
      if (_activeUid != uid) return;
      state = const ProfileState(error: 'Could not load profile');
    }
  }

  Future<void> save({
    required String uid,
    required String fullName,
    required String gender,
    required String city,
    required String bio,
    required String avatarUrl,
    required String avatarPlaceholder,
    required List<String> interests,
    String lookingFor = '',
    List<String>? photoUrls,
  }) async {
    if (fullName.trim().isEmpty || gender.isEmpty || city.trim().isEmpty) {
      state = state.copyWith(
        isSaving: false,
        error: 'Full name, gender, and city are required',
      );
      return;
    }
    state = state.copyWith(isSaving: true, saved: false, clearError: true);
    try {
      await _repository.save(
        uid: uid,
        fullName: fullName,
        gender: gender,
        city: city,
        bio: bio,
        avatarUrl: avatarUrl,
        avatarPlaceholder: avatarPlaceholder,
        interests: interests,
        lookingFor: lookingFor,
        photoUrls: photoUrls ?? state.photoUrls,
      );
      state = state.copyWith(
        uid: uid,
        isSaving: false,
        loaded: true,
        saved: true,
        fullName: fullName.trim(),
        gender: gender,
        city: city.trim(),
        bio: bio.trim(),
        avatarUrl: avatarUrl.trim(),
        avatarPlaceholder: avatarPlaceholder,
        interests: interests,
        lookingFor: lookingFor,
        photoUrls: photoUrls ?? state.photoUrls,
        clearError: true,
      );
    } on RepositoryException catch (e) {
      state = state.copyWith(isSaving: false, error: e.message);
    } catch (_) {
      state = state.copyWith(isSaving: false, error: 'Could not save profile');
    }
  }
}

final profileNotifierProvider = NotifierProvider<ProfileNotifier, ProfileState>(
  ProfileNotifier.new,
);

final profileCompleteProvider = FutureProvider.family<bool, String>((
  ref,
  uid,
) async {
  final profile = await ref.read(profileRepositoryProvider).load(uid);
  final photos = profile.photoUrls.isNotEmpty;
  final hasAvatar = profile.avatarUrl.trim().isNotEmpty;
  if (!photos && !hasAvatar) return false;
  return profile.onboardingComplete;
});
