import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/utils/pair_id.dart';
import 'profile_state.dart';

class ProfileNotifier extends Notifier<ProfileState> {
  @override
  ProfileState build() => const ProfileState();

  FirebaseFirestore get _firestore => ref.read(firebaseFirestoreProvider);

  Future<void> load(String uid) async {
    state = const ProfileState(isLoading: true);
    try {
      final privateDoc = await _firestore
          .collection('users_private')
          .doc(uid)
          .get();
      final profileDoc = await _firestore.collection('profiles').doc(uid).get();
      final dobValue = privateDoc.data()?['dob'];
      DateTime? dob;
      if (dobValue is Timestamp) {
        dob = dobValue.toDate();
      } else if (dobValue is DateTime) {
        dob = dobValue;
      }

      final profile = profileDoc.data() ?? {};
      state = ProfileState(
        loaded: true,
        fullName: profile['fullName'] as String? ?? '',
        gender: profile['gender'] as String? ?? '',
        city: profile['city'] as String? ?? '',
        bio: profile['bio'] as String? ?? '',
        avatarUrl: profile['avatarUrl'] as String? ?? '',
        avatarPlaceholder:
            profile['avatarPlaceholder'] as String? ?? 'avatar_1',
        interests: (profile['interests'] as List<dynamic>? ?? const [])
            .map((value) => value.toString())
            .toList(),
        lookingFor: profile['lookingFor'] as String? ?? '',
        photoUrls: (profile['photoUrls'] as List<dynamic>? ?? const [])
            .map((value) => value.toString())
            .where((value) => value.isNotEmpty)
            .toList(),
        age: dob == null ? profile['age'] as int? : ageFromDob(dob),
      );
    } on FirebaseException catch (e) {
      state = ProfileState(error: e.message ?? e.code);
    } catch (_) {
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
      await _firestore.collection('profiles').doc(uid).set({
        'fullName': fullName.trim(),
        'gender': gender,
        'city': city.trim(),
        'bio': bio.trim(),
        'avatarUrl': avatarUrl.trim(),
        'avatarPlaceholder': avatarPlaceholder,
        'interests': interests,
        'lookingFor': lookingFor,
        'photoUrls': photoUrls ?? state.photoUrls,
        'age': state.age,
        'onboardingComplete': true,
      }, SetOptions(merge: true));
      state = state.copyWith(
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
    } on FirebaseException catch (e) {
      state = state.copyWith(isSaving: false, error: e.message ?? e.code);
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
  final firestore = ref.watch(firebaseFirestoreProvider);
  final snapshot = await firestore.collection('profiles').doc(uid).get();
  final data = snapshot.data();
  if (data == null) return false;
  final photos = (data['photoUrls'] as List<dynamic>? ?? const [])
      .where((value) => value.toString().isNotEmpty)
      .isNotEmpty;
  final hasAvatar = data['avatarUrl']?.toString().trim().isNotEmpty ?? false;
  if (!photos && !hasAvatar) return false;

  final userSnapshot = await firestore.collection('users').doc(uid).get();
  final userData = userSnapshot.data();
  if (userData != null && userData.containsKey('onboardingComplete')) {
    return userData['onboardingComplete'] == true;
  }
  return data['onboardingComplete'] == true;
});
