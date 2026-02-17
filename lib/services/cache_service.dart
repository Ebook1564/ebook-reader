import 'dart:io';
import '../models/book.dart';
import '../models/reading_progress.dart';
import 'hive_service.dart';
import 'epub_cache_manager.dart';

class CacheService {
  // Check if book is fully cached (file + progress)
  static Future<bool> isBookFullyCached(Book book) async {
    final epubCached = await EpubCacheManager.isEpubCached(book);
    final progress = HiveService.getProgress(book.id);
    return epubCached && progress != null;
  }

  // Ensure book is cached and get local file
  static Future<File> getCachedEpub(Book book) async {
    return await EpubCacheManager.ensureCached(book);
  }

  // Get cached progress for book
  static ReadingProgress? getBookProgress(Book book) {
    return HiveService.getProgress(book.id);
  }

  // Save reading progress
  static Future<void> saveBookProgress(ReadingProgress progress) async {
    await HiveService.saveProgress(progress);
  }

  // Clear all cache
  static Future<void> clearAllCache() async {
    await HiveService.clearAllProgress();
    // await EpubCacheManager.clearAllEpubCache();
  }
}
