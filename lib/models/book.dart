// File: lib/models/book.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class Book {
  final String id;
  final String title;
  final String author;
  final String coverImageUrl;
  final String description;
  final String? originalFileName; // can be null in Firestore
  final String? fileUrl; // make nullable & check before download

  Book({
    required this.id,
    required this.title,
    required this.author,
    required this.coverImageUrl,
    required this.description,
    required this.originalFileName,
    required this.fileUrl,
  });

  factory Book.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    String authorName = '';
    if (data['author'] is List && (data['author'] as List).isNotEmpty) {
      final first = (data['author'] as List).first;
      if (first is Map && first['contributor'] != null) {
        authorName = first['contributor'] as String;
      }
    } else if (data['author'] is String) {
      authorName = data['author'] as String;
    }


    
    return Book(
      
      id: doc.id,
      title: data['title'] ?? '',
      author: authorName,
      coverImageUrl: data['coverImageUrl'] ?? 'https://via.placeholder.com/150',
      description: data['description'] ?? '',
      originalFileName: data['originalFileName'],
      fileUrl: data['fileUrl'], // may be null, handle when downloading
    );
  }

  Map<String, dynamic> toMap() {
    return {
      
      'title': title,
      'author': author,
      'coverImageUrl': coverImageUrl,
      'description': description,
      'originalFileName': originalFileName,
      'fileUrl': fileUrl,
    };
  }

  /// Helper for debugging / logging
  void debugLog() {
    print('----- BOOK -----');
    print('id: $id');
    print('title: $title');
    print('author: $author');
    print('coverImageUrl: $coverImageUrl');
    print('originalFileName: $originalFileName');
    print('fileUrl: $fileUrl');
  }
}

