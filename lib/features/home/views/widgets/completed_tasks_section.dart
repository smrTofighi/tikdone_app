import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/utils/persian_number.dart';
import 'package:tikdone_app/core/values/colors.dart';

import '../../view_model/home_view_model.dart';
import 'completed_task_item.dart';

/// Collapsible section listing today's completed tasks; hidden when none are completed.
class CompletedTasksSection extends GetView<HomeViewModel> {
  const CompletedTasksSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final tasks = controller.completedTasks;

      if (tasks.isEmpty) {
        return const SizedBox.shrink();
      }

      return Column(
        children: [
          InkWell(
            onTap: controller.toggleCompleted,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.appBackgroundColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'تسک‌های انجام‌شده امروز',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: context.appMutedTextColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          toPersianNumber(tasks.length),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: context.appTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  AnimatedRotation(
                    turns: controller.isCompletedExpanded.value ? 0 : -0.25,
                    duration: const Duration(milliseconds: 300),
                    child: Icon(
                      Icons.expand_more_rounded,
                      size: 20,
                      color: context.appMutedTextColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Column(
                children: tasks
                    .map((task) => CompletedTaskItem(task: task))
                    .toList(),
              ),
            ),
            secondChild: const SizedBox(width: double.infinity, height: 0),
            crossFadeState: controller.isCompletedExpanded.value
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            duration: const Duration(milliseconds: 300),
          ),
        ],
      );
    });
  }
}
