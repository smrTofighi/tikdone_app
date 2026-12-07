import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/core/widgets/offline_status_icon.dart';
import 'package:tikdone_app/data/providers/appwrite_provider.dart';
import 'package:tikdone_app/data/services/connectivity_service.dart';
import 'package:tikdone_app/data/services/local_cache_service.dart';
import 'package:tikdone_app/data/services/offline_sync_service.dart';
import 'package:tikdone_app/data/services/storage_service.dart';
import 'package:tikdone_app/features/auth/view_model/auth_view_model.dart';
import 'package:tikdone_app/features/auth/views/pages/auth_page.dart';
import 'package:tikdone_app/features/offline/views/no_internet_page.dart';

class _TestConnectionChecker implements InternetConnectionChecker {
  bool connected;
  final _controller = StreamController<InternetConnectionStatus>.broadcast();

  _TestConnectionChecker(this.connected);

  @override
  Future<bool> get hasConnection async => connected;

  @override
  Stream<InternetConnectionStatus> get onStatusChange => _controller.stream;

  @override
  Future<InternetConnectionStatus> get connectionStatus async => connected
      ? InternetConnectionStatus.connected
      : InternetConnectionStatus.disconnected;

  @override
  void dispose() {
    _controller.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() async {
    tempDir = Directory.systemTemp.createTempSync('tikdone_ui_test_');
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => tempDir.path);
    await GetStorage.init();
  });

  tearDownAll(() {
    try {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    } catch (_) {}
  });

  tearDown(() async {
    Get.reset();
    await locator.reset();
  });

  testWidgets(
      'OfflineStatusIcon shows wifi_off icon when offline and hides when online',
      (tester) async {
    final checker = _TestConnectionChecker(false);
    final service = ConnectivityService(connectionChecker: checker);
    service.isOnline.value = false;

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: OfflineStatusIcon(connectivityService: service),
        ),
      ),
    );

    expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
    expect(find.text('آفلاین'), findsOneWidget);

    // وقتی اینترنت وصل می‌شود، آیکون باید پنهان شود
    service.isOnline.value = true;
    await tester.pump();

    expect(find.byIcon(Icons.wifi_off_rounded), findsNothing);
    expect(find.text('آفلاین'), findsNothing);

    service.dispose();
    checker.dispose();
  });

  testWidgets('NoInternetPage renders connect-to-internet prompt and retry button',
      (tester) async {
    await tester.pumpWidget(
      const GetMaterialApp(
        home: NoInternetPage(),
      ),
    );

    expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
    expect(find.text('به اینترنت متصل شوید'), findsOneWidget);
    expect(find.text('بررسی مجدد اتصال'), findsOneWidget);
  });

  testWidgets('AuthPage shows OfflineStatusIcon when offline and hides when online',
      (tester) async {
    final checker = _TestConnectionChecker(false);
    final storage = StorageService();
    final cache = LocalCacheService(storageService: storage);
    final appwrite = AppwriteProvider();
    final syncService = OfflineSyncService(
      appwriteProvider: appwrite,
      connectionChecker: checker,
      localCacheService: cache,
      storageService: storage,
    );
    final connectivityService = ConnectivityService(connectionChecker: checker);
    connectivityService.isOnline.value = false;

    locator.registerSingleton<InternetConnectionChecker>(checker);
    locator.registerSingleton<StorageService>(storage);
    locator.registerSingleton<LocalCacheService>(cache);
    locator.registerSingleton<AppwriteProvider>(appwrite);
    locator.registerSingleton<OfflineSyncService>(syncService);
    locator.registerSingleton<ConnectivityService>(connectivityService);

    Get.put(AuthViewModel());

    await tester.pumpWidget(
      const GetMaterialApp(
        home: AuthPage(),
      ),
    );

    expect(find.byType(OfflineStatusIcon), findsOneWidget);
    expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);

    connectivityService.isOnline.value = true;
    await tester.pump();

    expect(find.byIcon(Icons.wifi_off_rounded), findsNothing);

    connectivityService.dispose();
    checker.dispose();
  });
}
