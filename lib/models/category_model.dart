import 'package:cloud_firestore/cloud_firestore.dart';

class Category {
  final String id;
  final String name;
  final String epuburl;
  final String title;
  final String author;
 


  Category({required this.id, required this.name, required this.title,required this.epuburl, required this.author});

  factory Category.fromDoc(DocumentSnapshot doc) {
    final data = doc.data();
    if (data == null || data is! Map<String, dynamic>) {
      return Category(
        id: doc.id,
        name: doc.id,
        title: doc.id,
        epuburl: doc.id,
        author: doc.id,

      );
    }
    return Category(
      id: doc.id,
      name: (data as Map<String, dynamic>)['name'] ?? doc.id,
      title: (data as Map<String, dynamic>)['title'] ?? doc.id,
      epuburl: (data as Map<String, dynamic>)['originalFileName'] ?? doc.id,
      author: (data as Map<String,dynamic>)['author'] ?? doc.id,

    
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'epub_URL': epuburl,
      'title': title,
      'author': author,

    };
  }
}
