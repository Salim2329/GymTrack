import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../shared/widgets/loading_view.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.fitness_center, size: 56, color: AppColors.primary),
          SizedBox(height: AppSpacing.md),
          Text('GymTrack', style: AppTextStyles.headline),
          SizedBox(height: AppSpacing.lg),
          SizedBox(height: 40, child: LoadingView()),
        ],
      ),
    );
  }
}
