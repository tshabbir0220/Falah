import '../../core/theme/app_colors.dart';
import 'package:flutter/material.dart';

enum BlockType {
  deen('Deen'),
  work('Work'),
  health('Health'),
  personal('Personal'),
  review('Review'),
  prayer('Prayer');

  const BlockType(this.label);
  final String label;

  Color color(BuildContext context) {
    return switch (this) {
      BlockType.deen => AppColors.deen,
      BlockType.work => AppColors.work,
      BlockType.health => AppColors.health,
      BlockType.personal => AppColors.personal,
      BlockType.review => AppColors.review,
      BlockType.prayer => AppColors.prayer,
    };
  }
}

