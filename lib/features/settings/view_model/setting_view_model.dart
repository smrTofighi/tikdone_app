import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/config/storage_key.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/core/routes/pages.dart';
import 'package:tikdone_app/data/providers/appwrite_provider.dart';
import 'package:tikdone_app/data/services/storage_service.dart';
import 'package:tikdone_app/features/auth/view_model/auth_view_model.dart';
import 'package:tikdone_app/features/home/view_model/home_view_model.dart';

class SettingsViewModel extends GetxController {
  final _storage = locator<StorageService>();
  final _appwrite = locator<AppwriteProvider>();

  // --- اطلاعات کاربر ---
  String get userName {
    if (Get.isRegistered<AuthViewModel>()) {
      return Get.find<AuthViewModel>().model.userModel.name;
    }
    return "کاربر تیک‌دان";
  }

  String get userEmail {
    if (Get.isRegistered<AuthViewModel>()) {
      return Get.find<AuthViewModel>().model.userModel.email;
    }
    return "";
  }

  String get userAvatar {
    if (Get.isRegistered<AuthViewModel>()) {
      return Get.find<AuthViewModel>().model.userModel.image ?? '';
    }
    return '';
  }

  // --- آمار خلاصه ---
  int get completedTasks {
    if (Get.isRegistered<HomeViewModel>()) {
      return Get.find<HomeViewModel>().completedTasksCount;
    }
    return 0;
  }

  final currentStreak = 14.obs;

  int get productivityScore {
    if (Get.isRegistered<HomeViewModel>()) {
      return Get.find<HomeViewModel>().progressPercentInt;
    }
    return 0;
  }

  // --- تنظیمات ظاهر ---
 final themeMode = 'light'.obs;

  @override
  void onInit() {
    super.onInit();
    // خواندن مستقیم از box برای جلوگیری از دریافت رشته خالی ''
    final savedTheme = _storage.box.read('themeMode') ?? 'light';
    themeMode.value = savedTheme;
  }

  void changeTheme(String mode) {
    themeMode.value = mode;
    _storage.box.write('themeMode', mode); // ذخیره قطعی در GetStorage

    if (mode == 'dark') {
      Get.changeThemeMode(ThemeMode.dark);
    } else if (mode == 'light') {
      Get.changeThemeMode(ThemeMode.light);
    } else {
      Get.changeThemeMode(ThemeMode.system);
    }
  }

  // --- خروج از حساب ---
  void logout() async {
    Get.dialog(
      AlertDialog(
        title: const Text('خروج از حساب',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        content:
            const Text('آیا مطمئن هستید که می‌خواهید از تیک‌دان خارج شوید؟'),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('انصراف', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Get.dialog(
                  const Center(
                      child: CircularProgressIndicator(color: Colors.red)),
                  barrierDismissible: false);
              try {
                final sessionId = _storage.getValue(StorageKey.sessionId);
                if (sessionId != null) {
                  await _appwrite.account!.deleteSession(sessionId: sessionId);
                }
                _storage.box.remove(StorageKey.userId);
                _storage.box.remove(StorageKey.sessionId);
                Get.offAllNamed(AppPages.logIn);
              } catch (e) {
                Get.back();
                Get.snackbar('خطا', 'مشکلی در خروج به وجود آمد: $e');
              }
            },
            child: const Text('بله، خروج'),
          ),
        ],
      ),
    );
  }
}
