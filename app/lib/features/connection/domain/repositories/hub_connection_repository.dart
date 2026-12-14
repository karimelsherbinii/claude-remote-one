import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/hub_credentials.dart';

abstract interface class HubConnectionRepository {
  Future<Either<Failure, HubCredentials>> getSavedConnection();

  Future<Either<Failure, Unit>> saveConnection(HubCredentials credentials);
}
