// File: lib/services/epub_cache_manager.dart
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../models/book.dart';

class EpubCacheManager {
  // 1) Build full local path using originalFileName from Book
  // Optimized for Native Reader compatibility (temp storage is often more accessible for plugins)
  static Future<String> _buildPath(Book book) async {
    final fileName = book.originalFileName ?? '${book.id.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')}.epub';
    final dir = await getTemporaryDirectory();
    return '${dir.path}/epubs/$fileName';
  }

  // 2) Check if EPUB already cached
  static Future<bool> isEpubCached(Book book) async {
    try {
      final path = await _buildPath(book);
      final exists = await File(path).exists();
      if (exists) print("🔍 Cache Verified: Found existing entry for ${book.title}");
      return exists;
    } catch (e) {
      print('⚠️ Cache Probe Error: $e');
      return false;
    }
  }

  // 3) Ensure EPUB is cached, returning the local File
  static Future<File> ensureCached(Book book) async {
    print('🚀 STARTING SYNC: ${book.title}');
    final path = await _buildPath(book);
    File file = File(path);

    // If file exists, return it immediately
    if (await file.exists()) {
      print('✅ CACHE HIT: $path');
      return file;
    }

    // Ensure parent directory exists
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
      print('📁 Created Cache Directory: ${file.parent.path}');
    }

    // --- PHASE 1: ASSET RECOVERY ---
    if (book.originalFileName != null) {
      final assetPath = 'assets/epubs/${book.originalFileName}';
      try {
        print('📦 ATTEMPTING ASSET RECOVERY: $assetPath');
        final byteData = await rootBundle.load(assetPath);
        final bytes = byteData.buffer.asUint8List();
        await file.writeAsBytes(bytes, flush: true);
        print('💎 RECOVERY SUCCESS: Copied asset to local storage.');
        return file;
      } catch (e) {
        print('ℹ️ Asset Recovery Skipped: $e');
      }
    }

    // --- PHASE 2: CLOUD SYNC ---
    if (book.fileUrl == null || book.fileUrl!.isEmpty) {
      print('❌ SYNC ABORTED: No download source for ${book.title}');
      throw Exception('This book is currently being indexed by our library. Try again later!');
    }

    print('📡 INITIATING CLOUD DOWNLOAD: ${book.fileUrl}');
    try {
      final res = await http.get(Uri.parse(book.fileUrl!)).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        await file.writeAsBytes(res.bodyBytes, flush: true);
        print('✨ CLOUD SYNC COMPLETE: ${res.bodyBytes.length} bytes received.');
        return file;
      } else {
        print('❌ CLOUD SYNC FAILED: HTTP ${res.statusCode}');
        throw Exception('Cloud library is currently unresponsive (Error ${res.statusCode})');
      }
    } catch (e) {
      print('❌ SYSTEM ERROR: $e');
      throw Exception('Link to cloud library lost. Check your connection.');
    }
  }
}
