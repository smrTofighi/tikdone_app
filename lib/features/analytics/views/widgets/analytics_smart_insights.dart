import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/utils/persian_number.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/features/analytics/view_model/analytics_view_model.dart';

class AnalyticsSmartInsights extends GetView<AnalyticsViewModel> {
  const AnalyticsSmartInsights({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'بینش‌های هوشمند تیک‌دان',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: context.appTextColor,
                ),
              ),
              const Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: 16),
          AnalyticsInsightCard(
            icon: Icons.workspace_premium_rounded,
            title: 'دسته‌بندی طلایی شما',
            description: toPersianNumber(
              'بخش «${controller.bestCategoryName.value}» با '
              '${controller.bestCategoryPercent.value}٪ نرخ تکمیل در صدر قرار دارد.',
            ),
            color: Colors.purple,
          ),
          const SizedBox(height: 12),
          AnalyticsInsightCard(
            icon: Icons.local_fire_department_rounded,
            title: 'تداوم و نظم روزانه',
            description: controller.currentStreak.value > 0
                ? toPersianNumber(
                    'شما ${controller.currentStreak.value} روز متوالی است که '
                    'تسک‌هایتان را پیش می‌برید.',
                  )
                : 'با تکمیل منظم کارهای روزانه، زنجیره موفقیت خود را بسازید.',
            color: Colors.amber,
          ),
        ],
      ),
    );
  }
}

class AnalyticsInsightCard extends StatelessWidget {
  const AnalyticsInsightCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    super.key,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.appCardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: context.appTextColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 11,
                    color: context.appMutedTextColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
