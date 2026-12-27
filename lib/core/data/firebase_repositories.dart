import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'dart:typed_data';

import '../domain/entities.dart';
import '../domain/repositories.dart';
import '../utils/pair_id.dart';

RepositoryException _repositoryError(Object error) {
  if (error is FirebaseAuthException) {
    return RepositoryException(error.message ?? error.code);
  }
  if (error is FirebaseException) {
    return RepositoryException(error.message ?? error.code);
  }
  return const RepositoryException('Something went wrong');
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  @override
  Stream<String?> watchUserId() =>
      _auth.authStateChanges().map((user) => user?.uid);

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } catch (error) {
      throw _repositoryError(error);
    }
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required DateTime dob,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = credential.user!.uid;
      final batch = _firestore.batch();
      batch.set(_firestore.collection('users_private').doc(uid), {
        'email': email.trim(),
        'dob': Timestamp.fromDate(dob),
      });
      batch.set(_firestore.collection('profiles').doc(uid), {
        'age': ageFromDob(dob),
        'onboardingComplete': false,
      });
      await batch.commit();
    } catch (error) {
      throw _repositoryError(error);
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
  }
}

class FirebaseProfileRepository implements ProfileRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  @override
  Future<ProfileEntity> load(String uid) async {
    try {
      final privateDoc = await _firestore
          .collection('users_private')
          .doc(uid)
          .get();
      final profileDoc = await _firestore.collection('profiles').doc(uid).get();
      final dobValue = privateDoc.data()?['dob'];
      final dob = dobValue is Timestamp
          ? dobValue.toDate()
          : dobValue is DateTime
          ? dobValue
          : null;
      final profile = profileDoc.data() ?? {};
      final storedAge = profile['age'];
      return ProfileEntity(
        uid: uid,
        fullName: profile['fullName']?.toString() ?? '',
        gender: profile['gender']?.toString() ?? '',
        city: profile['city']?.toString() ?? '',
        bio: profile['bio']?.toString() ?? '',
        avatarUrl: profile['avatarUrl']?.toString() ?? '',
        avatarPlaceholder:
            profile['avatarPlaceholder']?.toString() ?? 'avatar_1',
        interests: (profile['interests'] as List<dynamic>? ?? const [])
            .map((value) => value.toString())
            .toList(),
        lookingFor: profile['lookingFor']?.toString() ?? '',
        photoUrls: (profile['photoUrls'] as List<dynamic>? ?? const [])
            .map((value) => value.toString())
            .where((value) => value.isNotEmpty)
            .toList(),
        age: dob == null
            ? (storedAge is num ? storedAge.toInt() : null)
            : ageFromDob(dob),
        onboardingComplete: profile['onboardingComplete'] == true,
        onboardingStep: profile['onboardingStep'] is num
            ? (profile['onboardingStep'] as num).toInt()
            : 0,
      );
    } catch (error) {
      throw _repositoryError(error);
    }
  }

  @override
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
  }) async {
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
        'photoUrls': photoUrls,
        'onboardingComplete': true,
      }, SetOptions(merge: true));
    } catch (error) {
      throw _repositoryError(error);
    }
  }

  @override
  Future<void> saveDraft({
    required String uid,
    required String fullName,
    required String gender,
    required String city,
    required String bio,
    required List<String> interests,
    required String lookingFor,
  }) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final profile = {
        'fullName': fullName.trim(),
        'gender': gender,
        'city': city.trim(),
        'bio': bio.trim(),
        'interests': interests,
        'lookingFor': lookingFor,
        'onboardingComplete': false,
        'onboardingStep': 2,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await firestore
          .collection('profiles')
          .doc(uid)
          .set(profile, SetOptions(merge: true));
      await firestore.collection('users').doc(uid).set({
        'onboardingComplete': false,
        'onboardingStep': 2,
      }, SetOptions(merge: true));
    } catch (error) {
      throw _repositoryError(error);
    }
  }

  @override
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
  }) async {
    try {
      final uploadedUrls = <String>[];
      for (var i = 0; i < newPhotos.length; i++) {
        final ref = FirebaseStorage.instance.ref(
          'profile_photos/$uid/${DateTime.now().millisecondsSinceEpoch}_$i.jpg',
        );
        await ref.putData(
          newPhotos[i],
          SettableMetadata(contentType: 'image/jpeg'),
        );
        uploadedUrls.add(await ref.getDownloadURL());
      }
      final photoUrls = [...existingPhotoUrls, ...uploadedUrls];
      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();
      batch.set(firestore.collection('profiles').doc(uid), {
        'fullName': fullName.trim(),
        'gender': gender,
        'city': city.trim(),
        'bio': bio.trim(),
        'interests': interests,
        'lookingFor': lookingFor,
        'photoUrls': photoUrls,
        'avatarUrl': photoUrls.first,
        'avatarPlaceholder': '',
        'onboardingComplete': true,
        'onboardingStep': 2,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      batch.set(firestore.collection('users').doc(uid), {
        'onboardingComplete': true,
        'onboardingStep': 2,
        'profileSetupCompletedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await batch.commit();
    } catch (error) {
      throw _repositoryError(error);
    }
  }
}

class FirebaseDiscoverRepository implements DiscoverRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  @override
  Future<List<DiscoverProfileEntity>> load(String uid) async {
    try {
      final swipes = await _firestore
          .collection('swipes')
          .where('actorId', isEqualTo: uid)
          .get();
      final swipedIds = swipes.docs
          .map((doc) => doc.data()['targetId']?.toString())
          .whereType<String>()
          .toSet();
      final profiles = await _firestore.collection('profiles').get();
      return profiles.docs
          .where(
            (doc) =>
                doc.id != uid &&
                !swipedIds.contains(doc.id) &&
                doc.data()['onboardingComplete'] == true &&
                (doc.data()['fullName']?.toString().trim().isNotEmpty ?? false),
          )
          .map((doc) {
            final data = doc.data();
            final age = data['age'];
            return DiscoverProfileEntity(
              uid: doc.id,
              fullName: data['fullName']?.toString() ?? '',
              age: age is num ? age.toInt() : null,
              city: data['city']?.toString() ?? '',
              bio: data['bio']?.toString() ?? '',
              interests: (data['interests'] as List<dynamic>? ?? const [])
                  .map((value) => value.toString())
                  .toList(),
              lookingFor: data['lookingFor']?.toString() ?? '',
              avatarUrl: data['avatarUrl']?.toString() ?? '',
              photoUrls: (data['photoUrls'] as List<dynamic>? ?? const [])
                  .map((value) => value.toString())
                  .where((value) => value.isNotEmpty)
                  .toList(),
              avatarPlaceholder:
                  data['avatarPlaceholder']?.toString() ?? 'avatar_1',
            );
          })
          .toList();
    } catch (error) {
      throw _repositoryError(error);
    }
  }

  @override
  Future<void> saveSwipe({
    required String actorUid,
    required String targetUid,
    required String decision,
  }) async {
    try {
      final swipeRef = _firestore
          .collection('swipes')
          .doc(swipeDocId(actorUid, targetUid));
      final reverseRef = _firestore
          .collection('swipes')
          .doc(swipeDocId(targetUid, actorUid));
      await swipeRef.set({
        'actorId': actorUid,
        'targetId': targetUid,
        'decision': decision,
        'action': decision,
        'accept': decision == 'accept',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (decision == 'decline') {
        await _firestore
            .collection('matches')
            .doc(sortedPairId(actorUid, targetUid))
            .delete();
        return;
      }

      final reverse = await reverseRef.get();
      if (reverse.exists && reverse.data()?['decision'] == 'accept') {
        await _firestore
            .collection('matches')
            .doc(sortedPairId(actorUid, targetUid))
            .set({
              'members': [actorUid, targetUid]..sort(),
              'createdAt': FieldValue.serverTimestamp(),
            });
      }
    } catch (error) {
      throw _repositoryError(error);
    }
  }
}

class FirebaseMatchRepository implements MatchRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  @override
  Stream<List<MatchProfileEntity>> watchMatches(String uid) async* {
    await for (final snapshot
        in _firestore
            .collection('matches')
            .where('members', arrayContains: uid)
            .snapshots()) {
      final matches = <MatchProfileEntity>[];
      for (final matchDoc in snapshot.docs) {
        final data = matchDoc.data();
        final members = (data['members'] as List<dynamic>? ?? const [])
            .map((value) => value.toString())
            .toList();
        final otherUid = members.firstWhere(
          (member) => member != uid,
          orElse: () => '',
        );
        if (otherUid.isEmpty) continue;
        final profile = await _firestore
            .collection('profiles')
            .doc(otherUid)
            .get();
        final profileData = profile.data();
        if (profileData == null) continue;
        final age = profileData['age'];
        final matchedAtValue = data['createdAt'];
        final matchedAt = matchedAtValue is Timestamp
            ? matchedAtValue.toDate()
            : matchedAtValue is DateTime
            ? matchedAtValue
            : null;
        matches.add(
          MatchProfileEntity(
            matchId: matchDoc.id,
            uid: otherUid,
            fullName: profileData['fullName']?.toString() ?? '',
            age: age is num ? age.toInt() : null,
            city: profileData['city']?.toString() ?? '',
            avatarUrl: profileData['avatarUrl']?.toString() ?? '',
            avatarPlaceholder:
                profileData['avatarPlaceholder']?.toString() ?? 'avatar_1',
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
  }

  @override
  Stream<List<PendingMatchRequestEntity>> watchRequests(String uid) async* {
    await for (final snapshot
        in _firestore
            .collection('swipes')
            .where('targetId', isEqualTo: uid)
            .snapshots()) {
      final requests = <PendingMatchRequestEntity>[];
      for (final swipeDoc in snapshot.docs) {
        final swipe = swipeDoc.data();
        if (swipe['decision'] != 'accept') continue;
        final actorUid = swipe['actorId']?.toString() ?? '';
        if (actorUid.isEmpty) continue;
        final reverse = await _firestore
            .collection('swipes')
            .doc(swipeDocId(uid, actorUid))
            .get();
        if (reverse.exists) continue;
        final profile = await _firestore
            .collection('profiles')
            .doc(actorUid)
            .get();
        final data = profile.data();
        if (data == null) continue;
        final age = data['age'];
        requests.add(
          PendingMatchRequestEntity(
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
  }

  @override
  Future<void> acceptRequest({
    required String uid,
    required String actorUid,
  }) async {
    try {
      final incoming = _firestore
          .collection('swipes')
          .doc(swipeDocId(actorUid, uid));
      final outgoing = _firestore
          .collection('swipes')
          .doc(swipeDocId(uid, actorUid));
      await _firestore.runTransaction((transaction) async {
        final incomingDoc = await transaction.get(incoming);
        if (!incomingDoc.exists ||
            incomingDoc.data()?['decision'] != 'accept') {
          return;
        }
        transaction.set(outgoing, {
          'actorId': uid,
          'targetId': actorUid,
          'decision': 'accept',
          'action': 'accept',
          'accept': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
        transaction.set(
          _firestore.collection('matches').doc(sortedPairId(uid, actorUid)),
          {
            'members': [uid, actorUid]..sort(),
            'createdAt': FieldValue.serverTimestamp(),
          },
        );
      });
    } catch (error) {
      throw _repositoryError(error);
    }
  }

  @override
  Future<void> declineRequest({
    required String uid,
    required String actorUid,
  }) async {
    try {
      await _firestore.collection('swipes').doc(swipeDocId(uid, actorUid)).set({
        'actorId': uid,
        'targetId': actorUid,
        'decision': 'decline',
        'action': 'decline',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _firestore
          .collection('matches')
          .doc(sortedPairId(uid, actorUid))
          .delete();
    } catch (error) {
      throw _repositoryError(error);
    }
  }
}
