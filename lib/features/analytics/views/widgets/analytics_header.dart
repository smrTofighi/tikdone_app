import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/core/widgets/offline_status_icon.dart';
import 'package:tikdone_app/features/analytics/view_model/analytics_view_model.dart';

class AnalyticsHeader extends GetView<AnalyticsViewModel> {
  const AnalyticsHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'آمار و بهره‌وری',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: context.appTextColor,
              ),
            ),
            Text(
              'گزارش عملکرد و تکمیل اهداف شما',
              style: TextStyle(
                fontSize: 12,
                color: context.appMutedTextColor,
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const OfflineStatusIcon(compact: true),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                color: context.appCardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: IconButton(
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: AppColors.primary,
                ),
                onPressed: () => controller.fetchAnalyticsData(),
                tooltip: 'به‌روزرسانی آمار',
              ),
            ),
          ],
        ),
      ],
    );
  }
}
