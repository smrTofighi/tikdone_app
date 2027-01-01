import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/routes/pages.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/features/home/views/widgets/home_quick_add_task_sheet.dart';
import 'package:tikdone_app/features/main/view_model/main_view_model.dart';

/// Animated floating speed-dial menu anchored above the bottom navigation `+` button.
/// Renders inside [MainPage]'s body Stack so full-screen hit-testing and backdrop dimming work reliably.
class CreateActionMenuOverlay extends StatefulWidget {
  const CreateActionMenuOverlay({
    required this.controller,
    super.key,
  });

  final MainViewModel controller;

  @override
  State<CreateActionMenuOverlay> createState() =>
      _CreateActionMenuOverlayState();
}

class _CreateActionMenuOverlayState extends State<CreateActionMenuOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _backdropAnimation;
  late final Animation<double> _taskItemAnimation;
  late final Animation<double> _categoryItemAnimation;
  late final Worker _menuWorker;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
      reverseDuration: const Duration(milliseconds: 220),
    );

    _backdropAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );

    _taskItemAnimation = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.85, curve: Curves.easeOutBack),
      reverseCurve: const Interval(0.15, 1.0, curve: Curves.easeInCubic),
    );

    _categoryItemAnimation = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.15, 1.0, curve: Curves.easeOutBack),
      reverseCurve: const Interval(0.0, 0.85, curve: Curves.easeInCubic),
    );

    if (widget.controller.isCreateMenuOpen.value) {
      _animController.value = 1.0;
    }

    _menuWorker = ever<bool>(
      widget.controller.isCreateMenuOpen,
      _handleMenuStateChanged,
    );
  }

  void _handleMenuStateChanged(bool isOpen) {
    if (isOpen) {
      _animController.forward();
    } else {
      _animController.reverse();
    }
  }

  @override
  void dispose() {
    _menuWorker.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _openCreateTask() {
    widget.controller.closeCreateMenu();
    HomeQuickAddTaskSheet.show(context);
  }

  void _openCreateCategory() {
    widget.controller.closeCreateMenu();
    Get.toNamed(AppPages.createCategory);
  }

  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final dirSign = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    // Matches GlassmorphicBottomNav top of the elevated '+' button:
    // safeBottom + margin(16) + barHeight(70) + buttonLift(20) + spacing(18)
    final menuBottomOffset = safeBottom + 124;

    return AnimatedBuilder(
      animation: _animController,
      builder: (context, _) {
        if (_animController.isDismissed) {
          return const SizedBox.shrink();
        }

        final backdropValue = _backdropAnimation.value.clamp(0.0, 1.0);
        final isInteractive = widget.controller.isCreateMenuOpen.value;

        return Stack(
          fit: StackFit.expand,
          children: [
            // Full-screen blurred & dimmed scrim; tapping dismisses the menu
            IgnorePointer(
              ignoring: !isInteractive,
              child: GestureDetector(
                onTap: widget.controller.closeCreateMenu,
                behavior: HitTestBehavior.opaque,
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 4.0 * backdropValue,
                    sigmaY: 4.0 * backdropValue,
                  ),
                  child: Container(
                    color: Colors.black.withValues(
                      alpha: (AppThemeColors(context).isDarkMode ? 0.5 : 0.32) *
                          backdropValue,
                    ),
                  ),
                ),
              ),
            ),

            // Two animated floating action cards fanning out above the '+' button
            Positioned(
              left: 20,
              right: 20,
              bottom: menuBottomOffset,
              child: IgnorePointer(
                ignoring: !isInteractive,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Row(
                      children: [
                        Expanded(
                          child: _AnimatedActionOption(
                            animation: _taskItemAnimation,
                            slideFrom: Offset(28 * dirSign, 42),
                            icon: Icons.task_alt_rounded,
                            title: 'کار جدید',
                            subtitle: 'ثبت برای امروز',
                            gradientColors: const [
                              AppColors.primary,
                              AppColors.secondary,
                            ],
                            onTap: _openCreateTask,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _AnimatedActionOption(
                            animation: _categoryItemAnimation,
                            slideFrom: Offset(-28 * dirSign, 42),
                            icon: Icons.create_new_folder_rounded,
                            title: 'دسته‌بندی جدید',
                            subtitle: 'ساخت فضای تازه',
                            gradientColors: const [
                              AppColors.tertiary,
                              AppColors.secondary,
                            ],
                            onTap: _openCreateCategory,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AnimatedActionOption extends StatelessWidget {
  const _AnimatedActionOption({
    required this.animation,
    required this.slideFrom,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradientColors,
    required this.onTap,
  });

  final Animation<double> animation;
  final Offset slideFrom;
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Color> gradientColors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = animation.value;
    final clampedOpacity = t.clamp(0.0, 1.0);
    final dx = slideFrom.dx * (1 - t);
    final dy = slideFrom.dy * (1 - t);
    final scale = (0.55 + 0.45 * t).clamp(0.0, 1.15);

    return Opacity(
      opacity: clampedOpacity,
      child: Transform.translate(
        offset: Offset(dx, dy),
        child: Transform.scale(
          scale: scale,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(22),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: BoxDecoration(
                  color: context.appCardColor.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: gradientColors.first.withValues(alpha: 0.22),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: gradientColors.first.withValues(alpha: 0.18),
                      blurRadius: 22,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: gradientColors,
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: gradientColors.first.withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        icon,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: context.appTextColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 10,
                        color: context.appMutedTextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
