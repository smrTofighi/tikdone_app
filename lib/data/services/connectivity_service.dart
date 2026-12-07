import 'dart:async';

import 'package:get/get.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/data/services/offline_sync_service.dart';

/// Tracks live internet connectivity and triggers offline queue synchronization on reconnect.
class ConnectivityService {
  final InternetConnectionChecker _connectionChecker;
  final Future<void> Function()? _onReconnect;

  ConnectivityService({
    InternetConnectionChecker? connectionChecker,
    Future<void> Function()? onReconnect,
  })  : _connectionChecker =
            connectionChecker ?? locator<InternetConnectionChecker>(),
        _onReconnect = onReconnect;

  final RxBool isOnline = true.obs;
  StreamSubscription<InternetConnectionStatus>? _subscription;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    _subscription = _connectionChecker.onStatusChange.listen((status) async {
      final bool connected = status != InternetConnectionStatus.disconnected;
      final bool wasOffline = !isOnline.value;
      isOnline.value = connected;

      if (connected && wasOffline) {
        await _triggerSync();
      }
    });

    // بررسی اولیه غیرمسدودکننده برای مقداردهی دقیق وضعیت اتصال
    unawaited(checkConnectionNow());
  }

  Future<bool> checkConnectionNow() async {
    try {
      final bool connected = await _connectionChecker.hasConnection;
      final bool wasOffline = !isOnline.value;
      isOnline.value = connected;
      if (connected && wasOffline) {
        unawaited(_triggerSync());
      }
      return connected;
    } catch (_) {
      isOnline.value = false;
      return false;
    }
  }

  Future<void> _triggerSync() async {
    if (_onReconnect != null) {
      await _onReconnect!();
      return;
    }
    if (locator.isRegistered<OfflineSyncService>()) {
      await locator<OfflineSyncService>().syncPendingOperations();
    }
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
    _initialized = false;
  }
}
