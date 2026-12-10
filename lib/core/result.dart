import 'dart:async';
import 'dart:developer' as developer;

import 'package:equatable/equatable.dart';

/// The result of a repository call. Repositories never let exceptions reach
/// the UI: they return [Ok] or [Err], and cubits map that into states.
sealed class Result<T> {
  const Result();

  const factory Result.ok(T value) = Ok<T>;
  const factory Result.error(Failure failure) = Err<T>;

  bool get isOk => this is Ok<T>;

  T? get valueOrNull => switch (this) {
    Ok<T>(:final value) => value,
    Err<T>() => null,
  };

  Failure? get failureOrNull => switch (this) {
    Ok<T>() => null,
    Err<T>(:final failure) => failure,
  };
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final Failure failure;
}

/// A failure with a message that is safe to show to the user.
sealed class Failure extends Equatable {
  const Failure(this.message);
  final String message;

  @override
  List<Object?> get props => [runtimeType, message];

  @override
  String toString() => '$runtimeType: $message';
}

/// Input broke a rule (bad quantity, empty name, ...).
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

final class InsufficientFundsFailure extends Failure {
  const InsufficientFundsFailure(super.message);
}

final class InsufficientHoldingsFailure extends Failure {
  const InsufficientHoldingsFailure(super.message);
}

final class DuplicateStockFailure extends Failure {
  const DuplicateStockFailure(super.message);
}

/// A record or stock that does not exist (unknown symbol, deleted watchlist).
final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

/// The local database could not be read or written.
final class DatabaseFailure extends Failure {
  const DatabaseFailure([
    super.message = 'Could not access local storage. Please try again.',
  ]);
}

/// Thrown inside a database transaction to abort it (drift rolls the whole
/// transaction back) and carry a typed [Failure] out to [guard].
class FailureException implements Exception {
  const FailureException(this.failure);
  final Failure failure;

  @override
  String toString() => failure.toString();
}

/// Runs [body] and converts any exception into an [Err], so callers always
/// get a [Result].
Future<Result<T>> guard<T>(Future<T> Function() body) async {
  try {
    return Ok(await body());
  } on FailureException catch (e) {
    return Err(e.failure);
  } catch (e, st) {
    developer.log('Storage error', error: e, stackTrace: st, name: 'guard');
    return const Err(DatabaseFailure());
  }
}

extension ResultStream<T> on Stream<T> {
  /// Turns stream errors into [Err] events so a listening cubit can show a
  /// failure state instead of crashing.
  Stream<Result<T>> asResult() => transform(
    StreamTransformer<T, Result<T>>.fromHandlers(
      handleData: (data, sink) => sink.add(Ok(data)),
      handleError: (error, st, sink) {
        developer.log('Stream error', error: error, stackTrace: st);
        sink.add(const Err(DatabaseFailure()));
      },
    ),
  );
}
