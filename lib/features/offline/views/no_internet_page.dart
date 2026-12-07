import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/core/routes/pages.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/core/widgets/loading.dart';
import 'package:tikdone_app/data/services/connectivity_service.dart';
import 'package:tikdone_app/features/auth/view_model/auth_view_model.dart';
import 'package:tikdone_app/features/auth/views/widgets/amient_glows.dart';

/// Shown on launch when the device has no cached data and no internet connection.
class NoInternetPage extends StatefulWidget {
  const NoInternetPage({super.key});

  @override
  State<NoInternetPage> createState() => _NoInternetPageState();
}

class _NoInternetPageState extends State<NoInternetPage> {
  final RxBool _isChecking = false.obs;
  Worker? _connectivityWorker;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    if (locator.isRegistered<ConnectivityService>()) {
      final connectivityService = locator<ConnectivityService>();
      _connectivityWorker = ever<bool>(connectivityService.isOnline, (online) {
        if (online && !_navigated) {
          _proceedAfterReconnect();
        }
      });
    }
  }

  Future<void> _retryConnection() async {
    if (_isChecking.value || _navigated) return;
    _isChecking.value = true;

    final bool connected = locator.isRegistered<ConnectivityService>()
        ? await locator<ConnectivityService>().checkConnectionNow()
        : false;

    _isChecking.value = false;

    if (connected) {
      await _proceedAfterReconnect();
    } else if (mounted) {
      Get.snackbar(
        'عدم اتصال به اینترنت',
        'هنوز اتصال اینترنت برقرار نیست. لطفاً Wi-Fi یا اینترنت همراه خود را روشن کنید.',
        backgroundColor: Colors.redAccent.withValues(alpha: 0.9),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  Future<void> _proceedAfterReconnect() async {
    if (_navigated) return;
    _navigated = true;

    if (Get.isRegistered<AuthViewModel>()) {
      await Get.find<AuthViewModel>().checkSession();
    } else {
      Get.offAllNamed(AppPages.splash);
    }
  }

  @override
  void dispose() {
    _connectivityWorker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackgroundColor,
      body: Stack(
        children: [
          const AmbientGlows(),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: context.appCardColor.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        blurRadius: 30,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.deepOrange.withValues(alpha: 0.12),
                        ),
                        child: const Icon(
                          Icons.wifi_off_rounded,
                          size: 44,
                          color: Colors.deepOrange,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'به اینترنت متصل شوید',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: context.appTextColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'هیچ اطلاعاتی در حافظه گوشی ذخیره نشده است. برای ورود به حساب کاربری و دریافت اطلاعات، لطفاً به اینترنت متصل شوید.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.7,
                          color: context.appMutedTextColor,
                        ),
                      ),
                      const SizedBox(height: 28),
                      Obx(
                        () => SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed:
                                _isChecking.value ? null : _retryConnection,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            icon: _isChecking.value
                                ? const SizedBox.shrink()
                                : const Icon(
                                    Icons.refresh_rounded,
                                    color: Colors.white,
                                  ),
                            label: _isChecking.value
                                ? const Loading(color: Colors.white)
                                : const Text(
                                    'بررسی مجدد اتصال',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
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
