import 'dart:developer';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:appwrite/models.dart';
import 'package:flutter/services.dart';
import 'package:fpdart/fpdart.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:tikdone_app/core/config/appwrite_config.dart';
import 'package:tikdone_app/core/config/storage_key.dart';
import 'package:tikdone_app/core/errors/failure.dart';
import 'package:tikdone_app/core/errors/network_error_helper.dart';
import 'package:tikdone_app/core/errors/server_exception.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/data/models/user_model.dart';
import 'package:tikdone_app/data/providers/appwrite_provider.dart';
import 'package:tikdone_app/data/services/local_cache_service.dart';
import 'package:tikdone_app/data/services/storage_service.dart';

class AuthModel {
  final _connectionChecker = locator<InternetConnectionChecker>();
  final _appwrite = locator<AppwriteProvider>();
  final _storageService = locator<StorageService>();
  final _localCache = locator<LocalCacheService>();
  UserModel userModel = UserModel(name: 'کاربر تیک‌دان', email: '');



/// Attempts to log in a user with the provided email and password.
/// 
/// This function checks for an internet connection before proceeding to create
/// an email-password session using the Appwrite account service. If successful,
/// it stores the userId and sessionId in the storage service.
/// 
/// It also retrieves and updates the user's profile information, including
/// their name, email, and profile image from the user document.
/// 
/// Returns a `Future` that resolves to an `Either` containing a `Session` on
/// success or a `Failure` with an error message on failure.
/// 
/// Possible failure reasons include lack of internet connection or exceptions
/// from Appwrite services.

  Future<Either<Failure, Session>> logInUser(
      {required String email, required String password}) async {
    try {
      if (await _connectionChecker.hasConnection) {
        var session = await _appwrite.account!.createEmailPasswordSession(
          email: email,
          password: password,
        );
        await _loadSessionAndUser(session);
        return right(session);
      } else {
        return left(Failure("Check Your Internet Connection"));
      }
    } on AppwriteException catch (e) {
      return left(Failure(e.message ?? "خطا در ورود"));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    }
  }

  /// Signs in the user with Google OAuth2 via Appwrite and loads/creates their profile.
  Future<Either<Failure, Session>> logInWithGoogle() async {
    try {
      if (!await _connectionChecker.hasConnection) {
        return left(Failure("Check Your Internet Connection"));
      }

      await _appwrite.account!.createOAuth2Session(
        provider: OAuthProvider.google,
      );

      final Session session =
          await _appwrite.account!.getSession(sessionId: "current");
      await _loadSessionAndUser(session, createProfileIfMissing: true);
      return right(session);
    } on AppwriteException catch (e) {
      return left(Failure(e.message ?? "خطا در ورود با گوگل"));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } on PlatformException catch (e) {
      if (e.code == 'CANCELED') {
        return left(Failure("ورود با گوگل لغو شد"));
      }
      return left(Failure(e.message ?? "خطا در ورود با گوگل"));
    } catch (e) {
      return left(Failure("خطا در ورود با گوگل: ${e.toString()}"));
    }
  }

  Future<void> _loadSessionAndUser(
    Session session, {
    bool createProfileIfMissing = false,
  }) async {
    _storageService.setValue(StorageKey.userId, session.userId);
    _storageService.setValue(StorageKey.sessionId, session.$id);

    final User user = await _appwrite.account!.get();
    String? profileImage;

    try {
      final Document userDocument = await _appwrite.databases!.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.userCollectionId,
        documentId: user.$id,
      );
      profileImage = userDocument.data['profile_image'] as String?;
    } on AppwriteException catch (e) {
      if (e.code != 404 || !createProfileIfMissing) rethrow;

      final String trimmedName = user.name.trim();
      final List<String> nameParts =
          trimmedName.isEmpty ? [] : trimmedName.split(RegExp(r'\s+'));
      final String firstName = nameParts.isNotEmpty ? nameParts.first : '';
      final String lastName =
          nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

      await _appwrite.databases!.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.userCollectionId,
        documentId: user.$id,
        data: {
          "id": user.$id,
          "first_name": firstName,
          "last_name": lastName,
          "full_name": trimmedName,
          "email": user.email,
        },
      );
    }

    userModel = UserModel(
      name: user.name,
      email: user.email,
      image: profileImage,
    );
    await _localCache.saveUser(userModel);
  }


  /// Creates a new user and signs them in.
  ///
  /// Returns a [User] with the created user's information on success or a
  /// [Failure] with an error message on failure.
  ///
  /// Possible failure reasons include lack of internet connection or exceptions
  /// from Appwrite services.
  Future<Either<Failure, User>> signInUser({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
  }) async {
    try {
      log(email);
      if (await _connectionChecker.hasConnection) {
        var user = await _appwrite.account!.create(
            userId: ID.unique(),
            email: email,
            password: password,
            name: "$firstName $lastName");
        await _appwrite.databases!.createDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.userCollectionId,
          documentId: user.$id,
          data: {
            "id": user.$id,
            "first_name": firstName,
            "last_name": lastName,
            "full_name": "$firstName $lastName",
            "email": email
          },
        );
        log(user.email.toString());
        return right(user);
      } else {
        return left(Failure("Check Your Internet Connection"));
      }
    } on AppwriteException catch (e) {
      return left(Failure(e.message!));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    }
  }

  /// Checks if the user is currently logged in and returns the session on success
  /// or a [Failure] with an error message on failure.
  ///
  /// Possible failure reasons include lack of internet connection or exceptions
  /// from Appwrite services.
  ///
  /// If the user is logged in, this function also fetches the user's name, email,
  /// and profile image from the 'user' collection and stores them in [userModel].
  ///
  Future<Either<Failure, Session>> checkSession() async {
    try {
      if (await _connectionChecker.hasConnection) {
        final Session session =
            await _appwrite.account!.getSession(sessionId: "current");
        await _loadSessionAndUser(session, createProfileIfMissing: true);
        log("${userModel.name} ${userModel.email} ${userModel.image}");
        return right(session);
      } else {
        return left(Failure("NETWORK_ERROR"));
      }
    } on AppwriteException catch (e) {
      log(e.message ?? '');
      if (isNetworkException(e)) {
        return left(Failure("NETWORK_ERROR"));
      }
      return left(Failure(e.message ?? "خطا در بررسی نشست"));
    } on ServerException catch (e) {
      log(e.message);
      return left(Failure(e.message));
    } catch (e) {
      if (isNetworkException(e)) {
        return left(Failure("NETWORK_ERROR"));
      }
      return left(Failure(e.toString()));
    }
  }
}
