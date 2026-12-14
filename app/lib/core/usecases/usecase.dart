import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../error/failures.dart';

/// A single application operation.
///
/// [T] is what the caller gets back, [Params] is what it needs to run.
/// Use cases that take no arguments use [NoParams].
abstract class UseCase<T, Params> {
  Future<Either<Failure, T>> call(Params params);
}

/// An operation whose result arrives as a stream of values, such as the
/// manager's reply streaming in word by word.
abstract class StreamUseCase<T, Params> {
  Stream<Either<Failure, T>> call(Params params);
}

class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => [];
}
