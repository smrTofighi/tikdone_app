import 'dart:ui';

import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/utils/persian_number.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/core/widgets/offline_status_icon.dart';

import '../../view_model/home_view_model.dart';

/// Top welcome card displaying the user's greeting, current Persian date, and daily progress.
class GreetingBanner extends GetView<HomeViewModel> {
  const GreetingBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: context.appCardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          _AmbientGlowCircle(
            top: -40,
            left: -40,
            size: 120,
            color: AppColors.primary.withValues(alpha: 0.15),
          ),
          _AmbientGlowCircle(
            bottom: -30,
            right: -30,
            size: 100,
            color: Colors.purpleAccent.withValues(alpha: 0.15),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                const SizedBox(height: 8),
                Text(
                  'روز پرانرژی و موفقی داشته باشی! برنامه‌ات آماده است:',
                  style: TextStyle(
                    fontSize: 12,
                    color: context.appMutedTextColor,
                  ),
                ),
                const SizedBox(height: 16),
                _buildProgressCard(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Obx(
                  () => Text(
                    'سلام، ${controller.userName} عزیز',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: context.appTextColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Text('👋', style: TextStyle(fontSize: 18)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const OfflineStatusIcon(compact: true),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    controller.todayDate,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProgressCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.appBackgroundColor.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.verified_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Obx(
                    () => Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: toPersianNumber(controller.completedTasksCount),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          const TextSpan(text: ' تسک انجام شده از '),
                          TextSpan(
                            text: toPersianNumber(
                                '${controller.totalTasksCount} کار امروز'),
                          ),
                        ],
                      ),
                      style: TextStyle(
                        fontSize: 11,
                        color: context.appTextColor,
                      ),
                    ),
                  ),
                ],
              ),
              Obx(
                () => Text(
                  toPersianNumber('${controller.progressPercentInt}٪'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 8,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(10),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) => Align(
                alignment: Alignment.centerRight,
                child: Obx(
                  () => AnimatedContainer(
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOut,
                    width: constraints.maxWidth * controller.progressPercent,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, Colors.blueAccent],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AmbientGlowCircle extends StatelessWidget {
  final double? top;
  final double? bottom;
  final double? left;
  final double? right;
  final double size;
  final Color color;

  const _AmbientGlowCircle({
    this.top,
    this.bottom,
    this.left,
    this.right,
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
      ),
    );
  }
}
