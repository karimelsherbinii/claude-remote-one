import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/hub_status.dart';

abstract interface class HubStatusRepository {
  Future<Either<Failure, HubStatus>> checkStatus();
}
