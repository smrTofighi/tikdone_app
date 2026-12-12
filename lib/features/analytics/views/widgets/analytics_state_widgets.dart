import 'package:flutter/material.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/values/colors.dart';

class AnalyticsErrorState extends StatelessWidget {
  const AnalyticsErrorState({
    required this.error,
    required this.onRetry,
    super.key,
  });

  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 48,
            color: Colors.redAccent,
          ),
          const SizedBox(height: 12),
          Text(
            error ?? 'خطا در دریافت اطلاعات آماری',
            style: const TextStyle(color: Colors.redAccent),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
            ),
            child: const Text(
              'تلاش مجدد',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class AnalyticsEmptyState extends StatelessWidget {
  const AnalyticsEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 80),
      child: Column(
        children: [
          const Text('📊', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          Text(
            'هنوز آماری برای نمایش وجود ندارد!',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: context.appTextColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'با ساخت و تکمیل اولین تسک‌ها، نمودارهای پیشرفتت اینجا ظاهر میشن.',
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
