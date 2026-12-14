import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/cloudflare_access_credentials.dart';
import '../../../../core/network/hub_credentials.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/hub_connection_repository.dart';

/// Validates the connection fields, then saves them.
///
/// Secret fields left empty keep what is already saved, so changing the
/// address does not mean typing the token again.
@injectable
class SaveHubConnection implements UseCase<Unit, SaveHubConnectionParams> {
  final HubConnectionRepository _repository;

  SaveHubConnection(this._repository);

  @override
  Future<Either<Failure, Unit>> call(SaveHubConnectionParams params) async {
    final address = Uri.tryParse(params.address.trim());
    final hasValidScheme =
        address != null &&
        (address.scheme == 'http' || address.scheme == 'https') &&
        address.host.isNotEmpty;
    if (!hasValidScheme) {
      return const Left(ValidationFailure(AppStrings.invalidAddress));
    }

    final saved = (await _repository.getSavedConnection()).toNullable();

    final typedToken = params.token.trim();
    final token = typedToken.isNotEmpty ? typedToken : saved?.token;
    if (token == null) {
      return const Left(ValidationFailure(AppStrings.tokenRequired));
    }

    final accessClientId = params.accessClientId.trim();
    final accessClientSecret = params.accessClientSecret.trim();
    if (accessClientId.isEmpty != accessClientSecret.isEmpty) {
      return const Left(
        ValidationFailure(AppStrings.cloudflareAccessNeedsBoth),
      );
    }
    final cloudflareAccess = accessClientId.isEmpty
        ? saved?.cloudflareAccess
        : CloudflareAccessCredentials(
            clientId: accessClientId,
            clientSecret: accessClientSecret,
          );

    return _repository.saveConnection(
      HubCredentials(
        baseUri: address.replace(path: ''),
        token: token,
        cloudflareAccess: cloudflareAccess,
      ),
    );
  }
}

class SaveHubConnectionParams extends Equatable {
  final String address;
  final String token;
  final String accessClientId;
  final String accessClientSecret;

  const SaveHubConnectionParams({
    required this.address,
    required this.token,
    this.accessClientId = '',
    this.accessClientSecret = '',
  });

  @override
  List<Object?> get props => [
    address,
    token,
    accessClientId,
    accessClientSecret,
  ];
}
