import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as appwrite_models;
import 'package:fpdart/fpdart.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:tikdone_app/core/config/appwrite_config.dart';
import 'package:tikdone_app/core/config/storage_key.dart';
import 'package:tikdone_app/core/errors/failure.dart';
import 'package:tikdone_app/core/errors/server_exception.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/data/models/user_model.dart';
import 'package:tikdone_app/data/providers/appwrite_provider.dart';
import 'package:tikdone_app/data/services/storage_service.dart';

class ProfileRepository {
  final _appwrite = locator<AppwriteProvider>();
  final _connectionChecker = locator<InternetConnectionChecker>();
  final _storageService = locator<StorageService>();

  Future<Either<Failure, UserModel>> getProfile() async {
    try {
      if (!await _connectionChecker.hasConnection) {
        return left(Failure('لطفاً اتصال اینترنت خود را بررسی کنید'));
      }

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

      return right(
        UserModel(
          name: user.name,
          email: user.email,
          image: profileImage,
        ),
      );
    } on AppwriteException catch (e) {
      return left(Failure(e.message ?? 'خطای سرور Appwrite'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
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
    try {
      if (!await _connectionChecker.hasConnection) {
        return left(Failure('لطفاً اتصال اینترنت خود را بررسی کنید'));
      }

      final String trimmedName = name.trim();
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

      final String userId =
          (_storageService.getValue(StorageKey.userId) as String?)
                      ?.isNotEmpty ==
                  true
              ? _storageService.getValue(StorageKey.userId) as String
              : updatedAccount.$id;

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
          documentId: userId,
          data: docData,
        );
      } on AppwriteException catch (e) {
        if (e.code == 404) {
          await _appwrite.databases!.createDocument(
            databaseId: AppwriteConfig.databaseId,
            collectionId: AppwriteConfig.userCollectionId,
            documentId: userId,
            data: {
              'id': userId,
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

      return right(
        UserModel(
          name: updatedAccount.name,
          email: updatedAccount.email,
          image: finalImageUrl,
        ),
      );
    } on AppwriteException catch (e) {
      return left(Failure(e.message ?? 'خطا در به‌روزرسانی پروفایل'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }
}
