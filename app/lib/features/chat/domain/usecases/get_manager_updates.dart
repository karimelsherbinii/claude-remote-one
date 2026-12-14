import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/manager_update.dart';
import '../repositories/manager_updates_repository.dart';

@injectable
class GetManagerUpdates
    implements UseCase<List<ManagerUpdate>, GetManagerUpdatesParams> {
  final ManagerUpdatesRepository _repository;

  GetManagerUpdates(this._repository);

  @override
  Future<Either<Failure, List<ManagerUpdate>>> call(
    GetManagerUpdatesParams params,
  ) => _repository.getUpdates(after: params.after);
}

class GetManagerUpdatesParams extends Equatable {
  final int after;

  const GetManagerUpdatesParams({required this.after});

  @override
  List<Object?> get props => [after];
}
