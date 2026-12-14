import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/manager_update.dart';

abstract interface class ManagerUpdatesRepository {
  /// Updates newer than [after], oldest first (the newest 20 when [after] is 0).
  Future<Either<Failure, List<ManagerUpdate>>> getUpdates({required int after});

  /// A local audio file for the update's voice note, downloaded once.
  Future<Either<Failure, String>> getVoiceNoteFile(int updateId);
}
