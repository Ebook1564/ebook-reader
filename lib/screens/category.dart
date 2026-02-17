// FILE: lib/screens/category.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vocsy_epub_viewer/epub_viewer.dart';
import 'package:ebook_new_app/models/book.dart';
import 'package:ebook_new_app/models/category_model.dart';
import 'package:ebook_new_app/services/cache_service.dart';
import 'package:ebook_new_app/services/vocsy_epub_reader.dart';
import './library.dart';
import './home.dart';
import './searchPage.dart';
import './profile.dart';

class Category_Screen extends StatefulWidget {
  const Category_Screen({Key? key}) : super(key: key);

  @override
  State<Category_Screen> createState() => _HomePageState();
}

class _HomePageState extends State<Category_Screen> {
  int _selectedCategoryIndex = 0;
  int _selectedNavIndex = 0;
  String? _selectedCategory;

  // ----- Firebase categories state -----
  List<Category> _categories = [];
  bool _loadingCategories = true;
  String? _categoryError;
  String? _syncingBookId; // Track which book is currently syncing

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    debugLogBooks();
  }

  Future<void> debugLogBooks() async {
    final snap = await FirebaseFirestore.instance
        .collection('books') // use your real collection name
        .limit(5)
        .get();

    final books = snap.docs.map((doc) => Book.fromDoc(doc)).toList();

    for (final book in books) {
      book.debugLog(); // will print all important fields
    }
  }

  void _fetchCategories() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('categories')
          .get();
      print('Fetched docs: ${snapshot.docs.length}');
      for (var doc in snapshot.docs) {
        print('Doc ID: ${doc.id}, Data: ${doc.data()}');
      }
      setState(() {
        _categories = snapshot.docs
            .map((doc) => Category.fromDoc(doc))
            .toList();
        _loadingCategories = false;
        // Set first category as default if available
        if (_categories.isNotEmpty) {
          _selectedCategory = _categories[0].id;
          _selectedCategoryIndex = 1; // Index 1 because 0 is "All"
        }
      });
    } catch (e) {
      print('Firestore fetch error: $e');
      setState(() {
        _categoryError = e.toString();
        _loadingCategories = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // App Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hello, Reader! 👋',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[800],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'What would you like to read today?',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                        CircleAvatar(
                          radius: 25,
                          backgroundColor: Colors.deepPurple[100],
                          child: const Icon(
                            Icons.person,
                            color: Colors.deepPurple,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Search Bar
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            spreadRadius: 1,
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: 'Search books, authors...',
                          prefixIcon: const Icon(
                            Icons.search,
                            color: Colors.grey,
                          ),
                          suffixIcon: Container(
                            margin: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.deepPurple,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.tune, color: Colors.white),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Categories
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    Text(
                      'Categories',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      height: 50,
                      child: _loadingCategories
                          ? const Center(child: CircularProgressIndicator())
                          : (_categoryError != null
                                ? Center(
                                    child: Text(
                                      'Error loading categories: $_categoryError',
                                      style: TextStyle(color: Colors.red[700]),
                                    ),
                                  )
                                : ListView(
                                    scrollDirection: Axis.horizontal,
                                    children: [
                                      _buildCategoryChip('All', 0),
                                      ..._categories.asMap().entries.map(
                                        (entry) => _buildCategoryChip(
                                          entry.value.title,
                                          entry.key + 1,
                                        ),
                                      ),
                                    ],
                                  )),
                    ),
                  ],
                ),
              ),
            ),

            // Featured Book
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    Text(
                      'Featured',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),
                    const SizedBox(height: 15),
                    _buildFeaturedCard(),
                  ],
                ),
              ),
            ),

            // Continue Reading Section Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _selectedCategory == null
                              ? 'All Books'
                              : _categories
                                    .firstWhere(
                                      (c) => c.id == _selectedCategory,
                                    )
                                    .title,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                        TextButton(
                          onPressed: () {},
                          child: const Text('See all'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Books List (Fixed)
            SliverToBoxAdapter(
              child: SizedBox(
                height: 280,
                child: _selectedCategory == null
                    ? const Center(
                        child: Text(
                          'Select a category to view books',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      )
                    : StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('categories')
                            .doc(_selectedCategory)
                            .collection(
                              _selectedCategory!,
                            ) // Use actual category ID
                            .snapshots(),
                        builder: (context, snapshot) {
                          // Debug prints
                          print('Stream state: ${snapshot.connectionState}');
                          print('Has data: ${snapshot.hasData}');
                          print(
                            'Docs count: ${snapshot.data?.docs.length ?? 0}',
                          );

                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          if (snapshot.hasError) {
                            return Center(
                              child: Text(
                                'Error: ${snapshot.error}',
                                style: const TextStyle(color: Colors.red),
                              ),
                            );
                          }

                          if (!snapshot.hasData ||
                              snapshot.data!.docs.isEmpty) {
                            return const Center(
                              child: Text(
                                'No books found in this category',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey,
                                ),
                              ),
                            );
                          }

                          final books = snapshot.data!.docs;
                          print('Found ${books.length} books');

                          return ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            scrollDirection: Axis.horizontal,
                            itemCount: books.length,
                            itemBuilder: (context, index) {
                              final bookData =
                                  books[index].data() as Map<String, dynamic>;
                              print('Book $index data: $bookData');

                              // Extract author information
                              String authorName = 'Unknown Author';
                              if (bookData['author'] != null) {
                                if (bookData['author'] is List &&
                                    (bookData['author'] as List).isNotEmpty) {
                                  final authorList = bookData['author'] as List;
                                  final firstAuthor = authorList[0];
                                  if (firstAuthor is Map) {
                                    authorName =
                                        firstAuthor['contributor'] ??
                                        firstAuthor['fileAs'] ??
                                        'Unknown Author';
                                  }
                                } else if (bookData['author'] is String) {
                                  authorName = bookData['author'];
                                }
                              }

                              final book = Book(
                                id: books[index].id, // Firestore doc id
                                title: bookData['title'] ?? 'No Title',
                                author: authorName,
                                coverImageUrl: bookData['coverImageUrl'] ?? '',
                                description:
                                    bookData['description'] ??
                                    'No description available',
                                originalFileName: bookData['originalFileName'],
                                fileUrl: bookData['fileUrl'],
                              );

                              return _buildFirebaseBookCard(book);
                            },
                          );
                        },
                      ),
              ),
            ),

            // Recommended Books
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Recommended for You',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                        TextButton(
                          onPressed: () {},
                          child: const Text('See all'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // UPDATED: Recommended Grid - Now shows books from all categories
            SliverPadding(
              padding: const EdgeInsets.all(20),
              sliver: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('categories')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SliverToBoxAdapter(
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  if (snapshot.hasError || !snapshot.hasData) {
                    return const SliverToBoxAdapter(
                      child: Center(child: Text('Failed to load books')),
                    );
                  }

                  // Collect all books from all categories
                  List<Map<String, dynamic>> allBooks = [];

                  for (var categoryDoc in snapshot.data!.docs) {
                    final categoryData =
                        categoryDoc.data() as Map<String, dynamic>;

                    if (categoryData.containsKey('data') &&
                        categoryData['data'] is List) {
                      final books = categoryData['data'] as List;

                      for (var book in books) {
                        if (book is Map<String, dynamic>) {
                          // Add category info to each book
                          final bookWithCategory = Map<String, dynamic>.from(
                            book,
                          );
                          bookWithCategory['categoryColor'] =
                              categoryData['color'] ?? '#2196F3';
                          bookWithCategory['categoryIcon'] =
                              categoryData['icon'] ?? '📚';
                          allBooks.add(bookWithCategory);
                        }
                      }
                    }
                  }

                  // Limit to first 9 books for the grid
                  final displayedBooks = allBooks.take(9).toList();

                  if (displayedBooks.isEmpty) {
                    return const SliverToBoxAdapter(
                      child: Center(child: Text('No recommended books found')),
                    );
                  }

                  return SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          childAspectRatio: 0.55,
                          crossAxisSpacing: 15,
                          mainAxisSpacing: 15,
                        ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final book = displayedBooks[index];
                      final title = book['name'] as String? ?? 'No title';
                      final author = book['author'] as String? ?? 'Unknown';
                      final imageUrl = book['image'] as String? ?? '';
                      final rating =
                          (book['rating'] as num?)?.toDouble() ?? 0.0;
                      final categoryColor =
                          book['categoryColor'] as String? ?? '#2196F3';

                      return _buildRecommendedBookCard(
                        title: title,
                        author: author,
                        imageUrl: imageUrl,
                        rating: rating,
                        color: _parseColor(categoryColor),
                      );
                    }, childCount: displayedBooks.length),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              spreadRadius: 1,
              blurRadius: 10,
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedNavIndex,
          onTap: (index) {
            setState(() {
              _selectedNavIndex = index;
            });

            if (index == 0) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => HomePage()),
              );
            } else if (index == 1) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => LibraryPage()),
              );
            } else if (index == 2) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => SearchPage()),
              );
            } else if (index == 3) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ProfilePage()),
              );
            }
          },

          type: BottomNavigationBarType.fixed,
          selectedItemColor: Colors.deepPurple,
          unselectedItemColor: Colors.grey,
          elevation: 0,
          backgroundColor: Colors.transparent,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.library_books_rounded),
              label: 'Library',
            ),
            BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  // --- Helper widgets below ---
  Widget _buildCategoryChip(String label, int index) {
    final isSelected = _selectedCategoryIndex == index;
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedCategoryIndex = index;
            if (label == 'All') {
              _selectedCategory = null;
            } else {
              _selectedCategory = _categories[index - 1].id;
            }
          });
          print('Selected category: $_selectedCategory');
        },
        backgroundColor: Colors.white,
        selectedColor: Colors.deepPurple,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : Colors.grey[700],
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }

  Widget _buildFeaturedCard() {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.deepPurple, Colors.purple[300]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.deepPurple.withOpacity(0.3),
            spreadRadius: 1,
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -30,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Book of the Week',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Atomic Habits',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'by James Clear',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 15),
                      ElevatedButton(
                        onPressed: () {},
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.deepPurple,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Read Now'),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 100,
                  height: 140,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        spreadRadius: 1,
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.menu_book,
                      size: 50,
                      color: Colors.deepPurple,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // New Firebase book card with premium interactivity and robust loading
  Widget _buildFirebaseBookCard(Book book) {
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () async {
              if (_syncingBookId != null) return;
              setState(() => _syncingBookId = book.id);
              HapticFeedback.lightImpact();

              try {
                print('🚀 SYNC & INVOKE: ${book.title}');
                
                // 1) Ensure EPUB is cached (optimized temp path)
                final file = await CacheService.getCachedEpub(book)
                    .timeout(const Duration(seconds: 20));

                if (!await file.exists()) {
                  throw Exception('Book crystallization failed. Try again!');
                }

                // 3) Final sync delay
                await Future.delayed(const Duration(milliseconds: 500));

                if (mounted) {
                  setState(() => _syncingBookId = null); // Reset UI BEFORE opening
                  await openEpubFromFilePath(
                    context,
                    filePath: file.path,
                    bookId: book.id,
                    fileUrl: book.fileUrl, // Embedding the fileUrl here
                  );
                }
              } catch (e) {
                print('❌ Reader Error: $e');
                if (mounted) {
                  setState(() => _syncingBookId = null);
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: Colors.white,
                      title: const Text('Library Notice', style: TextStyle(fontWeight: FontWeight.bold)),
                      content: Text(e.toString().replaceAll('Exception: ', '')),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('SHUTTLE BACK', style: TextStyle(color: Colors.deepPurple)),
                        )
                      ],
                    ),
                  );
                }
              }
            },
            child: TweenAnimationBuilder(
              duration: const Duration(milliseconds: 200),
              tween: Tween<double>(begin: 1, end: 1),
              builder: (context, double scale, child) {
                return Transform.scale(
                  scale: scale,
                  child: Stack(
                    children: [
                      Container(
                        height: 200,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              spreadRadius: 2,
                              blurRadius: 15,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: book.coverImageUrl.isNotEmpty
                              ? Image.network(
                                  book.coverImageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return _buildPlaceholderCover();
                                  },
                                  loadingBuilder: (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return Center(
                                      child: CircularProgressIndicator(
                                        value: loadingProgress.expectedTotalBytes != null
                                            ? loadingProgress.cumulativeBytesLoaded /
                                                loadingProgress.expectedTotalBytes!
                                            : null,
                                        strokeWidth: 2,
                                        color: Colors.deepPurple.withOpacity(0.3),
                                      ),
                                    );
                                  },
                                )
                              : _buildPlaceholderCover(),
                        ),
                      ),
                      if (_syncingBookId == book.id)
                        Container(
                          height: 200,
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 3,
                                ),
                                const SizedBox(height: 15),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.deepPurple,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.deepPurple.withOpacity(0.5),
                                        blurRadius: 10,
                                        spreadRadius: 2,
                                      )
                                    ],
                                  ),
                                  child: const Text(
                                    'SYNCING CRYSTALS...',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      letterSpacing: 1.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Positioned(
                          bottom: 12,
                          left: 12,
                          right: 12,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.95),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                )
                              ],
                            ),
                            child: const Center(
                              child: Text(
                                'READ NOW',
                                style: TextStyle(
                                  color: Colors.deepPurple,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                  letterSpacing: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Text(
            book.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D3436),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            book.author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderCover() {
    return Container(
      color: const Color(0xFFF1F2F6),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_rounded, size: 40, color: Colors.deepPurple.withOpacity(0.5)),
            const SizedBox(height: 8),
            const Text('NO COVER', style: TextStyle(fontSize: 10, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  // UPDATED: New recommended book card with images from your JSON data
  Widget _buildRecommendedBookCard({
    required String title,
    required String author,
    required String imageUrl,
    required double rating,
    required Color color,
  }) {
    return GestureDetector(
      onTap: () {
        // TODO: Navigate to book details
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Book Cover with Image
          Container(
            height: 120,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.3),
                  spreadRadius: 1,
                  blurRadius: 5,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: color,
                          child: Center(
                            child: Icon(
                              Icons.menu_book,
                              size: 40,
                              color: Colors.white.withOpacity(0.9),
                            ),
                          ),
                        );
                      },
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          color: color,
                          child: Center(
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          ),
                        );
                      },
                    )
                  : Container(
                      color: color,
                      child: Center(
                        child: Icon(
                          Icons.menu_book,
                          size: 40,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 8),

          // Book Title
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

          // Author
          Text(
            author,
            style: TextStyle(fontSize: 9, color: Colors.grey[600], height: 1.3),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),

          // Rating
          Row(
            children: [
              Icon(Icons.star, color: Colors.amber, size: 10),
              const SizedBox(width: 2),
              Text(
                rating.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Helper method to parse hex color
  Color _parseColor(String colorHex) {
    try {
      return Color(int.parse(colorHex.replaceFirst('#', '0xFF')));
    } catch (e) {
      return Colors.blue;
    }
  }

  // Old book card for static demo content (keep for reference)
  Widget _buildBookCard(
    String title,
    String author,
    Color color,
    double progress,
  ) {
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () {},
            child: Container(
              height: 200,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.4),
                    spreadRadius: 1,
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Center(
                    child: Icon(
                      Icons.menu_book,
                      size: 60,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                  Positioned(
                    bottom: 10,
                    left: 10,
                    right: 10,
                    child: Column(
                      children: [
                        LinearProgressIndicator(
                          value: progress,
                          backgroundColor: Colors.white.withOpacity(0.3),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${(progress * 100).toInt()}% Complete',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Text(author, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        ],
      ),
    );
  }
}
