import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/speech_input_repository.dart';

@injectable
class StopListening implements UseCase<Unit, NoParams> {
  final SpeechInputRepository _repository;

  StopListening(this._repository);

  @override
  Future<Either<Failure, Unit>> call(NoParams params) async {
    await _repository.stopListening();
    return const Right(unit);
  }
}
