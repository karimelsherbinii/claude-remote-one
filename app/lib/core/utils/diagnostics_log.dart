import 'package:flutter/foundation.dart';

/// Debug-build-only trace lines (`[diagnostics:<area>] ...`), visible in the
/// `flutter run` console. Release builds print nothing.
abstract final class DiagnosticsLog {
  static void write(String area, String message) {
    if (kDebugMode) debugPrint('[diagnostics:$area] $message');
  }
}
