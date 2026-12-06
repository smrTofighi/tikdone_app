import 'package:flutter/material.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/utils/persian_number.dart';
import 'package:tikdone_app/core/values/colors.dart';

/// Formats a nullable reminder [DateTime] into `HH:mm`, returning an empty string if null.
String formatTaskRemindTime(DateTime? remindAt) {
  if (remindAt == null) return '';
  final hour = remindAt.hour.toString().padLeft(2, '0');
  final minute = remindAt.minute.toString().padLeft(2, '0');
  return toPersianNumber('$hour:$minute');
}

/// Interactive square checkbox used by both active and completed task items on the Homepage.
class TaskStatusCheckbox extends StatelessWidget {
  final bool isCompleted;
  final VoidCallback onTap;

  const TaskStatusCheckbox({
    super.key,
    required this.isCompleted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: isCompleted ? AppColors.primary : context.appBackgroundColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          Icons.check_rounded,
          size: 16,
          color: isCompleted ? Colors.white : Colors.transparent,
        ),
      ),
    );
  }
}
