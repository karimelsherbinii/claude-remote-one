import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_surface_card.dart';

/// "انت قلت" with the sentence the manager is working on.
class YouSaidCard extends StatelessWidget {
  final String heardText;

  const YouSaidCard({super.key, required this.heardText});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DefaultSurfaceCard(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.large,
        vertical: AppSpacing.medium + AppSpacing.hairline,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.extraSmall,
        children: [
          Text(
            AppStrings.callYouSaid,
            style: textTheme.labelMedium?.copyWith(
              color: AppColors.textFaint,
              fontWeight: FontWeight.w400,
            ),
          ),
          Text(
            heardText,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w400),
          ),
        ],
      ),
    );
  }
}
