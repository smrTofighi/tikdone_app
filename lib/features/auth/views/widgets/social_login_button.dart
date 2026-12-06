import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';

class SocialLoginButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color iconColor;
  final VoidCallback? onTap;
  final RxBool? isLoading;

  const SocialLoginButton({
    super.key,
    required this.icon,
    required this.title,
    required this.iconColor,
    this.onTap,
    this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading != null) {
      return Obx(() {
        final loading = isLoading!.value;
        return _buildButton(context, loading);
      });
    }
    return _buildButton(context, false);
  }

  Widget _buildButton(BuildContext context, bool loading) {
    return ElevatedButton.icon(
      onPressed: loading ? null : onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: context.appBackgroundColor,
        foregroundColor: context.appTextColor,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      icon: loading
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: iconColor,
              ),
            )
          : Icon(icon, color: iconColor, size: 24),
      label: Text(title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
    );
  }
}
