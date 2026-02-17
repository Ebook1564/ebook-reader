import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:vocsy_epub_viewer/epub_viewer.dart';

class BookInfo {
  final String title;
  final String author;
  final String assetPath;
  final String coverUrl;
  final Color accentColor;

  BookInfo({
    required this.title,
    required this.author,
    required this.assetPath,
    required this.coverUrl,
    required this.accentColor,
  });
}

class EpubTestPage extends StatefulWidget {
  const EpubTestPage({super.key});

  @override
  State<EpubTestPage> createState() => _EpubTestPageState();
}

class _EpubTestPageState extends State<EpubTestPage> with SingleTickerProviderStateMixin {
  bool _isLoading = false;
  late PageController _pageController;
  int _currentPage = 0;
  late AnimationController _pulseController;

  final List<BookInfo> _books = [
    BookInfo(
      title: 'The Art of Reading',
      author: 'A. Saxena',
      assetPath: 'assets/epubs/pg77017-images.epub',
      coverUrl: 'https://images.unsplash.com/photo-1544947950-fa07a98d237f?q=80&w=1000&auto=format&fit=crop',
      accentColor: const Color(0xFFE94560),
    ),
    BookInfo(
      title: 'Common Sense',
      author: 'Thomas Paine',
      assetPath: 'assets/epubs/pg76960.epub',
      coverUrl: 'https://images.unsplash.com/photo-1543004218-ee141104638e?q=80&w=1000&auto=format&fit=crop',
      accentColor: const Color(0xFF0F3460),
    ),
    BookInfo(
      title: 'Vintage Tales',
      author: 'Classic Authors',
      assetPath: 'assets/epubs/pg77007-images.epub',
      coverUrl: 'https://images.unsplash.com/photo-1512820790803-83ca734da794?q=80&w=1000&auto=format&fit=crop',
      accentColor: const Color(0xFF533483),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.75, initialPage: 0);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  /// THE FIX: Robustly prepare the EPUB file and ensure it's readable by native code
  Future<String> _prepareEpub(String assetPath) async {
    final name = assetPath.split('/').last;
    // Using Temporary Directory is often more reliable for native bridge access
    final directory = await getTemporaryDirectory();
    final path = '${directory.path}/$name';
    final file = File(path);

    if (await file.exists()) {
      // Clear old file to avoid corruption/cache issues
      await file.delete();
    }

    final byteData = await rootBundle.load(assetPath);
    await file.writeAsBytes(
      byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes),
      flush: true,
    );
    
    return file.path;
  }

  void _openBook(BookInfo book) async {
    if (_isLoading) return;
    
    setState(() => _isLoading = true);

    try {
      // 1. Prepare File
      final String filePath = await _prepareEpub(book.assetPath);
      
      // 2. Generate a very simple, sanitized ID (avoids null URI issues in native)
      final String id = book.assetPath.split('/').last.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');

      // 3. Set Config with a small delay to ensure native sync
      VocsyEpub.setConfig(
        themeColor: book.accentColor,
        identifier: id,
        scrollDirection: EpubScrollDirection.ALLDIRECTIONS,
        allowSharing: true,
        enableTts: true,
        nightMode: false,
      );

      // Wait 100ms for the native config to lock in (fixes some race conditions)
      await Future.delayed(const Duration(milliseconds: 200));

      // 4. Double check file and invoke
      if (await File(filePath).exists()) {
        VocsyEpub.open(filePath);
      } else {
        throw Exception('File synchronization failed. Please try again.');
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF16213E),
            title: const Text('Access Denied', style: TextStyle(color: Colors.white)),
            content: Text(
              'The library encountered a temporal anomaly: ${e.toString()}',
              style: const TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('RETRY', style: TextStyle(color: Color(0xFFE94560))),
              )
            ],
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeBook = _books[_currentPage];

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      body: Stack(
        children: [
          // Background Aesthetic
          AnimatedContainer(
            duration: const Duration(seconds: 1),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  activeBook.accentColor.withOpacity(0.3),
                  const Color(0xFF1A1A2E),
                ],
              ),
            ),
          ),
          
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                const SizedBox(height: 20),
                _buildBookGallery(),
                _buildBookInfo(activeBook),
                const Spacer(),
                _buildActionButton(activeBook),
              ],
            ),
          ),
          
          if (_isLoading) _buildLoadingOverlay(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.blur_on, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          const Text(
            'FOR YOU',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 18,
              letterSpacing: 4,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildBookGallery() {
    return SizedBox(
      height: 480,
      child: PageView.builder(
        controller: _pageController,
        onPageChanged: (index) => setState(() => _currentPage = index),
        itemCount: _books.length,
        itemBuilder: (context, index) {
          final book = _books[index];
          bool isActive = index == _currentPage;
          
          return AnimatedBuilder(
            animation: _pageController,
            builder: (context, child) {
              double value = 1.0;
              if (_pageController.position.hasContentDimensions) {
                value = _pageController.page! - index;
                value = (1 - (value.abs() * 0.3)).clamp(0.0, 1.0);
              }
              return Center(
                child: SizedBox(
                  height: Curves.easeOut.transform(value) * 450,
                  width: Curves.easeOut.transform(value) * 320,
                  child: child,
                ),
              );
            },
            child: GestureDetector(
              onTap: () => _openBook(book),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: book.accentColor.withOpacity(isActive ? 0.4 : 0.1),
                      blurRadius: 30,
                      spreadRadius: 5,
                      offset: const Offset(0, 15),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.network(
                    book.coverUrl,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBookInfo(BookInfo book) {
    return Column(
      children: [
        const SizedBox(height: 10),
        Text(
          book.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 32,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          book.author,
          style: TextStyle(
            color: book.accentColor,
            fontSize: 18,
            fontWeight: FontWeight.w300,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(BookInfo book) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: FadeTransition(
        opacity: _pulseController,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(40),
            boxShadow: [
              BoxShadow(
                color: book.accentColor.withOpacity(0.5),
                blurRadius: 20,
              )
            ],
          ),
          child: ElevatedButton(
            onPressed: () => _openBook(book),
            style: ElevatedButton.styleFrom(
              backgroundColor: book.accentColor,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 70),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
              elevation: 0,
            ),
            child: const Text(
              'REVEAL STORY',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.85),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(
              color: Color(0xFFE94560),
              strokeWidth: 6,
            ),
            const SizedBox(height: 30),
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [Color(0xFFE94560), Color(0xFF533483)],
              ).createShader(bounds),
              child: const Text(
                'SYNCING CRYSTALS...',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
