import 'package:get_it/get_it.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:tikdone_app/data/providers/appwrite_provider.dart';
import 'package:tikdone_app/data/services/connectivity_service.dart';
import 'package:tikdone_app/data/services/local_cache_service.dart';
import 'package:tikdone_app/data/services/notification_service.dart';
import 'package:tikdone_app/data/services/offline_sync_service.dart';
import 'package:tikdone_app/data/services/storage_service.dart';

final locator = GetIt.I;

void setUpLocator() {
  locator.registerLazySingleton<InternetConnectionChecker>(
    () => InternetConnectionChecker.instance,
  );
  locator.registerLazySingleton<AppwriteProvider>(
    () => AppwriteProvider(),
  );
  locator.registerLazySingleton<StorageService>(
    () => StorageService(),
  );
  locator.registerLazySingleton<LocalCacheService>(
    () => LocalCacheService(),
  );
  locator.registerLazySingleton<OfflineSyncService>(
    () => OfflineSyncService(),
  );
  locator.registerLazySingleton<ConnectivityService>(
    () => ConnectivityService(),
  );
  locator.registerLazySingleton<NotificationService>(
    () => NotificationService(),
  );
}
