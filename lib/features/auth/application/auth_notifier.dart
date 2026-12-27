import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/utils/pair_id.dart';
import 'auth_state.dart';

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  FirebaseAuth get _auth => ref.read(firebaseAuthProvider);
  FirebaseFirestore get _firestore => ref.read(firebaseFirestoreProvider);

  Future<void> login({required String email, required String password}) async {
    final errors = _validate(email: email, password: password);
    if (errors.isNotEmpty) {
      state = AuthState(fieldErrors: errors);
      return;
    }
    await _run(
      () => _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      ),
    );
  }

  Future<void> signUp({
    required String email,
    required String password,
    required DateTime? dob,
  }) async {
    final errors = _validate(email: email, password: password);
    if (dob == null) {
      errors['dob'] = 'Date of birth is required';
    } else if (ageFromDob(dob) < 18) {
      errors['dob'] = 'You must be at least 18';
    }
    if (errors.isNotEmpty) {
      state = AuthState(fieldErrors: errors);
      return;
    }

    await _run(() async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = credential.user!.uid;
      final batch = _firestore.batch();
      batch.set(_firestore.collection('users_private').doc(uid), {
        'email': email.trim(),
        'dob': Timestamp.fromDate(dob!),
      });
      batch.set(_firestore.collection('profiles').doc(uid), {
        'age': ageFromDob(dob),
        'onboardingComplete': false,
      });
      await batch.commit();
    });
  }

  Future<void> logout() => _auth.signOut();

  Map<String, String> _validate({
    required String email,
    required String password,
  }) {
    final errors = <String, String>{};
    if (email.trim().isEmpty) {
      errors['email'] = 'Email is required';
    } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim())) {
      errors['email'] = 'Enter a valid email';
    }
    if (password.isEmpty) {
      errors['password'] = 'Password is required';
    } else if (password.length < 6) {
      errors['password'] = 'Password must be at least 6 characters';
    }
    return errors;
  }

  Future<void> _run(Future<void> Function() action) async {
    state = const AuthState(isLoading: true);
    try {
      await action();
      state = const AuthState();
    } on FirebaseAuthException catch (e) {
      state = AuthState(error: e.message ?? e.code);
    } on FirebaseException catch (e) {
      state = AuthState(error: e.message ?? e.code);
    } catch (_) {
      state = const AuthState(error: 'Something went wrong');
    }
  }
}

final authNotifierProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
