import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/speech_output_repository.dart';

@injectable
class StopSpeaking implements UseCase<Unit, NoParams> {
  final SpeechOutputRepository _repository;

  StopSpeaking(this._repository);

  @override
  Future<Either<Failure, Unit>> call(NoParams params) async {
    await _repository.stopSpeaking();
    return const Right(unit);
  }
}
