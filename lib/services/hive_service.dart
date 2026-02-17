import 'package:hive/hive.dart';
import '../models/reading_progress.dart';

class HiveService {
  static const String _progressBox = 'readingProgress';

  static Future<void> saveProgress(ReadingProgress progress) async {
    final box = Hive.box(_progressBox);
    await box.put(progress.bookId, progress.toJson());
  }

  static ReadingProgress? getProgress(String bookId) {
    final box = Hive.box(_progressBox);
    final data = box.get(bookId);
    if (data == null) return null;
    return ReadingProgress.fromJson(data);
  }

  static Future<void> clearAllProgress() async {
    final box = Hive.box(_progressBox);
    await box.clear();
  }
}
