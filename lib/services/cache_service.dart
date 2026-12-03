import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';

class CacheService {
  static const String CACHE_BOX_NAME = 'tapsagoi_cache_v1';
  static const List<String> CACHE_KEYS = [
    'players_data',
    'officials_data',
    'fixtures_data',
    'standings_data',
    'chat_data',
  ];

  static Future<void> init() async {
    // initFlutter works on every platform, including web (uses IndexedDB there)
    await Hive.initFlutter();
    await Hive.openBox(CACHE_BOX_NAME);
  }

  static Future<void> cacheData(String key, dynamic data) async {
    final box = Hive.box(CACHE_BOX_NAME);
    await box.put(key, {
      'data': data,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }

  static Future<dynamic> getCachedData(String key) async {
    final box = Hive.box(CACHE_BOX_NAME);
    final cached = box.get(key);
    if (cached != null) {
      // Check if cache is older than 1 hour
      final timestamp = cached['timestamp'] as int;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - timestamp < 3600000) { // 1 hour
        return cached['data'];
      }
    }
    return null;
  }

  static Future<void> clearCache() async {
    final box = Hive.box(CACHE_BOX_NAME);
    await box.clear();
  }

  static Future<void> preloadEssentialData() async {
    // Cache initial app data
    for (final key in CACHE_KEYS) {
      final box = Hive.box(CACHE_BOX_NAME);
      if (!box.containsKey(key)) {
        await cacheData(key, {});
      }
    }
  }
}