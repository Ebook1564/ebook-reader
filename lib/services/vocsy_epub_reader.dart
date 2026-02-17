// services/vocsy_epub_reader.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:vocsy_epub_viewer/epub_viewer.dart';

Future<void> openEpubFromFilePath(
  BuildContext context, {
  required String filePath,
  required String bookId,
  String? fileUrl, // Now accepting fileUrl to "embed" it into the reader state
}) async {
  print('🚀 [Service] Preparing to open EPUB with FileURL embedding');
  
  try {
    final file = File(filePath);
    
    // 1. Prepare raw absolute path with /data/data/ transformation as requested
    String absolutePath = file.absolute.path;
    if (absolutePath.contains('/data/user/0/')) {
      absolutePath = absolutePath.replaceFirst('/data/user/0/', '/data/data/');
    }
    
    print('✅ [Service] Finalized Path: $absolutePath');
    
    // 2. Use fileUrl as identifier if available, otherwise sanitize bookId
    // This "embeds" the link into the reader's native state for better tracking
    final identifier = (fileUrl != null && fileUrl.isNotEmpty) 
        ? fileUrl 
        : bookId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');

    print('🔗 [Service] Embedded Identifier: $identifier');

    // 3. Configure the reader UI settings
    VocsyEpub.setConfig(
      themeColor: Theme.of(context).primaryColor,
      identifier: identifier,
      scrollDirection: EpubScrollDirection.ALLDIRECTIONS,
      allowSharing: true,
      enableTts: true,
      nightMode: false,
    );

    // 4. OPEN 
    // We call Vocsy.open with the absolute /data/data/ path 
    print('� [Service] Invoking Vocsy.open: $absolutePath');
    VocsyEpub.open(absolutePath);
    
  } catch (e) {
    print('💥 [Service] Fatal Reader Error: $e');
    throw e;
  }
}
