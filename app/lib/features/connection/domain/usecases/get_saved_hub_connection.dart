import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/hub_credentials.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/hub_connection_repository.dart';

@injectable
class GetSavedHubConnection implements UseCase<HubCredentials, NoParams> {
  final HubConnectionRepository _repository;

  GetSavedHubConnection(this._repository);

  @override
  Future<Either<Failure, HubCredentials>> call(NoParams params) =>
      _repository.getSavedConnection();
}
