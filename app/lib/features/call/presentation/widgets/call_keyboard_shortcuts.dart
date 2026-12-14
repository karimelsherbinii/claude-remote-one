import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Mac keys for the call: Space starts the call or cuts the answer short,
/// M mutes, Esc hangs up. Only on screens without a text field, so typing
/// never triggers them.
class CallKeyboardShortcuts extends StatelessWidget {
  final VoidCallback onPrimary;
  final VoidCallback? onToggleMute;
  final VoidCallback? onEndCall;
  final Widget child;

  const CallKeyboardShortcuts({
    super.key,
    required this.onPrimary,
    required this.child,
    this.onToggleMute,
    this.onEndCall,
  });

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): onPrimary,
        const SingleActivator(LogicalKeyboardKey.keyM): ?onToggleMute,
        const SingleActivator(LogicalKeyboardKey.escape): ?onEndCall,
      },
      child: Focus(autofocus: true, child: child),
    );
  }
}
