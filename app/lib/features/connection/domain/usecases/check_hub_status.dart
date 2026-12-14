import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/hub_status.dart';
import '../repositories/hub_status_repository.dart';

@injectable
class CheckHubStatus implements UseCase<HubStatus, NoParams> {
  final HubStatusRepository _repository;

  CheckHubStatus(this._repository);

  @override
  Future<Either<Failure, HubStatus>> call(NoParams params) =>
      _repository.checkStatus();
}
