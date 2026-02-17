import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:vocsy_epub_viewer/epub_viewer.dart';
import './screens/epub_test_page.dart';
import 'dart:convert';

import 'screens/home.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  await Hive.initFlutter();
  await Hive.openBox('readingProgress');  // Open Hive box for reading progress

  runApp(const EBookApp());
}

class EBookApp extends StatelessWidget {
  const EBookApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'eBook App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
        fontFamily: 'Poppins',
      ),
      home: const HomePage(),
      // home: const EpubTestPage()
    );
  }
}
