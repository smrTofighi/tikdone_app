import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/gen/fonts.gen.dart';

enum CustomSnackbarType {
  success,
  error,
  info,
  warning,
}

enum CustomSnackbarPosition {
  top,
  bottom,
}

class CustomSnackbar {
  CustomSnackbar._();

  static OverlayEntry? _activeEntry;
  static VoidCallback? _activeDismiss;

  static void showSuccess(
    BuildContext context,
    String message, {
    String? title,
    Duration duration = const Duration(seconds: 3),
    CustomSnackbarPosition position = CustomSnackbarPosition.bottom,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    show(
      context,
      message: message,
      title: title,
      type: CustomSnackbarType.success,
      duration: duration,
      position: position,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void showError(
    BuildContext context,
    String message, {
    String? title,
    Duration duration = const Duration(seconds: 4),
    CustomSnackbarPosition position = CustomSnackbarPosition.bottom,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    show(
      context,
      message: message,
      title: title,
      type: CustomSnackbarType.error,
      duration: duration,
      position: position,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void showInfo(
    BuildContext context,
    String message, {
    String? title,
    Duration duration = const Duration(seconds: 3),
    CustomSnackbarPosition position = CustomSnackbarPosition.bottom,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    show(
      context,
      message: message,
      title: title,
      type: CustomSnackbarType.info,
      duration: duration,
      position: position,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void showWarning(
    BuildContext context,
    String message, {
    String? title,
    Duration duration = const Duration(seconds: 3),
    CustomSnackbarPosition position = CustomSnackbarPosition.bottom,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    show(
      context,
      message: message,
      title: title,
      type: CustomSnackbarType.warning,
      duration: duration,
      position: position,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void showSnackbar(
    BuildContext context,
    String title,
    String message,
    CustomSnackbarType type, {
    Duration duration = const Duration(seconds: 3),
    CustomSnackbarPosition position = CustomSnackbarPosition.bottom,
  }) {
    show(
      context,
      title: title,
      message: message,
      type: type,
      duration: duration,
      position: position,
    );
  }

  static void show(
    BuildContext context, {
    required String message,
    String? title,
    CustomSnackbarType type = CustomSnackbarType.info,
    Duration duration = const Duration(seconds: 3),
    CustomSnackbarPosition position = CustomSnackbarPosition.bottom,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final OverlayState? overlay = _resolveOverlay(context);
    if (overlay == null) return;

    dismissCurrent(immediate: true);

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _TikDoneSnackbarOverlay(
        title: title,
        message: message,
        type: type,
        duration: duration,
        position: position,
        actionLabel: actionLabel,
        onAction: onAction,
        onRegisterDismiss: (dismissFn) {
          if (identical(_activeEntry, entry)) {
            _activeDismiss = dismissFn;
          }
        },
        onRemoved: () {
          if (entry.mounted) {
            entry.remove();
          }
          if (identical(_activeEntry, entry)) {
            _activeEntry = null;
            _activeDismiss = null;
          }
        },
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
  }

  static void dismissCurrent({bool immediate = false}) {
    if (immediate) {
      _activeDismiss = null;
      if (_activeEntry?.mounted ?? false) {
        _activeEntry?.remove();
      }
      _activeEntry = null;
      return;
    }
    _activeDismiss?.call();
  }

  static OverlayState? _resolveOverlay(BuildContext context) {
    if (context.mounted) {
      final direct = Overlay.maybeOf(context, rootOverlay: true);
      if (direct != null) return direct;
    }
    final fallbackContext = Get.overlayContext ?? Get.context;
    if (fallbackContext != null && fallbackContext.mounted) {
      return Overlay.maybeOf(fallbackContext, rootOverlay: true);
    }
    return null;
  }
}

class _SnackbarStyle {
  final Color primaryColor;
  final Color secondaryColor;
  final IconData icon;
  final String defaultTitle;

  const _SnackbarStyle({
    required this.primaryColor,
    required this.secondaryColor,
    required this.icon,
    required this.defaultTitle,
  });

  factory _SnackbarStyle.fromType(CustomSnackbarType type) {
    switch (type) {
      case CustomSnackbarType.success:
        return const _SnackbarStyle(
          primaryColor: AppColors.success,
          secondaryColor: Color(0xFF059669),
          icon: Icons.check_rounded,
          defaultTitle: 'انجام شد',
        );
      case CustomSnackbarType.error:
        return const _SnackbarStyle(
          primaryColor: AppColors.error,
          secondaryColor: Color(0xFFEF4444),
          icon: Icons.priority_high_rounded,
          defaultTitle: 'خطا',
        );
      case CustomSnackbarType.warning:
        return const _SnackbarStyle(
          primaryColor: Color(0xFFF59E0B),
          secondaryColor: Color(0xFFD97706),
          icon: Icons.warning_amber_rounded,
          defaultTitle: 'هشدار',
        );
      case CustomSnackbarType.info:
        return const _SnackbarStyle(
          primaryColor: AppColors.primary,
          secondaryColor: AppColors.secondary,
          icon: Icons.info_outline_rounded,
          defaultTitle: 'اطلاع‌رسانی',
        );
    }
  }
}

class _TikDoneSnackbarOverlay extends StatefulWidget {
  final String? title;
  final String message;
  final CustomSnackbarType type;
  final Duration duration;
  final CustomSnackbarPosition position;
  final String? actionLabel;
  final VoidCallback? onAction;
  final ValueChanged<VoidCallback> onRegisterDismiss;
  final VoidCallback onRemoved;

  const _TikDoneSnackbarOverlay({
    required this.title,
    required this.message,
    required this.type,
    required this.duration,
    required this.position,
    required this.actionLabel,
    required this.onAction,
    required this.onRegisterDismiss,
    required this.onRemoved,
  });

  @override
  State<_TikDoneSnackbarOverlay> createState() =>
      _TikDoneSnackbarOverlayState();
}

class _TikDoneSnackbarOverlayState extends State<_TikDoneSnackbarOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _visibilityController;
  late final AnimationController _progressController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Key _dismissKey = UniqueKey();

  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    widget.onRegisterDismiss(_dismiss);

    _visibilityController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      reverseDuration: const Duration(milliseconds: 240),
    );

    final isTop = widget.position == CustomSnackbarPosition.top;
    _slideAnimation = Tween<Offset>(
      begin: Offset(0, isTop ? -0.35 : 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _visibilityController,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      ),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _visibilityController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeIn,
    );

    _scaleAnimation = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _visibilityController,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeIn,
      ),
    );

    _progressController = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _dismiss();
        }
      });

    _visibilityController.forward();
    _progressController.forward();
  }

  Future<void> _dismiss() async {
    if (_isDismissing || !mounted) return;
    _isDismissing = true;
    _progressController.stop();
    await _visibilityController.reverse();
    if (mounted) {
      widget.onRemoved();
    }
  }

  void _pauseTimer() {
    if (!_isDismissing && _progressController.isAnimating) {
      _progressController.stop();
    }
  }

  void _resumeTimer() {
    if (!_isDismissing && !_progressController.isCompleted) {
      _progressController.forward();
    }
  }

  @override
  void dispose() {
    _visibilityController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isTop = widget.position == CustomSnackbarPosition.top;
    final topOffset = mediaQuery.padding.top + 14;
    final bottomOffset =
        mediaQuery.viewInsets.bottom + mediaQuery.padding.bottom + 18;

    return Positioned(
      top: isTop ? topOffset : null,
      bottom: isTop ? null : bottomOffset,
      left: 16,
      right: 16,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Material(
            type: MaterialType.transparency,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Dismissible(
                    key: _dismissKey,
                    direction: DismissDirection.horizontal,
                    onDismissed: (_) {
                      _isDismissing = true;
                      _progressController.stop();
                      widget.onRemoved();
                    },
                    child: GestureDetector(
                      onTapDown: (_) => _pauseTimer(),
                      onTapUp: (_) => _resumeTimer(),
                      onTapCancel: _resumeTimer,
                      child: _SnackbarCard(
                        title: widget.title,
                        message: widget.message,
                        style: _SnackbarStyle.fromType(widget.type),
                        progressAnimation: _progressController,
                        actionLabel: widget.actionLabel,
                        onAction: widget.onAction != null
                            ? () {
                                widget.onAction?.call();
                                _dismiss();
                              }
                            : null,
                        onClose: _dismiss,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SnackbarCard extends StatelessWidget {
  final String? title;
  final String message;
  final _SnackbarStyle style;
  final Animation<double> progressAnimation;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onClose;

  const _SnackbarCard({
    required this.title,
    required this.message,
    required this.style,
    required this.progressAnimation,
    required this.actionLabel,
    required this.onAction,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppThemeColors(context).isDarkMode;
    final resolvedTitle =
        title == null ? style.defaultTitle : (title!.trim().isEmpty ? null : title);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: style.primaryColor.withValues(alpha: isDark ? 0.22 : 0.16),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            decoration: BoxDecoration(
              color: context.appCardColor.withValues(alpha: isDark ? 0.88 : 0.92),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : style.primaryColor.withValues(alpha: 0.22),
                width: 1.2,
              ),
            ),
            child: Stack(
              children: [
                // هاله نوری ملایم هم‌راستا با زبان بصری اپلیکیشن
                PositionedDirectional(
                  top: -36,
                  start: -28,
                  child: IgnorePointer(
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            style.primaryColor
                                .withValues(alpha: isDark ? 0.22 : 0.14),
                            style.primaryColor.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding:
                          const EdgeInsetsDirectional.fromSTEB(14, 13, 12, 13),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _IconBadge(style: style),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (resolvedTitle != null) ...[
                                  Text(
                                    resolvedTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: FontFamily.samim,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.bold,
                                      color: context.appTextColor,
                                      height: 1.3,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                ],
                                Text(
                                  message,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: FontFamily.samim,
                                    fontSize: resolvedTitle != null ? 12.2 : 13,
                                    fontWeight: resolvedTitle != null
                                        ? FontWeight.w500
                                        : FontWeight.w600,
                                    color: resolvedTitle != null
                                        ? context.appMutedTextColor
                                        : context.appTextColor,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (actionLabel != null && onAction != null) ...[
                            const SizedBox(width: 8),
                            _ActionPill(
                              label: actionLabel!,
                              color: style.primaryColor,
                              onTap: onAction!,
                            ),
                          ],
                          const SizedBox(width: 4),
                          _CloseButton(onTap: onClose),
                        ],
                      ),
                    ),
                    _ProgressIndicatorBar(
                      animation: progressAnimation,
                      style: style,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  final _SnackbarStyle style;

  const _IconBadge({required this.style});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          colors: [style.primaryColor, style.secondaryColor],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        boxShadow: [
          BoxShadow(
            color: style.primaryColor.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        style.icon,
        color: Colors.white,
        size: 21,
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionPill({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: FontFamily.samim,
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  final VoidCallback onTap;

  const _CloseButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(
          Icons.close_rounded,
          size: 18,
          color: context.appMutedTextColor.withValues(alpha: 0.8),
        ),
      ),
    );
  }
}

class _ProgressIndicatorBar extends StatelessWidget {
  final Animation<double> animation;
  final _SnackbarStyle style;

  const _ProgressIndicatorBar({
    required this.animation,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 3,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final remaining = (1.0 - animation.value).clamp(0.0, 1.0);
          return Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: remaining,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [style.primaryColor, style.secondaryColor],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
