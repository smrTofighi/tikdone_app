import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as appwrite_models;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:tikdone_app/core/config/appwrite_config.dart';
import 'package:tikdone_app/core/config/storage_key.dart';
import 'package:tikdone_app/core/errors/network_error_helper.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/data/models/sync_operation_model.dart';
import 'package:tikdone_app/data/models/user_model.dart';
import 'package:tikdone_app/data/providers/appwrite_provider.dart';
import 'package:tikdone_app/data/services/local_cache_service.dart';
import 'package:tikdone_app/data/services/storage_service.dart';
import 'package:tikdone_app/features/analytics/view_model/analytics_view_model.dart';
import 'package:tikdone_app/features/auth/view_model/auth_view_model.dart';
import 'package:tikdone_app/features/category/view-model/categories_view_model.dart';
import 'package:tikdone_app/features/category/view-model/category_workspace_view_model.dart';
import 'package:tikdone_app/features/home/view_model/home_view_model.dart';

/// Synchronizes queued offline mutations to Appwrite once internet connectivity returns.
class OfflineSyncService {
  final AppwriteProvider _appwrite;
  final InternetConnectionChecker _connectionChecker;
  final LocalCacheService _localCache;
  final StorageService _storageService;

  OfflineSyncService({
    AppwriteProvider? appwriteProvider,
    InternetConnectionChecker? connectionChecker,
    LocalCacheService? localCacheService,
    StorageService? storageService,
  })  : _appwrite = appwriteProvider ?? locator<AppwriteProvider>(),
        _connectionChecker =
            connectionChecker ?? locator<InternetConnectionChecker>(),
        _localCache = localCacheService ?? locator<LocalCacheService>(),
        _storageService = storageService ?? locator<StorageService>() {
    refreshPendingCount();
  }

  final RxBool isSyncing = false.obs;
  final RxInt pendingCount = 0.obs;

  Completer<void>? _activeSyncCompleter;

  void refreshPendingCount() {
    pendingCount.value = _localCache.getPendingOperations().length;
  }

  /// Enqueues an offline mutation and updates the reactive pending counter.
  Future<void> enqueue(SyncOperationModel operation) async {
    await _localCache.enqueueOperation(operation);
    refreshPendingCount();
  }

  /// Waits if a sync cycle is currently running, without starting a new one.
  Future<void> waitForSyncIfRunning() async {
    if (_activeSyncCompleter != null && !_activeSyncCompleter!.isCompleted) {
      await _activeSyncCompleter!.future;
    }
  }

  /// Flushes all pending offline operations to Appwrite in chronological order.
  Future<int> syncPendingOperations({bool refreshUI = true}) async {
    if (_activeSyncCompleter != null && !_activeSyncCompleter!.isCompleted) {
      await _activeSyncCompleter!.future;
      return 0;
    }

    final initialOps = _localCache.getPendingOperations();
    pendingCount.value = initialOps.length;
    if (initialOps.isEmpty) return 0;

    final String userId =
        (_storageService.getValue(StorageKey.userId) as String?) ?? '';
    if (userId.isEmpty) return 0;

    if (!await _connectionChecker.hasConnection) {
      return 0;
    }

    _activeSyncCompleter = Completer<void>();
    isSyncing.value = true;
    int syncedCount = 0;

    try {
      final ops = _localCache.getPendingOperations();
      for (final op in ops) {
        if (!await _connectionChecker.hasConnection) {
          break;
        }

        try {
          await _executeOperation(op, userId);
          await _localCache.removePendingOperationById(op.opId);
          refreshPendingCount();
          syncedCount++;
        } on AppwriteException catch (e) {
          if (isNetworkException(e)) {
            break;
          }
          if (e.code == 401) {
            // نشست منقضی شده؛ صف نگه داشته می‌شود
            break;
          }
          if (e.code == 409 || e.code == 404 || e.code == 400) {
            // عملیات تکراری یا آیتم حذف‌شده در سرور
            await _localCache.removePendingOperationById(op.opId);
            refreshPendingCount();
            syncedCount++;
          } else {
            log('OfflineSync Appwrite error (${e.code}): ${e.message}');
            break;
          }
        } catch (e) {
          if (isNetworkException(e)) {
            break;
          }
          log('OfflineSync unexpected error: $e');
          break;
        }
      }

      if (syncedCount > 0 && refreshUI) {
        _refreshActiveViewModels();
        _notifySyncComplete(syncedCount);
      }

      return syncedCount;
    } finally {
      isSyncing.value = false;
      if (_activeSyncCompleter != null && !_activeSyncCompleter!.isCompleted) {
        _activeSyncCompleter!.complete();
      }
      _activeSyncCompleter = null;
    }
  }

  Future<void> _executeOperation(SyncOperationModel op, String userId) async {
    final databases = _appwrite.databases!;

    switch (op.type) {
      case SyncOperationType.createCategory:
        await databases.createDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.categoryCollectionId,
          documentId: op.entityId,
          data: {
            'userId': op.payload['userId'] ?? userId,
            'title': op.payload['title'] ?? '',
            'icon': op.payload['icon'] ?? 58272,
            'theme': op.payload['theme'] ?? 'solid_#00B4D8',
            'id': op.entityId,
            'pinToTop': op.payload['pinToTop'] ?? false,
          },
        );
        break;

      case SyncOperationType.updateCategory:
        await databases.updateDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.categoryCollectionId,
          documentId: op.entityId,
          data: {
            'title': op.payload['title'] ?? '',
            'icon': op.payload['icon'] ?? 58272,
            'theme': op.payload['theme'] ?? 'solid_#00B4D8',
            'pinToTop': op.payload['pinToTop'] ?? false,
          },
        );
        break;

