import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/assistant_identity_repository.dart';

@injectable
class GetAssistantName implements UseCase<String, NoParams> {
  final AssistantIdentityRepository _repository;

  GetAssistantName(this._repository);

  @override
  Future<Either<Failure, String>> call(NoParams params) =>
      _repository.getName();
}
