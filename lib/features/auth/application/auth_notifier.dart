import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/utils/pair_id.dart';
import '../../../core/domain/repositories.dart';
import 'auth_state.dart';

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  Future<void> login({required String email, required String password}) async {
    final errors = _validate(email: email, password: password);
    if (errors.isNotEmpty) {
      state = AuthState(fieldErrors: errors);
      return;
    }
    await _run(() => _repository.signIn(email: email, password: password));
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

    await _run(
      () => _repository.signUp(email: email, password: password, dob: dob!),
    );
  }

  Future<void> logout() => _repository.signOut();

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
    } on RepositoryException catch (e) {
      state = AuthState(error: e.message);
    } catch (_) {
      state = const AuthState(error: 'Something went wrong');
    }
  }
}

final authNotifierProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