      case SyncOperationType.updateCategoryPin:
        await databases.updateDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.categoryCollectionId,
          documentId: op.entityId,
          data: {
            'pinToTop': op.payload['pinToTop'] ?? false,
          },
        );
        break;

      case SyncOperationType.deleteCategory:
        try {
          await databases.deleteDocument(
            databaseId: AppwriteConfig.databaseId,
            collectionId: AppwriteConfig.categoryCollectionId,
            documentId: op.entityId,
          );
        } on AppwriteException catch (e) {
          if (e.code != 404) rethrow;
        }
        final todosResponse = await databases.listDocuments(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.taskCollectionId,
          queries: [
            Query.equal('categoryId', op.entityId),
            Query.limit(500),
          ],
        );
        for (final todo in todosResponse.documents) {
          try {
            await databases.deleteDocument(
              databaseId: AppwriteConfig.databaseId,
              collectionId: AppwriteConfig.taskCollectionId,
              documentId: todo.$id,
            );
          } on AppwriteException catch (e) {
            if (e.code != 404) rethrow;
          }
        }
        break;

      case SyncOperationType.createTask:
        await databases.createDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.taskCollectionId,
          documentId: op.entityId,
          data: {
            'userId': op.payload['userId'] ?? userId,
            'categoryId': op.payload['categoryId'] ?? '',
            'id': op.entityId,
            'title': op.payload['title'] ?? '',
            'description': op.payload['description'] ?? '',
            'completed': op.payload['completed'] ?? false,
            'priority': op.payload['priority'] ?? 0,
            'dueDate': op.payload['dueDate'],
            'remindAt': op.payload['remindAt'],
          },
        );
        break;

      case SyncOperationType.updateTask:
        await databases.updateDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.taskCollectionId,
          documentId: op.entityId,
          data: {
            'title': op.payload['title'] ?? '',
            'description': op.payload['description'] ?? '',
            'priority': op.payload['priority'] ?? 0,
            'dueDate': op.payload['dueDate'],
            'remindAt': op.payload['remindAt'],
          },
        );
        break;

      case SyncOperationType.updateTaskCompleted:
        await databases.updateDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.taskCollectionId,
          documentId: op.entityId,
          data: {
            'completed': op.payload['completed'] ?? false,
          },
        );
        break;

      case SyncOperationType.deleteTask:
        await databases.deleteDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.taskCollectionId,
          documentId: op.entityId,
        );
        break;

      case SyncOperationType.updateProfile:
        await _syncProfileOperation(op, userId);
        break;
    }
  }

  Future<void> _syncProfileOperation(
      SyncOperationModel op, String userId) async {
    final String name = (op.payload['name'] as String? ?? '').trim();
    final String email = op.payload['email'] as String? ?? '';
    String? finalImageUrl = op.payload['currentImageUrl'] as String?;
    final String? localImagePath = op.payload['localImagePath'] as String?;

    if (localImagePath != null && localImagePath.isNotEmpty) {
      final file = File(localImagePath);
      if (await file.exists()) {
        final appwrite_models.File uploadedFile =
            await _appwrite.storage!.createFile(
          bucketId: AppwriteConfig.profileImageBucketId,
          fileId: ID.unique(),
          file: InputFile.fromPath(path: file.path),
        );
        finalImageUrl =
            '${AppwriteConfig.endpoint}/storage/buckets/${AppwriteConfig.profileImageBucketId}/files/${uploadedFile.$id}/view?project=${AppwriteConfig.projectId}';
      }
    }

    final appwrite_models.User updatedAccount =
        await _appwrite.account!.updateName(name: name);

    final List<String> nameParts =
        name.isEmpty ? ['کاربر'] : name.split(RegExp(r'\s+'));
    final String firstName = nameParts.first;
    final String lastName =
        nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

    final Map<String, dynamic> docData = {
      'full_name': name,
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
            'full_name': name,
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
    if (Get.isRegistered<AuthViewModel>()) {
      Get.find<AuthViewModel>().updateCurrentUser(updatedUser);
    }
  }

  void _refreshActiveViewModels() {
    if (Get.isRegistered<CategoriesViewModel>() &&
        !Get.isPrepared<CategoriesViewModel>()) {
      Get.find<CategoriesViewModel>().fetchCategories();
    }
    if (Get.isRegistered<HomeViewModel>() &&
        !Get.isPrepared<HomeViewModel>()) {
      Get.find<HomeViewModel>().fetchTodayTasks();
    }
    if (Get.isRegistered<AnalyticsViewModel>() &&
        !Get.isPrepared<AnalyticsViewModel>()) {
      Get.find<AnalyticsViewModel>().fetchAnalyticsData();
    }
    if (Get.isRegistered<CategoryWorkspaceViewModel>() &&
        !Get.isPrepared<CategoryWorkspaceViewModel>()) {
      Get.find<CategoryWorkspaceViewModel>().fetchCategoryTasks();
    }
  }

  void _notifySyncComplete(int count) {
    final ctx = Get.context;
    if (ctx != null && ctx.mounted && Overlay.maybeOf(ctx) != null) {
      Get.snackbar(
        'همگام‌سازی انجام شد',
        'تغییرات آفلاین شما با سرور همگام‌سازی شد.',
        backgroundColor: Colors.green.withValues(alpha: 0.9),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      );
    }
  }
}
