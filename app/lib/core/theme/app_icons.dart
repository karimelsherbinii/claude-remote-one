import 'package:flutter/widgets.dart';

/// The one icon catalogue, drawn from the Phosphor icon fonts bundled in
/// assets/fonts/phosphor. Screens never name an icon font directly.
///
/// Only directional icons mirror in Arabic: [forward] and [send] point left,
/// [back] points right.
abstract final class AppIcons {
  static const String _regular = 'PhosphorRegular';
  static const String _fill = 'PhosphorFill';
  static const String _bold = 'PhosphorBold';
  static const String _light = 'PhosphorLight';

  static const IconData managerTab = IconData(0xe802, fontFamily: _regular);
  static const IconData managerTabSelected = IconData(
    0xe802,
    fontFamily: _fill,
  );
  static const IconData projectsTab = IconData(0xe464, fontFamily: _regular);
  static const IconData projectsTabSelected = IconData(
    0xe464,
    fontFamily: _fill,
  );
  static const IconData chatTab = IconData(0xe16c, fontFamily: _regular);
  static const IconData chatTabSelected = IconData(0xe16c, fontFamily: _fill);

  static const IconData settings = IconData(0xe434, fontFamily: _regular);
  static const IconData back = IconData(
    0xe138,
    fontFamily: _regular,
    matchTextDirection: true,
  );
  static const IconData forward = IconData(
    0xe13a,
    fontFamily: _regular,
    matchTextDirection: true,
  );
  static const IconData newConversation = IconData(
    0xe3d4,
    fontFamily: _regular,
  );
  static const IconData send = IconData(
    0xe396,
    fontFamily: _fill,
    matchTextDirection: true,
  );

  static const IconData microphone = IconData(0xe326, fontFamily: _regular);
  static const IconData microphoneMuted = IconData(
    0xe328,
    fontFamily: _regular,
  );
  static const IconData endCall = IconData(0xe3bc, fontFamily: _fill);
  static const IconData continueByTyping = IconData(
    0xe16c,
    fontFamily: _regular,
  );
  static const IconData laptop = IconData(0xe586, fontFamily: _regular);
  static const IconData done = IconData(0xe182, fontFamily: _bold);

  static const IconData emptyChat = IconData(0xe16c, fontFamily: _light);
  static const IconData noProjects = IconData(0xe8f8, fontFamily: _light);
  static const IconData accessKey = IconData(0xe2d6, fontFamily: _light);
  static const IconData unreachable = IconData(0xe4f2, fontFamily: _light);
  static const IconData genericError = IconData(0xe4e2, fontFamily: _light);
  static const IconData safety = IconData(0xe40c, fontFamily: _regular);
  static const IconData search = IconData(0xe30c, fontFamily: _regular);
  static const IconData branch = IconData(0xe278, fontFamily: _regular);
  static const IconData playVoiceNote = IconData(0xe3d0, fontFamily: _fill);
  static const IconData pauseVoiceNote = IconData(0xe39e, fontFamily: _fill);
}
