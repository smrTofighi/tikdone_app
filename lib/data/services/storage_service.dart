import 'package:get_storage/get_storage.dart';

class StorageService {
  final box = GetStorage();

  dynamic getValue(String key) {
    return box.read(key);
  }

  void setValue(String key, dynamic data) {
    box.write(key, data);
  }

  Future<void> writeValue(String key, dynamic data) {
    return box.write(key, data);
  }

  Future<void> removeValue(String key) {
    return box.remove(key);
  }

  bool hasKey(String key) {
    return box.hasData(key);
  }
}

