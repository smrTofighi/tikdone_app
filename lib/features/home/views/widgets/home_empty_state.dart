import 'package:flutter/material.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/features/home/views/widgets/home_quick_add_task_sheet.dart';

/// Empty-state view displayed when there are no tasks scheduled for today.
class HomeEmptyState extends StatelessWidget {
  const HomeEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40.0),
      child: Column(
        children: [
          const Text('🎉', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          Text(
            'هیچ تسکی برای امروز نداری!',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: context.appTextColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'میتونی استراحت کنی یا یک کار جدید تعریف کنی.',
            style: TextStyle(
              fontSize: 12,
              color: context.appMutedTextColor,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => HomeQuickAddTaskSheet.show(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('ایجاد تسک جدید'),
          ),
        ],
      ),
    );
  }
}
