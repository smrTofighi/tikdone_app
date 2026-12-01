import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/data/models/task_model.dart';

import '../../view_model/home_view_model.dart';
import 'home_task_shared.dart';

/// Card representing a single completed task inside the collapsible completed section.
class CompletedTaskItem extends GetView<HomeViewModel> {
  final TaskModel task;

  const CompletedTaskItem({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    final String timeStr = formatTaskRemindTime(task.remindAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.appCardColor.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          TaskStatusCheckbox(
            isCompleted: true,
            onTap: () => controller.toggleTaskStatus(task),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: const TextStyle(
                    fontSize: 13,
                    decoration: TextDecoration.lineThrough,
                    color: Colors.grey,
                  ),
                ),
                if (timeStr.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    timeStr,
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                ],
              ],
            ),
          ),
          const Icon(
            Icons.done_all_rounded,
            size: 18,
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}
