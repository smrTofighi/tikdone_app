import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/utils/persian_number.dart';

import '../../view_model/home_view_model.dart';
import 'active_task_item.dart';
import 'home_section_header.dart';

/// Displays today's pending tasks with a live counter badge or an all-done banner when empty.
class ActiveTasksSection extends GetView<HomeViewModel> {
  const ActiveTasksSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        HomeSectionHeader(
          title: 'وظایف در انتظار',
          accentColor: Colors.orange,
          badge: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Obx(
              () => Text(
                toPersianNumber(controller.pendingTasks.length),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Obx(() {
          final tasks = controller.pendingTasks;

          if (tasks.isEmpty) {
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.appCardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.green.shade100),
              ),
              child: Row(
                children: [
                  const Text('😎', style: TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'عالیه!',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        Text(
                          'تمام وظایف امروزت رو انجام دادی.',
                          style: TextStyle(
                            fontSize: 12,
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

          return Column(
            children: tasks
                .map((task) => ActiveTaskItem(task: task))
                .toList(),
          );
        }),
      ],
    );
  }
}
