import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/data/services/connectivity_service.dart';

/// Displays an offline indicator icon when internet is disconnected and hides automatically when connected.
class OfflineStatusIcon extends StatelessWidget {
  final bool compact;
  final String? offlineMessage;
  final ConnectivityService? connectivityService;

  const OfflineStatusIcon({
    super.key,
    this.compact = false,
    this.offlineMessage,
    this.connectivityService,
  });

  @override
  Widget build(BuildContext context) {
    final ConnectivityService? service = connectivityService ??
        (locator.isRegistered<ConnectivityService>()
            ? locator<ConnectivityService>()
            : null);

    if (service == null) {
      return const SizedBox.shrink();
    }

    return Obx(() {
      if (service.isOnline.value) {
        return const SizedBox.shrink();
      }

      const Color badgeColor = Colors.orangeAccent;

      return Tooltip(
        message: 'اتصال اینترنت برقرار نیست',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Get.snackbar(
                'حالت آفلاین',
                offlineMessage ??
                    'اتصال اینترنت برقرار نیست. تغییرات شما در گوشی ذخیره شده و پس از اتصال ارسال می‌شوند.',
                backgroundColor: Colors.orange.shade800.withValues(alpha: 0.95),
                colorText: Colors.white,
                snackPosition: SnackPosition.BOTTOM,
                margin: const EdgeInsets.all(16),
                duration: const Duration(seconds: 3),
              );
            },
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 8 : 10,
                vertical: compact ? 6 : 6,
              ),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: badgeColor.withValues(alpha: 0.45),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.wifi_off_rounded,
                    size: 16,
                    color: Colors.deepOrange,
                  ),
                  if (!compact) ...[
                    const SizedBox(width: 6),
                    const Text(
                      'آفلاین',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.deepOrange,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}
