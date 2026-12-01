import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/routes/pages.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/features/settings/view_model/setting_view_model.dart';

class SettingsPage extends GetView<SettingsViewModel> {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding:
              const EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context),
              const SizedBox(height: 24),
              _buildProfileCard(context),
              const SizedBox(height: 24),
              _buildAccountSection(context),
              const SizedBox(height: 24),
              _buildAppearanceSection(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Text(
      'تنظیمات',
      style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: context.appTextColor),
    );
  }

  // =====================================
  // ۱. کارت پروفایل کاربر (خلاصه)
  // =====================================
  Widget _buildProfileCard(BuildContext context) {
    return Container(
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 24,
              offset: const Offset(0, 8))
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -40,
            left: -40,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
              child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary.withValues(alpha: 0.15))),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary.withValues(alpha: 0.1),
                        border: Border.all(color: AppColors.primary, width: 2),
                        image: controller.userAvatar.isNotEmpty
                            ? DecorationImage(
                                image: NetworkImage(controller.userAvatar),
                                fit: BoxFit.cover)
                            : null,
                      ),
                      child: controller.userAvatar.isEmpty
                          ? const Icon(Icons.person_rounded,
                              size: 32, color: AppColors.primary)
                          : null,
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(controller.userName,
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: context.appTextColor)),
                        Text(controller.userEmail,
                            style: TextStyle(
                                fontSize: 12,
                                color: context.appMutedTextColor)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                      color: context.appBackgroundColor.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Obx(() => _buildStatItem(
                          context,
                          '${controller.completedTasks}',
                          'تسک تکمیل‌شده',
                          AppColors.primary)),
                      Container(
                          width: 1, height: 30, color: Colors.grey.shade300),
                      Obx(() => _buildStatItem(
                          context,
                          '${controller.currentStreak.value} روز',
                          'زنجیره پیوسته',
                          Colors.orange)),
                      Container(
                          width: 1, height: 30, color: Colors.grey.shade300),
                      Obx(() => _buildStatItem(
                          context,
                          '${controller.productivityScore}٪',
                          'بهره‌وری امروز',
                          Colors.blue)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
      BuildContext context, String value, String label, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label,
            style: TextStyle(fontSize: 10, color: context.appMutedTextColor)),
      ],
    );
  }

  // =====================================
  // ۲. مدیریت حساب کاربری
  // =====================================
  Widget _buildAccountSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.admin_panel_settings_rounded,
                color: AppColors.primary, size: 20),
            SizedBox(width: 8),
            Text('مدیریت حساب کاربری',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: context.appTextColor)),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
              color: context.appCardColor,
              borderRadius: BorderRadius.circular(20)),
          child: Column(
            children: [
              _buildActionRow(
                  Icons.person_outline_rounded,
                  'ویرایش اطلاعات و عکس',
                  context.appTextColor,
                  () => Get.toNamed(AppPages.profile)),
              Divider(
                  height: 1,
                  color: Colors.grey.shade200,
                  indent: 50,
                  endIndent: 20),
              _buildActionRow(Icons.lock_outline_rounded, 'تغییر رمز عبور',
                  context.appTextColor, () {
                // TODO: باز کردن فرم تغییر رمز عبور
              }),
              Divider(
                  height: 1,
                  color: Colors.grey.shade200,
                  indent: 50,
                  endIndent: 20),
              _buildActionRow(Icons.logout_rounded, 'خروج از حساب کاربری',
                  Colors.red, controller.logout),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionRow(
      IconData icon, String title, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Text(title,
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.bold, color: color)),
            const Spacer(),
            Icon(Icons.chevron_left_rounded,
                color: Colors.grey.shade400, size: 20),
          ],
        ),
      ),
    );
  }

  // =====================================
  // ۳. تنظیمات ظاهر (Dark Mode)
  // =====================================
  Widget _buildAppearanceSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.palette_rounded, color: AppColors.primary, size: 20),
            SizedBox(width: 8),
            Text('شخصی‌سازی ظاهر',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: context.appTextColor)),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: context.appCardColor,
              borderRadius: BorderRadius.circular(20)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('حالت نمایش کلی',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: context.appTextColor)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                    color: context.appBackgroundColor,
                    borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    _buildThemeButton(
                        context, 'light', 'روشن', Icons.light_mode_rounded),
                    _buildThemeButton(
                        context, 'dark', 'تاریک', Icons.dark_mode_rounded),
                    _buildThemeButton(
                        context, 'auto', 'سیستم', Icons.devices_rounded),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildThemeButton(
      BuildContext context, String mode, String title, IconData icon) {
    return Expanded(
      child: Obx(() {
        final isSelected = controller.themeMode.value == mode;
        return InkWell(
          onTap: () => controller.changeTheme(mode),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? context.appCardColor : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 4)
                    ]
                  : [],
            ),
            child: Column(
              children: [
                Icon(icon,
                    size: 20,
                    color: isSelected
                        ? AppColors.primary
                        : context.appMutedTextColor),
                const SizedBox(height: 4),
                Text(title,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected
                            ? AppColors.primary
                            : context.appMutedTextColor)),
              ],
            ),
          ),
        );
      }),
    );
  }
}
