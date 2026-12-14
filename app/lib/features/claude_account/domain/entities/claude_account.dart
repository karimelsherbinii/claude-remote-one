import 'package:equatable/equatable.dart';

/// The Claude login the manager runs on (the `claude` CLI on the Mac).
class ClaudeAccount extends Equatable {
  final bool isSignedIn;
  final String? email;
  final String? organization;
  final String? subscription;

  const ClaudeAccount({
    required this.isSignedIn,
    this.email,
    this.organization,
    this.subscription,
  });

  @override
  List<Object?> get props => [isSignedIn, email, organization, subscription];
}
