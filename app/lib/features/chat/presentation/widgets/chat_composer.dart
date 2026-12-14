import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_round_icon_button.dart';
import '../../../../core/theme/app_icons.dart';

/// Phone: the field and the two buttons side by side. Mac: all three inside
/// one rounded bar, and Enter sends (Shift+Enter starts a new line).
enum ChatComposerLayout { separated, joined }

/// Text field, a microphone that starts the call, and send.
/// It owns only its text controller.
class ChatComposer extends StatefulWidget {
  final bool isEnabled;
  final ValueChanged<String> onSend;
  final VoidCallback onStartCall;
  final ChatComposerLayout layout;

  const ChatComposer({
    super.key,
    required this.isEnabled,
    required this.onSend,
    required this.onStartCall,
    this.layout = ChatComposerLayout.separated,
  });

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  final TextEditingController _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!widget.isEnabled || _textController.text.trim().isEmpty) return;
    widget.onSend(_textController.text);
    _textController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final pillBorder = OutlineInputBorder(
      borderRadius: AppRadius.pill,
      borderSide: const BorderSide(color: AppColors.outline),
    );
    final isJoined = widget.layout == ChatComposerLayout.joined;
    final controlSize = isJoined
        ? AppSizes.minimumTouchTarget
        : AppSizes.composerControl;
    final fieldBorder = isJoined ? InputBorder.none : pillBorder;
    final field = TextField(
      controller: _textController,
      minLines: 1,
      maxLines: 5,
      textInputAction: TextInputAction.send,
      onSubmitted: (_) => _submit(),
      style: Theme.of(context).textTheme.bodyLarge,
      decoration: InputDecoration(
        hintText: isJoined ? AppStrings.chatHintWithEnter : AppStrings.chatHint,
        fillColor: isJoined ? Colors.transparent : AppColors.surface,
        constraints: BoxConstraints(minHeight: controlSize),
        contentPadding: EdgeInsets.symmetric(
          horizontal: isJoined ? AppSpacing.medium : AppSpacing.large,
          vertical: AppSpacing.medium,
        ),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: isJoined
            ? InputBorder.none
            : pillBorder.copyWith(
                borderSide: const BorderSide(color: AppColors.accent),
              ),
      ),
    );
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: AppSpacing.small,
      children: [
        Expanded(
          child: isJoined
              ? CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.enter): _submit,
                  },
                  child: field,
                )
              : field,
        ),
        DefaultRoundIconButton(
          icon: AppIcons.microphone,
          semanticLabel: AppStrings.talkByVoice,
          onPressed: widget.onStartCall,
          variant: DefaultRoundIconButtonVariant.neutralWithAccentIcon,
          diameter: controlSize,
        ),
        ListenableBuilder(
          listenable: _textController,
          builder: (context, _) => DefaultRoundIconButton(
            icon: AppIcons.send,
            semanticLabel: AppStrings.send,
            onPressed:
                widget.isEnabled && _textController.text.trim().isNotEmpty
                ? _submit
                : null,
            variant: DefaultRoundIconButtonVariant.accent,
            diameter: controlSize,
          ),
        ),
      ],
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: isJoined
            ? EdgeInsets.fromLTRB(
                AppSpacing.section,
                AppSpacing.medium,
                AppSpacing.section,
                AppSpacing.extraLarge,
              )
            : EdgeInsets.fromLTRB(
                AppSpacing.large,
                AppSpacing.medium - AppSpacing.hairline,
                AppSpacing.large,
                AppSpacing.medium,
              ),
        child: isJoined
            ? DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.pill,
                  border: Border.all(
                    color: AppColors.outline,
                    width: AppSizes.hairline,
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.compact),
                  child: row,
                ),
              )
            : row,
      ),
    );
  }
}
