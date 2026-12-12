import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/routes/pages.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/utils/custom_snackbar.dart';
import 'package:tikdone_app/data/models/user_model.dart';
import 'package:tikdone_app/features/auth/view_model/auth_view_model.dart';
import 'package:tikdone_app/features/settings/repository/settings_repository.dart';

class SettingsViewModel extends GetxController {
  late final SettingsRepository _settingsRepository;

  SettingsViewModel({SettingsRepository? repository}) {
    _settingsRepository = repository ?? SettingsRepository();
  }

  // --- اطلاعات کاربر (واکنش‌گرا) ---
  UserModel? get _currentUser {
    if (Get.isRegistered<AuthViewModel>()) {
      final authVM = Get.find<AuthViewModel>();
      return authVM.currentUser.value ?? authVM.repository.userModel;
    }
    return null;
  }

  String get userName => _currentUser?.name ?? 'کاربر تیک‌دان';

  String get userEmail => _currentUser?.email ?? '';

  String get userAvatar => _currentUser?.image ?? '';

  String get appVersion => _settingsRepository.getAppVersion();

  // --- تنظیمات ظاهر ---
  final themeMode = 'light'.obs;
  final isChangingPassword = false.obs;
  final isLoggingOut = false.obs;

  @override
  void onInit() {
    super.onInit();
    themeMode.value = _settingsRepository.getThemeMode();
  }

  void changeTheme(String mode) {
    themeMode.value = mode;
    _settingsRepository.saveThemeMode(mode);

    if (mode == 'dark') {
      Get.changeThemeMode(ThemeMode.dark);
    } else if (mode == 'light') {
      Get.changeThemeMode(ThemeMode.light);
    } else {
      Get.changeThemeMode(ThemeMode.system);
    }
  }

  // --- تغییر رمز عبور ---
  Future<bool> changePassword(
    BuildContext context, {
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (oldPassword.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty) {
      if (context.mounted && Overlay.maybeOf(context) != null) {
        CustomSnackbar.showError(context, 'لطفاً تمامی فیلدها را پر کنید.');
      }
      return false;
    }
    if (newPassword.length < 8) {
      if (context.mounted && Overlay.maybeOf(context) != null) {
        CustomSnackbar.showError(
          context,
          'رمز عبور جدید باید حداقل ۸ کاراکتر باشد.',
        );
      }
      return false;
    }
    if (newPassword != confirmPassword) {
      if (context.mounted && Overlay.maybeOf(context) != null) {
        CustomSnackbar.showError(
          context,
          'رمز عبور جدید و تکرار آن مطابقت ندارند.',
        );
      }
      return false;
    }

    isChangingPassword.value = true;
    try {
      final res = await _settingsRepository.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
      );

      return res.fold<bool>(
        (failure) {
          if (context.mounted && Overlay.maybeOf(context) != null) {
            CustomSnackbar.showError(context, failure.message);
          }
          return false;
        },
        (_) => true,
      );
    } finally {
      isChangingPassword.value = false;
    }
  }

  // --- خروج از حساب ---
  void logout(BuildContext context) {
    Get.dialog(
      AlertDialog(
        backgroundColor: context.appCardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'خروج از حساب',
          style: TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        content: Text(
          'آیا مطمئن هستید که می‌خواهید از تیک‌دان خارج شوید؟',
          style: TextStyle(fontSize: 13, color: context.appTextColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'انصراف',
              style: TextStyle(color: context.appMutedTextColor),
            ),
          ),
          Obx(
            () => ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: isLoggingOut.value
                  ? null
                  : () async {
                      isLoggingOut.value = true;
                      final res = await _settingsRepository.logout();
                      isLoggingOut.value = false;

                      res.fold(
                        (failure) {
                          Get.back();
                          final targetCtx = Get.context;
                          if (targetCtx != null &&
                              targetCtx.mounted &&
                              Overlay.maybeOf(targetCtx) != null) {
                            CustomSnackbar.showError(
                              targetCtx,
                              failure.message,
                            );
                          }
                        },
                        (_) {
                          if (Get.isRegistered<AuthViewModel>()) {
                            Get.find<AuthViewModel>().clearSessionState();
                          }
                          Get.offAllNamed(AppPages.auth);
                        },
                      );
                    },
              child: isLoggingOut.value
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'بله، خروج',
                      style: TextStyle(color: Colors.white),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
