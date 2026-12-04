import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/data/models/task_model.dart';

import '../../view_model/home_view_model.dart';
import 'home_task_shared.dart';

/// Card representing a single pending task in today's active tasks list.
class ActiveTaskItem extends GetView<HomeViewModel> {
  final TaskModel task;

  const ActiveTaskItem({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    final String timeStr = formatTaskRemindTime(task.remindAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.appCardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          TaskStatusCheckbox(
            isCompleted: false,
            onTap: () => controller.toggleTaskStatus(task),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: context.appTextColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Obx(() {
                      final cat = controller.findCategoryById(task.categoryId);
                      final String catName = cat?.title ?? 'بدون دسته';
                      final Color catColor = cat != null
                          ? ThemeHelper.parsePrimaryColor(cat.theme)
                          : Colors.grey;
                      return _TaskTag(text: catName, color: catColor);
                    }),
                    if (task.priority > 0) _PriorityTag(priority: task.priority),
                    if (timeStr.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.notifications_active_rounded,
                            size: 12,
                            color: Colors.amber.shade700,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            timeStr,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: context.appMutedTextColor,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PriorityTag extends StatelessWidget {
  final int priority;

  const _PriorityTag({required this.priority});

  String _label() {
    switch (priority) {
      case 1:
        return 'فوری';
      case 2:
        return 'معمولی';
      case 3:
        return 'کم‌اهمیت';
      default:
        return 'فوری';
    }
  }

  Color _color() {
    switch (priority) {
      case 1:
        return Colors.red;
      case 2:
        return Colors.blue;
      case 3:
        return Colors.grey;
      default:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    final String label = _label();
    final Color color = _color();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flag_rounded, size: 10, color: color),
          const SizedBox(width: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskTag extends StatelessWidget {
  final String text;
  final Color color;

  const _TaskTag({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 6, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
