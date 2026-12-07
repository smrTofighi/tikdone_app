import 'dart:async';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:tikdone_app/core/config/appwrite_config.dart';
import 'package:tikdone_app/core/config/storage_key.dart';
import 'package:tikdone_app/data/models/category_model.dart';
import 'package:tikdone_app/data/models/sync_operation_model.dart';
import 'package:tikdone_app/data/models/task_model.dart';
import 'package:tikdone_app/data/models/user_model.dart';
import 'package:tikdone_app/data/providers/appwrite_provider.dart';
import 'package:tikdone_app/data/services/connectivity_service.dart';
import 'package:tikdone_app/data/services/local_cache_service.dart';
import 'package:tikdone_app/data/services/offline_sync_service.dart';
import 'package:tikdone_app/data/services/storage_service.dart';
import 'package:tikdone_app/features/category/repository/category_repository.dart';
import 'package:tikdone_app/features/task/repository/task_repository.dart';

class FakeInternetConnectionChecker implements InternetConnectionChecker {
  bool connected;
  final _controller = StreamController<InternetConnectionStatus>.broadcast();

  FakeInternetConnectionChecker({this.connected = false});

  void setConnected(bool value) {
    connected = value;
    _controller.add(
      value
          ? InternetConnectionStatus.connected
          : InternetConnectionStatus.disconnected,
    );
  }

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

class RecordedDbCall {
  final String method;
  final String collectionId;
  final String documentId;
  final Map<String, dynamic>? data;

  RecordedDbCall(this.method, this.collectionId, this.documentId, [this.data]);
}

class FakeDatabases extends Databases {
  final List<RecordedDbCall> calls = [];
  bool failWithNetworkError = false;
  final List<models.Document> serverCategories = [];
  final List<models.Document> serverTasks = [];

  FakeDatabases() : super(Client());

  models.Document _doc(
    String collectionId,
    String id,
    Map<String, dynamic> data,
  ) {
    final now = DateTime.now().toIso8601String();
    return models.Document.fromMap({
      '\$id': id,
      '\$collectionId': collectionId,
      '\$databaseId': AppwriteConfig.databaseId,
      '\$createdAt': now,
      '\$updatedAt': now,
      'data': data,
    });
  }

  @override
  Future<models.Document> createDocument({
    required String databaseId,
    required String collectionId,
    required String documentId,
    required Map<dynamic, dynamic> data,
    List<String>? permissions,
    String? transactionId,
  }) async {
    if (failWithNetworkError) {
      throw AppwriteException('SocketException: Network is unreachable', 0);
    }
    final map = Map<String, dynamic>.from(data);
    calls.add(RecordedDbCall('createDocument', collectionId, documentId, map));
    final doc = _doc(collectionId, documentId, map);
    if (collectionId == AppwriteConfig.categoryCollectionId) {
      serverCategories.add(doc);
    } else if (collectionId == AppwriteConfig.taskCollectionId) {
      serverTasks.add(doc);
    }
    return doc;
  }

  @override
  Future<models.Document> updateDocument({
    required String databaseId,
    required String collectionId,
    required String documentId,
    Map<dynamic, dynamic>? data,
    List<String>? permissions,
    String? transactionId,
  }) async {
    if (failWithNetworkError) {
      throw AppwriteException('SocketException: Network is unreachable', 0);
    }
    final map = data != null ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    calls.add(RecordedDbCall('updateDocument', collectionId, documentId, map));
    return _doc(collectionId, documentId, map);
  }

  @override
  Future deleteDocument({
    required String databaseId,
    required String collectionId,
    required String documentId,
    String? transactionId,
  }) async {
    if (failWithNetworkError) {
      throw AppwriteException('SocketException: Network is unreachable', 0);
    }
    calls.add(RecordedDbCall('deleteDocument', collectionId, documentId));
    serverCategories.removeWhere((d) => d.$id == documentId);
    serverTasks.removeWhere((d) => d.$id == documentId);
    return null;
  }

