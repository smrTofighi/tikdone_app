import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as appwrite_models;
import 'package:fpdart/fpdart.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:tikdone_app/core/config/appwrite_config.dart';
import 'package:tikdone_app/core/config/storage_key.dart';
import 'package:tikdone_app/core/errors/failure.dart';
import 'package:tikdone_app/core/errors/network_error_helper.dart';
import 'package:tikdone_app/core/errors/server_exception.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/data/models/sync_operation_model.dart';
import 'package:tikdone_app/data/models/user_model.dart';
import 'package:tikdone_app/data/providers/appwrite_provider.dart';
import 'package:tikdone_app/data/services/local_cache_service.dart';
import 'package:tikdone_app/data/services/offline_sync_service.dart';
import 'package:tikdone_app/data/services/storage_service.dart';

class ProfileRepository {
  final _appwrite = locator<AppwriteProvider>();
  final _connectionChecker = locator<InternetConnectionChecker>();
  final _storageService = locator<StorageService>();
  final _localCache = locator<LocalCacheService>();
  final _syncService = locator<OfflineSyncService>();

  Future<Either<Failure, UserModel>> getProfile() async {
    try {
      if (!await _connectionChecker.hasConnection) {
        final cached = _localCache.getCachedUser();
        if (cached != null) return right(cached);
        return left(Failure('لطفاً اتصال اینترنت خود را بررسی کنید'));
      }

      await _syncService.syncPendingOperations(refreshUI: false);

      final appwrite_models.User user = await _appwrite.account!.get();
      String? profileImage;

      try {
        final appwrite_models.Document userDocument =
            await _appwrite.databases!.getDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.userCollectionId,
          documentId: user.$id,
        );
        profileImage = userDocument.data['profile_image'] as String?;
      } on AppwriteException catch (e) {
        if (e.code != 404) rethrow;
      }

      final fetched = UserModel(
        name: user.name,
        email: user.email,
        image: profileImage,
      );
      await _localCache.saveUser(fetched);
      return right(fetched);
    } on AppwriteException catch (e) {
      if (isNetworkException(e)) {
        final cached = _localCache.getCachedUser();
        if (cached != null) return right(cached);
      }
      return left(Failure(e.message ?? 'خطای سرور Appwrite'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      if (isNetworkException(e)) {
        final cached = _localCache.getCachedUser();
        if (cached != null) return right(cached);
      }
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }

  Future<Either<Failure, String>> uploadProfileImage({
    required File imageFile,
  }) async {
    try {
      if (!await _connectionChecker.hasConnection) {
        return left(Failure('لطفاً اتصال اینترنت خود را بررسی کنید'));
      }

      final appwrite_models.File uploadedFile =
          await _appwrite.storage!.createFile(
        bucketId: AppwriteConfig.profileImageBucketId,
        fileId: ID.unique(),
        file: InputFile.fromPath(path: imageFile.path),
      );

      final String imageUrl =
          '${AppwriteConfig.endpoint}/storage/buckets/${AppwriteConfig.profileImageBucketId}/files/${uploadedFile.$id}/view?project=${AppwriteConfig.projectId}';

      return right(imageUrl);
    } on AppwriteException catch (e) {
      return left(Failure(e.message ?? 'خطا در آپلود تصویر پروفایل'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      return left(Failure('خطای نامشخص در آپلود تصویر: ${e.toString()}'));
    }
  }

  Future<Either<Failure, UserModel>> updateProfile({
    required String name,
    required String email,
    String? currentImageUrl,
    File? newImageFile,
  }) async {
    final String trimmedName = name.trim();
    final String userId =
        (_storageService.getValue(StorageKey.userId) as String?) ?? '';

    Future<UserModel> saveOfflineAndQueue() async {
      final offlineUser = UserModel(
        name: trimmedName,
        email: email,
        image: currentImageUrl,
      );
      await _localCache.saveUser(offlineUser);
      await _syncService.enqueue(
        SyncOperationModel(
          opId: ID.unique(),
          type: SyncOperationType.updateProfile,
          entityId: userId,
          payload: {
            'name': trimmedName,
            'email': email,
            'currentImageUrl': currentImageUrl,
            'localImagePath': newImageFile?.path,
          },
          createdAt: DateTime.now().toIso8601String(),
        ),
      );
      return offlineUser;
    }

    try {
      if (!await _connectionChecker.hasConnection) {
        final offlineUser = await saveOfflineAndQueue();
        return right(offlineUser);
      }

      String? finalImageUrl = currentImageUrl;

      if (newImageFile != null) {
        final uploadResult = await uploadProfileImage(imageFile: newImageFile);
        final String? uploadedUrl = uploadResult.fold(
          (failure) => throw ServerException(failure.message),
          (url) => url,
        );
        finalImageUrl = uploadedUrl;
      }

      final appwrite_models.User updatedAccount =
          await _appwrite.account!.updateName(name: trimmedName);

      final String resolvedUserId =
          userId.isNotEmpty ? userId : updatedAccount.$id;

      final List<String> nameParts = trimmedName.split(RegExp(r'\s+'));
      final String firstName = nameParts.first;
      final String lastName =
          nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

      final Map<String, dynamic> docData = {
        'full_name': trimmedName,
        'first_name': firstName,
        if (lastName.isNotEmpty) 'last_name': lastName,
        if (finalImageUrl != null && finalImageUrl.isNotEmpty)
          'profile_image': finalImageUrl,
      };

      try {
        await _appwrite.databases!.updateDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.userCollectionId,
          documentId: resolvedUserId,
          data: docData,
        );
      } on AppwriteException catch (e) {
        if (e.code == 404) {
          await _appwrite.databases!.createDocument(
            databaseId: AppwriteConfig.databaseId,
            collectionId: AppwriteConfig.userCollectionId,
            documentId: resolvedUserId,
            data: {
              'id': resolvedUserId,
              'email': email,
              'first_name': firstName,
              'last_name': lastName,
              'full_name': trimmedName,
              if (finalImageUrl != null && finalImageUrl.isNotEmpty)
                'profile_image': finalImageUrl,
            },
          );
        } else {
          rethrow;
        }
      }

      final updatedUser = UserModel(
        name: updatedAccount.name,
        email: updatedAccount.email,
        image: finalImageUrl,
      );
      await _localCache.saveUser(updatedUser);
      return right(updatedUser);
    } on AppwriteException catch (e) {
      if (isNetworkException(e)) {
        final offlineUser = await saveOfflineAndQueue();
        return right(offlineUser);
      }
      return left(Failure(e.message ?? 'خطا در به‌روزرسانی پروفایل'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      if (isNetworkException(e)) {
        final offlineUser = await saveOfflineAndQueue();
        return right(offlineUser);
      }
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }
}
