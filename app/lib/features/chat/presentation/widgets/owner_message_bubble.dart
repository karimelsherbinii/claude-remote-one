import 'package:flutter/material.dart';

import '../../../../core/utils/content_text_direction.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/chat_message.dart';

/// The owner's message: a dark-teal bubble on the end edge (left in Arabic).
class OwnerMessageBubble extends StatelessWidget {
  static const double _maximumWidthShare = 0.78;

  final ChatMessage message;

  const OwnerMessageBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: FractionallySizedBox(
        widthFactor: _maximumWidthShare,
        alignment: AlignmentDirectional.centerEnd,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.userBubble,
              borderRadius: BorderRadiusDirectional.only(
                topStart: AppRadius.bubbleCorner,
                topEnd: AppRadius.bubbleCorner,
                bottomEnd: AppRadius.bubbleCorner,
                bottomStart: AppRadius.bubbleTail,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.medium + AppSpacing.hairline,
                vertical: AppSpacing.small + AppSpacing.hairline,
              ),
              child: SelectableText(
                message.text,
                textDirection: ContentTextDirection.of(message.text),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
