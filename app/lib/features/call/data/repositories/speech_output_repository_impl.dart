import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/exception_to_failure_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../domain/repositories/speech_output_repository.dart';
import '../datasources/device_speech_output_data_source.dart';

@LazySingleton(as: SpeechOutputRepository)
class SpeechOutputRepositoryImpl implements SpeechOutputRepository {
  final SpeechOutputDataSource _dataSource;

  SpeechOutputRepositoryImpl(this._dataSource);

  @override
  Future<Either<Failure, Unit>> speak(String text) async {
    try {
      await _dataSource.speak(text);
      return const Right(unit);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  void prepare(String text) => _dataSource.prepare(text);

  @override
  Future<void> stopSpeaking() => _dataSource.stopSpeaking();
}
