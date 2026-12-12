import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/features/analytics/view_model/analytics_view_model.dart';

class AnalyticsTimeRangeSelector extends GetView<AnalyticsViewModel> {
  const AnalyticsTimeRangeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final ranges = [
      {'key': 'today', 'title': 'امروز'},
      {'key': 'week', 'title': 'این هفته'},
      {'key': 'month', 'title': 'این ماه'},
      {'key': 'year', 'title': 'کل سال'},
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.appCardColor,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        children: ranges.map((item) {
          return Expanded(
            child: Obx(() {
              final isSelected =
                  controller.activeTimeRange.value == item['key'];
              return InkWell(
                onTap: () => controller.setTimeRange(item['key']!),
                borderRadius: BorderRadius.circular(24),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? LinearGradient(
                            colors: [
                              AppColors.primary,
                              AppColors.primary.withValues(alpha: 0.7),
                            ],
                          )
                        : null,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    item['title']!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                      color:
                          isSelected ? Colors.white : context.appMutedTextColor,
                    ),
                  ),
                ),
              );
            }),
          );
        }).toList(),
      ),
    );
  }
}
