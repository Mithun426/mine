class AuthState {
  const AuthState({
    this.isLoading = false,
    this.error,
    this.fieldErrors = const {},
  });

  final bool isLoading;
  final String? error;
  final Map<String, String> fieldErrors;

  AuthState copyWith({
    bool? isLoading,
    String? error,
    Map<String, String>? fieldErrors,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      fieldErrors: fieldErrors ?? this.fieldErrors,
    );
  }
}
