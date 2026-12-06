import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/core/widgets/ambient_glow.dart';
import 'package:tikdone_app/core/widgets/loading.dart';
import 'package:tikdone_app/core/widgets/shimmer_loading.dart';
import 'package:tikdone_app/features/profile/view_model/profile_view_model.dart';

class ProfilePage extends GetView<ProfileViewModel> {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackgroundColor,
      body: Stack(
        children: [
          const AmbientGlow(
            top: -80,
            right: -60,
            size: 260,
            blurRadius: 90,
            opacity: 0.14,
            color: AppColors.primary,
          ),
          const AmbientGlow(
            bottom: -100,
            left: -80,
            size: 240,
            blurRadius: 90,
            opacity: 0.1,
            color: AppColors.tertiary,
          ),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Form(
                      key: controller.formKey,
                      child: Obx(
                        () => controller.isFetching.value
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: const [
                                  AppShimmer(
                                    child: ShimmerBox(
                                      height: 220,
                                      borderRadius: 24,
                                    ),
                                  ),
                                  SizedBox(height: 20),
                                  AppShimmer(
                                    child: ShimmerBox(
                                      height: 210,
                                      borderRadius: 20,
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildAvatarHeroCard(context),
                                  const SizedBox(height: 20),
                                  _buildAccountFormCard(context),
                                  const SizedBox(height: 28),
                                  _buildActionButtons(context),
                                  const SizedBox(height: 20),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'پروفایل و حساب کاربری',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: context.appTextColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'تصویر پروفایل و نام حساب خود را شخصی‌سازی کنید',
                style: TextStyle(
                  fontSize: 11,
                  color: context.appMutedTextColor,
                ),
              ),
            ],
          ),
          IconButton(
            icon: Icon(Icons.close_rounded, color: context.appMutedTextColor),
            onPressed: () => Get.back(),
            style: IconButton.styleFrom(backgroundColor: context.appCardColor),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarHeroCard(BuildContext context) {
    return Container(
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: context.appCardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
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
                  color: AppColors.primary.withValues(alpha: 0.14),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Center(
              child: Column(
                children: [
                  Obx(() {
                    final File? localFile = controller.selectedImage.value;
                    final String networkUrl = controller.currentAvatarUrl;

                    return GestureDetector(
                      onTap: () => _showImagePickerSheet(context),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 108,
                            height: 108,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primary.withValues(alpha: 0.1),
                              border: Border.all(
                                color: AppColors.primary,
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.2),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: _buildAvatarImage(localFile, networkUrl),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            left: 0,
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: context.appCardColor,
                                  width: 2.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.35),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                  Obx(
                    () => Text(
                      controller.namePreview.value,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: context.appTextColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Obx(
                    () => Text(
                      controller.currentEmail,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.appMutedTextColor,
                      ),
                    ),
                  ),
                  Obx(() {
                    if (controller.selectedImage.value == null) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.photo_library_rounded,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'تصویر جدید آماده ذخیره است',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: controller.clearSelectedImage,
                              child: const Icon(
                                Icons.close_rounded,
                                size: 14,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarImage(File? localFile, String networkUrl) {
    if (localFile != null && localFile.path.isNotEmpty) {
      return Image.file(localFile, fit: BoxFit.cover);
    }
    if (networkUrl.isNotEmpty) {
      return Image.network(
        networkUrl,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const AvatarShimmer(size: 108);
        },
        errorBuilder: (_, __, ___) => const Icon(
          Icons.person_rounded,
          size: 52,
          color: AppColors.primary,
        ),
      );
    }
    return const Icon(
      Icons.person_rounded,
      size: 52,
      color: AppColors.primary,
    );
  }

  Widget _buildAccountFormCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.appCardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.badge_outlined,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'اطلاعات حساب کاربری',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: context.appTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'نام حساب کاربری',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: context.appTextColor,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller.nameController,
            maxLength: 50,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: context.appTextColor,
            ),
            cursorColor: AppColors.primary,
            decoration: InputDecoration(
              hintText: 'نام و نام خانوادگی خود را وارد کنید...',
              hintStyle: TextStyle(
                fontSize: 13,
                color: context.appMutedTextColor,
              ),
              filled: true,
              fillColor: context.appBackgroundColor,
              counterText: '',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
              prefixIcon: const Icon(
                Icons.person_outline_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              suffixIcon: Obx(
                () => controller.namePreview.value != 'کاربر تیک‌دان'
                    ? IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: context.appMutedTextColor,
                        ),
                        onPressed: () => controller.nameController.clear(),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'ایمیل حساب',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: context.appTextColor,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: context.appBackgroundColor.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.email_outlined,
                  size: 20,
                  color: context.appMutedTextColor,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Obx(
                    () => Text(
                      controller.currentEmail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: context.appMutedTextColor,
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: context.appCardColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'غیرقابل تغییر',
                    style: TextStyle(
                      fontSize: 10,
                      color: context.appMutedTextColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        Obx(
          () => Container(
            height: 56,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.secondary],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: controller.isLoading.value
                    ? null
                    : () => controller.saveProfile(context),
                child: Center(
                  child: controller.isLoading.value
                      ? const Loading(color: Colors.white)
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(
                              Icons.check_circle_rounded,
                              color: Colors.white,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'ذخیره تغییرات',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: () => Get.back(),
          icon: Icon(Icons.close_rounded, color: context.appMutedTextColor),
          label: Text(
            'انصراف',
            style: TextStyle(color: context.appMutedTextColor),
          ),
        ),
      ],
    );
  }

  void _showImagePickerSheet(BuildContext context) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        decoration: BoxDecoration(
          color: context.appCardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade400.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'انتخاب تصویر پروفایل',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: context.appTextColor,
              ),
            ),
            const SizedBox(height: 16),
            _buildPickerOption(
              context: context,
              icon: Icons.photo_library_rounded,
              title: 'انتخاب از گالری',
              onTap: () {
                Get.back();
                controller.pickImage(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 10),
            _buildPickerOption(
              context: context,
              icon: Icons.camera_alt_rounded,
              title: 'گرفتن عکس با دوربین',
              onTap: () {
                Get.back();
                controller.pickImage(ImageSource.camera);
              },
            ),
            if (controller.selectedImage.value != null) ...[
              const SizedBox(height: 10),
              _buildPickerOption(
                context: context,
                icon: Icons.delete_outline_rounded,
                title: 'حذف تصویر انتخاب‌شده',
                color: Colors.red,
                onTap: () {
                  Get.back();
                  controller.clearSelectedImage();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPickerOption({
    required BuildContext context,
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    final itemColor = color ?? context.appTextColor;
    return Material(
      color: context.appBackgroundColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: color ?? AppColors.primary, size: 22),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: itemColor,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.chevron_left_rounded,
                color: context.appMutedTextColor,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
