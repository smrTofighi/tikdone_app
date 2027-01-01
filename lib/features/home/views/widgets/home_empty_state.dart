import 'package:flutter/material.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';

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
            'هیچ کاری برای امروز نداری!',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: context.appTextColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'میتونی استراحت کنی یا با دکمه + یک کار جدید اضافه کنی.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: context.appMutedTextColor,
            ),
          ),
        ],
      ),
    );
  }
}
