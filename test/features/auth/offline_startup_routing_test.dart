import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:tikdone_app/core/config/storage_key.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/core/routes/pages.dart';
import 'package:tikdone_app/data/models/user_model.dart';
import 'package:tikdone_app/data/providers/appwrite_provider.dart';
import 'package:tikdone_app/data/services/connectivity_service.dart';
import 'package:tikdone_app/data/services/local_cache_service.dart';
import 'package:tikdone_app/data/services/offline_sync_service.dart';
import 'package:tikdone_app/data/services/storage_service.dart';
import 'package:tikdone_app/features/auth/view_model/auth_view_model.dart';

class _StubConnectionChecker implements InternetConnectionChecker {
  bool connected;
  final _controller = StreamController<InternetConnectionStatus>.broadcast();

  _StubConnectionChecker(this.connected);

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
    tempDir = Directory.systemTemp.createTempSync('tikdone_routing_test_');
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

  Future<AuthViewModel> setupEnv({required bool online}) async {
    await GetStorage().erase();
    final checker = _StubConnectionChecker(online);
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
    connectivityService.isOnline.value = online;

    locator.registerSingleton<InternetConnectionChecker>(checker);
    locator.registerSingleton<StorageService>(storage);
    locator.registerSingleton<LocalCacheService>(cache);
    locator.registerSingleton<AppwriteProvider>(appwrite);
    locator.registerSingleton<OfflineSyncService>(syncService);
    locator.registerSingleton<ConnectivityService>(connectivityService);

    return Get.put(AuthViewModel());
  }

  tearDown(() async {
    if (locator.isRegistered<ConnectivityService>()) {
      locator<ConnectivityService>().dispose();
    }
    if (locator.isRegistered<InternetConnectionChecker>()) {
      locator<InternetConnectionChecker>().dispose();
    }
    Get.reset();
    await locator.reset();
  });

  Widget buildTestApp() {
    return GetMaterialApp(
      initialRoute: AppPages.splash,
      getPages: [
        GetPage(
          name: AppPages.splash,
          page: () => const Scaffold(body: Text('SPLASH')),
        ),
        GetPage(
          name: AppPages.auth,
          page: () => const Scaffold(body: Text('AUTH_PAGE')),
        ),
        GetPage(
          name: AppPages.main,
          page: () => const Scaffold(body: Text('MAIN_PAGE')),
        ),
        GetPage(
          name: AppPages.noInternet,
          page: () => const Scaffold(body: Text('NO_INTERNET_PAGE')),
        ),
      ],
    );
  }

  testWidgets('Offline launch with NO cache navigates to NoInternetPage',
      (tester) async {
    final authVM = await setupEnv(online: false);
    await tester.pumpWidget(buildTestApp());

    await authVM.checkSession();
    await tester.pumpAndSettle();

    expect(find.text('NO_INTERNET_PAGE'), findsOneWidget);
  });

  testWidgets('Offline launch WITH cached user and userId opens MainPage',
      (tester) async {
    final authVM = await setupEnv(online: false);
    await locator<StorageService>().writeValue(StorageKey.userId, 'user_42');
    await locator<LocalCacheService>().saveUser(
      UserModel(name: 'سارا محمدی', email: 'sara@test.com'),
    );

    await tester.pumpWidget(buildTestApp());

    await authVM.checkSession();
    await tester.pumpAndSettle();

    expect(find.text('MAIN_PAGE'), findsOneWidget);
    expect(authVM.currentUser.value?.name, 'سارا محمدی');
  });

  testWidgets('Online launch with NO userId navigates to AuthPage',
      (tester) async {
    final authVM = await setupEnv(online: true);
    await tester.pumpWidget(buildTestApp());

    await authVM.checkSession();
    await tester.pumpAndSettle();

    expect(find.text('AUTH_PAGE'), findsOneWidget);
  });
}
