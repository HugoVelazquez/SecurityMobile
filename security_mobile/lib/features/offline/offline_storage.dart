import 'package:hive_flutter/hive_flutter.dart';

class OfflineStorage {
  static Box? _box;

  static const String _boxName = 'offline_cache';

  static Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox(_boxName);
  }

  static Future<void> cacheData(String key, dynamic value) async {
    await _box?.put(key, value);
  }

  static dynamic getCachedData(String key) {
    return _box?.get(key);
  }

  static Future<void> removeCachedData(String key) async {
    await _box?.delete(key);
  }

  static Future<void> clearAll() async {
    await _box?.clear();
  }
}
