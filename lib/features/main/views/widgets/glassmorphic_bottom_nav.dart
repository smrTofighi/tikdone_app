import 'dart:ui';

import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/features/main/view_model/main_view_model.dart';

class GlassmorphicBottomNav extends StatelessWidget {
  const GlassmorphicBottomNav({super.key});

  @override
  Widget build(BuildContext context) {
    final MainViewModel controller = Get.find<MainViewModel>();

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.only(left: 20, right: 20, bottom: 16),
        height: 70,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(35),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                child: Container(
                  decoration: BoxDecoration(
                    color: context.appCardColor.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(35),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        blurRadius: 32,
                        offset: const Offset(0, 8),
                      )
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _BottomNavItem(
                        controller: controller,
                        index: 0,
                        icon: Icons.home_rounded,
                        label: 'خانه',
                      ),
                      _BottomNavItem(
                        controller: controller,
                        index: 1,
                        icon: Icons.folder_open_rounded,
                        label: 'دسته‌ها',
                      ),
                      const SizedBox(width: 60),
                      _BottomNavItem(
                        controller: controller,
                        index: 2,
                        icon: Icons.donut_large_rounded,
                        label: 'آمار',
                      ),
                      _BottomNavItem(
                        controller: controller,
                        index: 3,
                        icon: Icons.manage_accounts_rounded,
                        label: 'تنظیمات',
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: Transform.translate(
                offset: const Offset(0, -20),
                child: GestureDetector(
                  onTap: controller.toggleCreateMenu,
                  child: Obx(() {
                    final isOpen = controller.isCreateMenuOpen.value;
                    return AnimatedScale(
                      scale: isOpen ? 1.06 : 1.0,
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutBack,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: isOpen
                                ? const [
                                    AppColors.secondary,
                                    AppColors.tertiary,
                                  ]
                                : const [
                                    AppColors.primary,
                                    AppColors.primary,
                                    AppColors.secondary,
                                  ],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (isOpen
                                      ? AppColors.tertiary
                                      : AppColors.primary)
                                  .withValues(alpha: isOpen ? 0.45 : 0.4),
                              blurRadius: isOpen ? 28 : 24,
                              offset: const Offset(0, 10),
                            )
                          ],
                        ),
                        child: AnimatedRotation(
                          turns: isOpen ? 0.125 : 0.0,
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutBack,
                          child: const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.controller,
    required this.index,
    required this.icon,
    required this.label,
  });

  final MainViewModel controller;
  final int index;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => controller.changePage(index),
      behavior: HitTestBehavior.opaque,
      child: Obx(() {
        final isSelected = controller.selectedIndex.value == index;

        return SizedBox(
          width: 52,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutBack,
            transform: Matrix4.translationValues(0, isSelected ? -4.0 : 0.0, 0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: isSelected ? 1.25 : 1.0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    icon,
                    size: 24,
                    color: isSelected
                        ? AppColors.primary
                        : context.appMutedTextColor,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedOpacity(
                  opacity: isSelected ? 1.0 : 0.5,
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primary
                          : context.appMutedTextColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
