import 'dart:developer';

import 'package:appwrite/models.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/config/storage_key.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/core/routes/pages.dart';
import 'package:tikdone_app/data/services/connectivity_service.dart';
import 'package:tikdone_app/data/services/local_cache_service.dart';
import 'package:tikdone_app/data/services/offline_sync_service.dart';
import 'package:tikdone_app/data/services/storage_service.dart';
import 'package:tikdone_app/core/utils/custom_snackbar.dart';
import 'package:tikdone_app/data/models/user_model.dart';
import 'package:tikdone_app/features/auth/repository/auth_repository.dart';

class AuthViewModel extends GetxController {
  late AuthRepository _repository;
  AuthRepository get repository => _repository;
  AuthViewModel() {
    _repository = AuthRepository();
  }
  RxBool isLoading = RxBool(false);
  final RxBool isGoogleLoading = false.obs;
  final RxBool isLogin = true.obs;
  final Rxn<UserModel> currentUser = Rxn<UserModel>();
  late Session userSession;

  void setAuthMode(bool loginMode) {
    isLogin.value = loginMode;
  }

  void updateCurrentUser(UserModel updatedUser) {
    _repository.userModel = updatedUser;
    currentUser.value = updatedUser;
  }

  void clearSessionState() {
    final fallbackUser = UserModel(name: 'کاربر تیک‌دان', email: '');
    _repository.userModel = fallbackUser;
    currentUser.value = null;
  }

  void _enterOfflineMode() {
    final cachedUser = locator<LocalCacheService>().getCachedUser();
    if (cachedUser != null) {
      _repository.userModel = cachedUser;
      currentUser.value = cachedUser;
    } else {
      currentUser.value = _repository.userModel;
    }
    Get.offNamed(AppPages.main);
  }

  Future<void> checkSession() async {
    final String userId =
        (locator<StorageService>().getValue(StorageKey.userId) as String?) ??
            '';
    log('Stored userId: $userId');

    final localCache = locator<LocalCacheService>();
    final bool hasCache = localCache.hasAnyCachedData();
    final bool isOnline =
        await locator<ConnectivityService>().checkConnectionNow();

    // حالت آفلاین
    if (!isOnline) {
      if (userId.isNotEmpty && hasCache) {
        _enterOfflineMode();
      } else {
        Get.offNamed(AppPages.noInternet);
      }
      return;
    }

    // حالت آنلاین بدون سشن ذخیره‌شده
    if (userId.isEmpty) {
      Get.offNamed(AppPages.auth);
      return;
    }

    // حالت آنلاین با سشن ذخیره‌شده
    final res = await _repository.checkSession();
    await res.fold<Future<void>>(
      (failure) async {
        log(failure.message);
        if (failure.message == 'NETWORK_ERROR') {
          if (hasCache) {
            _enterOfflineMode();
          } else {
            Get.offNamed(AppPages.noInternet);
          }
          return;
        }
        Get.offNamed(AppPages.auth);
      },
      (session) async {
        userSession = session;
        currentUser.value = _repository.userModel;
        // قبل از باز شدن صفحه اصلی، تمام تغییرات آفلاین قبلی به سرور ارسال شوند
        await locator<OfflineSyncService>()
            .syncPendingOperations(refreshUI: false);
        Get.offNamed(AppPages.main);
      },
    );
  }

  void signUpUser({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required BuildContext context,
  }) async {
    isLoading(true);
    var res = await _repository.signInUser(
      email: email,
      password: password,
      firstName: firstName,
      lastName: lastName,
    );
    res.fold(
      (failure) {
        log(failure.message);
        isLoading(false);
        CustomSnackbar.showError(context, failure.message);
      },
      (user) {
        log(user.email);
        isLoading(false);
        setAuthMode(true);
        if (context.mounted) {
          CustomSnackbar.showSuccess(context, 'Created: ${user.email}');
        }
      },
    );
  }

  void logInUser({
    required String email,
    required String password,
    required BuildContext context,
  }) async {
    isLoading(true);
    var res = await _repository.logInUser(email: email, password: password);
    res.fold(
      (failure) {
        log(failure.message);
        isLoading(false);
        CustomSnackbar.showError(context, failure.message);
      },
      (session) {
        isLoading(false);
        userSession = session;
        currentUser.value = _repository.userModel;
        Get.offNamed(AppPages.main);
        CustomSnackbar.showSuccess(context, session.userId);
      },
    );
  }

  Future<void> logInWithGoogle(BuildContext context) async {
    if (isLoading.value || isGoogleLoading.value) return;
    isGoogleLoading(true);
    final res = await _repository.logInWithGoogle();
    res.fold(
      (failure) {
        log(failure.message);
        isGoogleLoading(false);
        if (context.mounted) {
          CustomSnackbar.showError(context, failure.message);
        }
      },
      (session) {
        isGoogleLoading(false);
        userSession = session;
        currentUser.value = _repository.userModel;
        if (context.mounted) {
          CustomSnackbar.showSuccess(
            context,
            'خوش آمدید ${_repository.userModel.name}',
          );
        }
        Get.offNamed(AppPages.main);
      },
    );
  }
}
