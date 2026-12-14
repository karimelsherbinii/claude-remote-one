import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';

abstract interface class AssistantIdentityRepository {
  /// The name the owner gave the manager ("اسمك كذا").
  Future<Either<Failure, String>> getName();
}
