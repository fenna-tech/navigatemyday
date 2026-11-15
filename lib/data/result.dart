/// Outcome of a data-layer call: a value ([Ok]) or a typed failure ([Err]).
///
/// Repositories return this instead of throwing, so no transport or provider
/// exception reaches the UI.
sealed class Result<T, E> {
  const Result();

  bool get isOk => this is Ok<T, E>;

  bool get isErr => this is Err<T, E>;

  /// The value, or null for an [Err].
  T? get valueOrNull => switch (this) {
    Ok<T, E>(:final value) => value,
    Err<T, E>() => null,
  };

  /// The failure, or null for an [Ok].
  E? get errorOrNull => switch (this) {
    Ok<T, E>() => null,
    Err<T, E>(:final error) => error,
  };

  /// Folds this result into one value.
  R when<R>({
    required R Function(T value) ok,
    required R Function(E error) err,
  }) => switch (this) {
    Ok<T, E>(:final value) => ok(value),
    Err<T, E>(:final error) => err(error),
  };

  /// Transforms the value of an [Ok]; an [Err] passes through.
  Result<U, E> map<U>(U Function(T value) transform) => switch (this) {
    Ok<T, E>(:final value) => Ok<U, E>(transform(value)),
    Err<T, E>(:final error) => Err<U, E>(error),
  };
}

/// A successful [Result].
final class Ok<T, E> extends Result<T, E> {
  const Ok(this.value);

  final T value;

  @override
  bool operator ==(Object other) => other is Ok<T, E> && other.value == value;

  @override
  int get hashCode => Object.hash(Ok, value);

  @override
  String toString() => 'Ok($value)';
}

/// A failed [Result].
final class Err<T, E> extends Result<T, E> {
  const Err(this.error);

  final E error;

  @override
  bool operator ==(Object other) => other is Err<T, E> && other.error == error;

  @override
  int get hashCode => Object.hash(Err, error);

  @override
  String toString() => 'Err($error)';
}
