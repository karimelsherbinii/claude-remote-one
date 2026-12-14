import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/manager_updates_repository.dart';

/// The local audio file of one update's voice note.
@injectable
class GetVoiceNoteFile implements UseCase<String, int> {
  final ManagerUpdatesRepository _repository;

  GetVoiceNoteFile(this._repository);

  @override
  Future<Either<Failure, String>> call(int updateId) =>
      _repository.getVoiceNoteFile(updateId);
}
