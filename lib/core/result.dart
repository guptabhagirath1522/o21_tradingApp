/// Outcome of a user-initiated operation that can fail with a readable reason.
sealed class Result<T> {
  const Result();

  bool get isOk => this is Ok<T>;

  /// The failure message, or `null` on success.
  String? get errorOrNull => switch (this) {
        Ok() => null,
        Err(:final message) => message,
      };
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.message);
  final String message;
}
