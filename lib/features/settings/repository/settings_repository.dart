import 'package:appwrite/appwrite.dart';
import 'package:fpdart/fpdart.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:tikdone_app/core/config/storage_key.dart';
import 'package:tikdone_app/core/errors/failure.dart';
import 'package:tikdone_app/core/errors/server_exception.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/data/providers/appwrite_provider.dart';
import 'package:tikdone_app/data/services/local_cache_service.dart';
import 'package:tikdone_app/data/services/offline_sync_service.dart';
import 'package:tikdone_app/data/services/storage_service.dart';

class SettingsRepository {
  static const String appVersion = '1.0.0';

  final _storage = locator<StorageService>();
  final _appwrite = locator<AppwriteProvider>();
  final _connectionChecker = locator<InternetConnectionChecker>();
  final _localCache = locator<LocalCacheService>();
  final _syncService = locator<OfflineSyncService>();

  String getAppVersion() => appVersion;

  String getThemeMode() {
    return _storage.box.read('themeMode') ?? 'light';
  }

  Future<void> saveThemeMode(String mode) async {
    await _storage.box.write('themeMode', mode);
  }

  Future<Either<Failure, void>> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      if (!await _connectionChecker.hasConnection) {
        return left(Failure('لطفاً اتصال اینترنت خود را بررسی کنید'));
      }

      await _appwrite.account!.updatePassword(
        password: newPassword,
        oldPassword: oldPassword,
      );

      return right(null);
    } on AppwriteException catch (e) {
      return left(Failure(e.message ?? 'خطا در تغییر رمز عبور'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }

  Future<Either<Failure, void>> logout() async {
    try {
      if (!await _connectionChecker.hasConnection) {
        return left(Failure('لطفاً اتصال اینترنت خود را بررسی کنید'));
      }

      final String? sessionId =
          _storage.getValue(StorageKey.sessionId) as String?;
      await _appwrite.account!.deleteSession(
        sessionId: (sessionId != null && sessionId.isNotEmpty)
            ? sessionId
            : 'current',
      );

      await _storage.box.remove(StorageKey.userId);
      await _storage.box.remove(StorageKey.sessionId);
      await _localCache.clearAllCache();
      _syncService.refreshPendingCount();

      return right(null);
    } on AppwriteException catch (e) {
      return left(Failure(e.message ?? 'خطا در خروج از حساب کاربری'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }
}
