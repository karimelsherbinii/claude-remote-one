import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/exception_to_failure_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/speech_input_event.dart';
import '../../domain/repositories/speech_input_repository.dart';
import '../datasources/device_speech_input_data_source.dart';

@LazySingleton(as: SpeechInputRepository)
class SpeechInputRepositoryImpl implements SpeechInputRepository {
  final SpeechInputDataSource _dataSource;

  SpeechInputRepositoryImpl(this._dataSource);

  @override
  Stream<Either<Failure, SpeechInputEvent>> listenForOneSentence() async* {
    try {
      await for (final event in _dataSource.listenForOneSentence()) {
        yield Right(event);
      }
    } catch (error) {
      yield Left(mapExceptionToFailure(error));
    }
  }

  @override
  Future<void> stopListening() => _dataSource.stopListening();
}
