enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  emailVerificationRequired,
  error,
}

class AuthStateModel {
  final AuthStatus status;
  final String? errorMessage;
  final bool isLoading;
  final String? email;
  final String? name;

  AuthStateModel({
    this.status = AuthStatus.initial,
    this.errorMessage,
    this.isLoading = false,
    this.email,
    this.name,
  });

  AuthStateModel copyWith({
    AuthStatus? status,
    String? errorMessage,
    bool? isLoading,
    String? email,
    String? name,
  }) {
    return AuthStateModel(
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      isLoading: isLoading ?? this.isLoading,
      email: email ?? this.email,
      name: name ?? this.name,
    );
  }

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isEmailVerificationRequired =>
      status == AuthStatus.emailVerificationRequired;
  bool get hasError => status == AuthStatus.error;
}
