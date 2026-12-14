/// Why the manager could not answer, when the owner can fix it by signing the
/// Mac's Claude in again or with another account.
enum ManagerErrorKind {
  /// The Claude login expired or was removed.
  signedOut,

  /// The account's subscription limit is used up for now.
  usageLimit,
}
