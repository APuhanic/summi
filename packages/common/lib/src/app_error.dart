sealed class AppError {
  const AppError();
}

final class NetworkError extends AppError {
  const NetworkError(this.message);
  final String message;
}

final class AuthError extends AppError {
  const AuthError();
}

final class NotFoundError extends AppError {
  const NotFoundError();
}

final class UnknownError extends AppError {
  const UnknownError(this.original);
  final Object original;
}
