import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_content_width.dart';
import '../../domain/entities/call_phase.dart';
import '../cubit/call_cubit.dart';
import '../cubit/call_state.dart';
import '../widgets/call_controls_bar.dart';
import '../widgets/call_header.dart';
import '../widgets/call_key_hints.dart';
import '../widgets/call_keyboard_shortcuts.dart';
import '../widgets/call_phase_caption.dart';
import '../widgets/call_transcript_panel.dart';
import '../widgets/manager_steps_list.dart';
import '../widgets/voice_orb.dart';
import '../widgets/you_said_card.dart';

/// The call in progress. On the Mac it also shows the transcript beside it
/// and the keyboard shortcuts under the controls.
class CallPage extends StatelessWidget {
  final bool isLaptopConnected;
  final bool showsTranscript;
  final VoidCallback onContinueByTyping;

  /// What the manager is called ("المدير" until the owner renames it).
  final String assistantName;

  const CallPage({
    super.key,
    required this.isLaptopConnected,
    required this.showsTranscript,
    required this.onContinueByTyping,
    required this.assistantName,
  });

  @override
  Widget build(BuildContext context) {
    final callCubit = context.read<CallCubit>();
    void continueByTyping() {
      callCubit.endCall();
      onContinueByTyping();
    }

    return Scaffold(
      body: CallKeyboardShortcuts(
        onPrimary: callCubit.onOrbTapped,
        onToggleMute: callCubit.toggleMute,
        onEndCall: callCubit.endCall,
        child: BlocBuilder<CallCubit, CallState>(
          builder: (context, state) {
            final isThinking = state.phase == CallPhase.thinking;
            final call = SafeArea(
              child: DefaultContentWidth(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.screenEdge,
                    AppSpacing.headerTop,
                    AppSpacing.screenEdge,
                    AppSpacing.section,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.extraLarge,
                    children: [
                      CallHeader(
                        startedAt: state.startedAt,
                        isLaptopConnected: isLaptopConnected,
                        assistantName: assistantName,
                      ),
                      if (isThinking && state.heardText.isNotEmpty)
                        YouSaidCard(heardText: state.heardText),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: AppSpacing.section,
                          children: [
                            VoiceOrb(
                              phase: state.phase,
                              soundLevel: state.soundLevel,
                              semanticLabel: state.phase == CallPhase.speaking
                                  ? AppStrings.callInterrupt
                                  : AppStrings.callWith(assistantName),
                              onTap: callCubit.onOrbTapped,
                            ),
                            Flexible(child: CallPhaseCaption(state: state)),
                          ],
                        ),
                      ),
                      if (isThinking && state.toolNames.isNotEmpty)
                        ManagerStepsList(toolNames: state.toolNames),
                      CallControlsBar(
                        isMuted: state.isMuted,
                        onToggleMute: callCubit.toggleMute,
                        onEndCall: callCubit.endCall,
                        onContinueByTyping: continueByTyping,
                      ),
                      if (showsTranscript) const CallKeyHints(),
                    ],
                  ),
                ),
              ),
            );
            if (!showsTranscript) return call;
            return Row(
              children: [
                Expanded(child: call),
                CallTranscriptPanel(
                  assistantName: assistantName,
                  transcript: state.transcript,
                  onContinueByTyping: continueByTyping,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