  @override
  Future<models.DocumentList> listDocuments({
    required String databaseId,
    required String collectionId,
    List<String>? queries,
    String? transactionId,
    bool? total,
    int? ttl,
  }) async {
    if (failWithNetworkError) {
      throw AppwriteException('SocketException: Network is unreachable', 0);
    }
    calls.add(RecordedDbCall('listDocuments', collectionId, ''));
    final docs = collectionId == AppwriteConfig.categoryCollectionId
        ? serverCategories
        : serverTasks;
    return models.DocumentList(total: docs.length, documents: docs);
  }
}

class FakeAppwriteProvider extends AppwriteProvider {
  FakeAppwriteProvider(FakeDatabases fakeDatabases) {
    databases = fakeDatabases;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late StorageService storageService;
  late LocalCacheService localCache;
  late FakeInternetConnectionChecker fakeChecker;
  late FakeDatabases fakeDatabases;
  late FakeAppwriteProvider fakeAppwrite;
  late OfflineSyncService syncService;

  setUpAll(() async {
    tempDir = Directory.systemTemp.createTempSync('tikdone_getstorage_test_');
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getApplicationDocumentsDirectory' ||
          call.method == 'getTemporaryDirectory') {
        return tempDir.path;
      }
      return tempDir.path;
    });
    await GetStorage.init();
  });

  tearDownAll(() {
    try {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    } catch (_) {}
  });

  setUp(() async {
    await GetStorage().erase();
    storageService = StorageService();
    await storageService.writeValue(StorageKey.userId, 'user_1');
    localCache = LocalCacheService(storageService: storageService);
    fakeChecker = FakeInternetConnectionChecker(connected: false);
    fakeDatabases = FakeDatabases();
    fakeAppwrite = FakeAppwriteProvider(fakeDatabases);
    syncService = OfflineSyncService(
      appwriteProvider: fakeAppwrite,
      connectionChecker: fakeChecker,
      localCacheService: localCache,
      storageService: storageService,
    );
  });

  tearDown(() {
    fakeChecker.dispose();
  });

  test('LocalCacheService caches user, categories, tasks and computes counts',
      () async {
    expect(localCache.hasAnyCachedData(), isFalse);

    await localCache.saveUser(
      UserModel(name: 'علی رضایی', email: 'ali@test.com'),
    );
    await localCache.saveCategories([
      CategoryModel(
        id: 'cat_1',
        userId: 'user_1',
        title: 'کارها',
        theme: 'solid_#00B4D8',
        icon: 58272,
      ),
    ]);
    await localCache.saveAllTasks([
      TaskModel(
        id: 'task_1',
        categoryId: 'cat_1',
        userId: 'user_1',
        title: 'اول',
        completed: true,
      ),
      TaskModel(
        id: 'task_2',
        categoryId: 'cat_1',
        userId: 'user_1',
        title: 'دوم',
        completed: false,
      ),
    ]);

    expect(localCache.hasAnyCachedData(), isTrue);
    expect(localCache.getCachedUser()?.name, 'علی رضایی');

    final cachedCats = localCache.getCachedCategories();
    expect(cachedCats.length, 1);
    expect(cachedCats.first.totalTodos, 2);
    expect(cachedCats.first.completedTodos, 1);

    await localCache.clearAllCache();
    expect(localCache.hasAnyCachedData(), isFalse);
  });

  test('Offline mutations are cached in GetStorage and coalesced in queue',
      () async {
    final catRepo = CategoryRepository(
      appwriteProvider: fakeAppwrite,
      connectionChecker: fakeChecker,
      localCacheService: localCache,
      syncService: syncService,
    );
    final taskRepo = TaskRepository(
      appwriteProvider: fakeAppwrite,
      connectionChecker: fakeChecker,
      storageService: storageService,
      localCacheService: localCache,
      syncService: syncService,
    );

    // ساخت دسته و تسک در حالت آفلاین
    final addCatRes = await catRepo.addCategory(
      userId: 'user_1',
      title: 'خرید',
      icon: 58272,
      theme: 'solid_#00B4D8',
      pinToTop: false,
    );
    expect(addCatRes.isRight(), isTrue);
    final catId = addCatRes.getOrElse((_) => throw '').$id;

    final addTaskRes = await taskRepo.createTask(
      title: 'شیر',
      description: 'کم چرب',
      categoryId: catId,
      priority: 1,
      dueDate: DateTime.now(),
    );
    expect(addTaskRes.isRight(), isTrue);
    final taskId = addTaskRes.getOrElse((_) => throw '').$id;

    // ویرایش و تغییر وضعیت تسک در حالت آفلاین
    await taskRepo.updateTask(
      id: taskId,
      title: 'شیر تازه',
      description: '۲ عدد',
      priority: 2,
      dueDate: DateTime.now(),
    );
    await taskRepo.updateCompleted(id: taskId, completed: true);

    // بررسی ذخیره در کش GetStorage
    final cachedTasks = localCache.getCachedTasks();
    expect(cachedTasks.length, 1);
    expect(cachedTasks.first.title, 'شیر تازه');
    expect(cachedTasks.first.completed, isTrue);

    // هر دو عملیات ویرایش و تیک روی تسکِ آفلاین باید داخل createTask ادغام شده باشند
    final ops = localCache.getPendingOperations();
    expect(ops.length, 2);
    expect(ops[0].type, SyncOperationType.createCategory);
    expect(ops[1].type, SyncOperationType.createTask);
    expect(ops[1].payload['title'], 'شیر تازه');
    expect(ops[1].payload['completed'], isTrue);

    // با وصل شدن اینترنت، صف به ترتیب به سرور ارسال می‌شود
    fakeChecker.setConnected(true);
    final synced = await syncService.syncPendingOperations(refreshUI: false);
    expect(synced, 2);
    expect(localCache.getPendingOperations(), isEmpty);
    expect(fakeDatabases.calls.map((c) => c.method).toList(), [
      'createDocument',
      'createDocument',
    ]);
  });

  test('Offline queue persists across app restart and syncs on reopen',
      () async {
    final taskRepo = TaskRepository(
      appwriteProvider: fakeAppwrite,
      connectionChecker: fakeChecker,
      storageService: storageService,
      localCacheService: localCache,
      syncService: syncService,
    );

    // ذخیره یک تسک از قبل در کش
    await localCache.saveAllTasks([
      TaskModel(
        id: 'existing_task',
        categoryId: 'cat_1',
        userId: 'user_1',
        title: 'کار قبلی',
        completed: false,
      ),
    ]);

    // تغییر وضعیت و حذف در حالت آفلاین قبل از بستن اپ
    final createdRes = await taskRepo.createTask(
      title: 'تسک آفلاین',
      description: '',
      categoryId: 'cat_1',
      priority: 0,
      dueDate: DateTime.now(),
    );
    final createdId = createdRes.getOrElse((_) => throw '').$id;
    await taskRepo.updateCompleted(id: 'existing_task', completed: true);
    await taskRepo.deleteTask(id: createdId); // تسک آفلاین حذف شد پس نباید درخواست ایجاد برود

    expect(localCache.getPendingOperations().length, 1);
    expect(
      localCache.getPendingOperations().first.type,
      SyncOperationType.updateTaskCompleted,
    );

    // شبیه‌سازی بسته شدن و باز شدن دوباره اپ با اینستنس‌های جدید و اینترنت وصل
    final restartedChecker = FakeInternetConnectionChecker(connected: true);
    final restartedStorage = StorageService();
    final restartedCache = LocalCacheService(storageService: restartedStorage);
    final restartedDb = FakeDatabases();
    final restartedSync = OfflineSyncService(
      appwriteProvider: FakeAppwriteProvider(restartedDb),
      connectionChecker: restartedChecker,
      localCacheService: restartedCache,
      storageService: restartedStorage,
    );

    final synced = await restartedSync.syncPendingOperations(refreshUI: false);
    expect(synced, 1);
    expect(restartedCache.getPendingOperations(), isEmpty);
    expect(restartedDb.calls.length, 1);
    expect(restartedDb.calls.first.method, 'updateDocument');
    expect(restartedDb.calls.first.documentId, 'existing_task');
    expect(restartedDb.calls.first.data?['completed'], isTrue);

    restartedChecker.dispose();
  });

  test('ConnectivityService automatically triggers sync when reconnecting',
      () async {
    final taskRepo = TaskRepository(
      appwriteProvider: fakeAppwrite,
      connectionChecker: fakeChecker,
      storageService: storageService,
      localCacheService: localCache,
      syncService: syncService,
    );

    await taskRepo.createTask(
      title: 'ارسال خودکار',
      description: '',
      categoryId: 'cat_1',
      priority: 0,
    );
    expect(localCache.getPendingOperations().length, 1);

    final connectivityService = ConnectivityService(
      connectionChecker: fakeChecker,
      onReconnect: () => syncService.syncPendingOperations(refreshUI: false),
    );
    await connectivityService.init();
    expect(connectivityService.isOnline.value, isFalse);

    // وصل شدن ناگهانی اینترنت در حین باز بودن اپ
    fakeChecker.setConnected(true);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(connectivityService.isOnline.value, isTrue);
    expect(localCache.getPendingOperations(), isEmpty);
    expect(fakeDatabases.calls.length, 1);
    expect(fakeDatabases.calls.first.method, 'createDocument');

    connectivityService.dispose();
  });
}
