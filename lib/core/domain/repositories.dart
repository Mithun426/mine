import 'dart:typed_data';

import 'entities.dart';

class RepositoryException implements Exception {
  const RepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class AuthRepository {
  Stream<String?> watchUserId();
  Future<void> signIn({required String email, required String password});
  Future<void> signUp({
    required String email,
    required String password,
    required DateTime dob,
  });
  Future<void> signOut();
}

abstract interface class ProfileRepository {
  Future<ProfileEntity> load(String uid);
  Future<void> saveDraft({
    required String uid,
    required String fullName,
    required String gender,
    required String city,
    required String bio,
    required List<String> interests,
    required String lookingFor,
  });
  Future<void> completeSetup({
    required String uid,
    required String fullName,
    required String gender,
    required String city,
    required String bio,
    required List<String> interests,
    required String lookingFor,
    required List<String> existingPhotoUrls,
    required List<Uint8List> newPhotos,
  });
  Future<void> save({
    required String uid,
    required String fullName,
    required String gender,
    required String city,
    required String bio,
    required String avatarUrl,
    required String avatarPlaceholder,
    required List<String> interests,
    required String lookingFor,
    required List<String> photoUrls,
  });
}

abstract interface class DiscoverRepository {
  Future<List<DiscoverProfileEntity>> load(String uid);
  Future<void> saveSwipe({
    required String actorUid,
    required String targetUid,
    required String decision,
  });
}

abstract interface class MatchRepository {
  Stream<List<MatchProfileEntity>> watchMatches(String uid);
  Stream<List<PendingMatchRequestEntity>> watchRequests(String uid);
  Future<void> acceptRequest({required String uid, required String actorUid});
  Future<void> declineRequest({required String uid, required String actorUid});
}
