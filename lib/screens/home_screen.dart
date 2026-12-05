
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_theme.dart';
import 'login_screen.dart';
import 'add_book_screen.dart';
import 'book_details_screen.dart';
import 'borrow_requests_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'borrowing_activity_screen.dart';
import 'exchange_requests_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;
  int unreadNotificationCount = 0;

  String fullName = 'Reader';
  bool isLoadingProfile = true;

  List<String> communityRoles = [];

  final List<String> categories = [
    'All',
    'Fiction',
    'Fantasy',
    'Romance',
    'Education',
    'Mystery',
  ];

  int selectedCategory = 0;
  String searchQuery = '';

  List<Map<String, dynamic>> books = [];

  bool isLoadingBooks = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadBooks();
    _loadUnreadNotificationCount();
  }

  // Retrieve the logged-in user's profile.
  Future<void> _loadProfile() async {
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      if (mounted) {
        setState(() {
          isLoadingProfile = false;
        });
      }
      return;
    }

    try {
      final profile = await Supabase.instance.client
          .from('profiles')
          .select('full_name, community_roles')
          .eq('id', user.id)
          .maybeSingle();

      if (!mounted) return;

      setState(() {
        fullName = profile?['full_name']?.toString() ??
            user.userMetadata?['full_name']?.toString() ??
            'Reader';
        
        final roles = profile?['community_roles'];

        communityRoles = roles is List
            ? roles.map((role) => role.toString()).toList()
            : ['reader'];

        isLoadingProfile = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        fullName =
            user.userMetadata?['full_name']?.toString() ??
                'Reader';

        isLoadingProfile = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not load your profile.'),
        ),
      );
    }
  }

  Future<void> _loadBooks() async {
    try {
      final supabase = Supabase.instance.client;

      final data = await supabase
          .from('books')
          .select(
            'id, title, author, genre, description, cover_image_url, status, owner_id, created_at',
          )
          .order('created_at', ascending: false);

      final loadedBooks = List<Map<String, dynamic>>.from(data);

      // Retrieve the names of the book owners.
      final ownerIds = loadedBooks
          .map((book) => book['owner_id'].toString())
          .toSet()
          .toList();

      Map<String, String> ownerNames = {};

      if (ownerIds.isNotEmpty) {
        final profiles = await supabase.rpc(
          'get_profile_names',
          params: {
            'p_user_ids': ownerIds,
          },
        );

        for (final profile in profiles) {
          ownerNames[profile['id'].toString()] =
              profile['full_name']?.toString() ?? 'Reader';
        }
      }

      for (final book in loadedBooks) {
        book['owner'] =
            ownerNames[book['owner_id'].toString()] ?? 'Reader';
      }

      if (!mounted) return;

      setState(() {
        books = loadedBooks;
        isLoadingBooks = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isLoadingBooks = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load books: $error'),
        ),
      );
    }
  }


  Future<void> _loadUnreadNotificationCount() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    if (user == null) return;

    try {
      final response = await supabase
          .from('notifications')
          .select('id')
          .eq('user_id', user.id)
          .eq('is_read', false);

      if (!mounted) return;

      setState(() {
        unreadNotificationCount = response.length;
      });
    } catch (error) {
      debugPrint('Unable to load unread notifications: $error');
    }
  }
  // Sign out and return to the Login screen.
  Future<void> _logout() async {
    try {
      await Supabase.instance.client.auth.signOut();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const LoginScreen(),
        ),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout failed: $error'),
        ),
      );
    }
  }
  
  Widget _buildHomeScreen() {
    final recentBooks = books.take(3).toList();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isLoadingProfile
                  ? 'Hello, Reader! 👋'
                  : 'Hello, $fullName! 👋',
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryPurple,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Welcome to your reading community.',
              style: TextStyle(
                color: Colors.black54,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 24),

            // Community banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    AppTheme.primaryPurple,
                    AppTheme.lavender,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.auto_stories_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'A Community That\nShares Stories.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Discover, borrow, and exchange books '
                    'with people in your community.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        selectedIndex = 1;
                      });
                    },
                    icon: const Icon(Icons.search),
                    label: const Text('Explore Books'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryPurple,
                      backgroundColor: Colors.white,
                      side: BorderSide.none,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Share a book for book owners
            if (communityRoles.contains('book_owner')) ...[
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Share your books',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final result = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AddBookScreen(),
                        ),
                      );

                      if (result == true) {
                        await _loadBooks();
                      }
                    },
                    child: const Text('Add Book +'),
                  ),
                ],
              ),
              const Text(
                'Let someone in your community enjoy your books.',
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 20),
            ],

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recently Shared',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      selectedIndex = 1;
                    });
                  },
                  child: const Text('See All'),
                ),
              ],
            ),

            const SizedBox(height: 10),

            if (isLoadingBooks)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (recentBooks.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'No books have been shared yet.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ...recentBooks.map(_buildBookCard),
          ],
        ),
      ),
    );
  }

  Widget _buildDiscoverScreen(
    List<Map<String, dynamic>> visibleBooks,
  ) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Discover Books',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryPurple,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Find your next favorite book.',
              style: TextStyle(color: Colors.black54),
            ),

            const SizedBox(height: 22),

            TextField(
              onChanged: (value) {
                setState(() {
                  searchQuery = value.trim().toLowerCase();
                });
              },
              decoration: InputDecoration(
                hintText: 'Search title, author, or genre...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          setState(() {
                            searchQuery = '';
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Browse Categories',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 14),

            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final isSelected = selectedCategory == index;

                  return ChoiceChip(
                    label: Text(categories[index]),
                    selected: isSelected,
                    onSelected: (_) {
                      setState(() {
                        selectedCategory = index;
                      });
                    },
                    selectedColor: AppTheme.primaryPurple,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : AppTheme.primaryPurple,
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Available Community Books',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${visibleBooks.length} books',
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            if (isLoadingBooks)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (visibleBooks.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No books found. Try another search or category.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ...visibleBooks.map(_buildBookCard),
          ],
        ),
      ),
    );
  }
  
  Widget _buildBookCard(Map<String, dynamic> book) {
    final rawGenres = book['genre'];

    final genres = rawGenres is List
        ? rawGenres.map((genre) => genre.toString()).toList()
        : <String>[];

    final coverUrl = book['cover_image_url']?.toString() ?? '';

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shadowColor: AppTheme.primaryPurple.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          final deleted = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => BookDetailsScreen(book: book),
            ),
          );

          if (deleted == true && mounted) {
            await _loadBooks();
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Book cover placeholder
              Container(
                width: 76,
                height: 100,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      AppTheme.lavender,
                      AppTheme.softLavender,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: coverUrl.trim().isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        coverUrl,
                        width: 76,
                        height: 100,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.menu_book_rounded,
                            color: AppTheme.primaryPurple,
                            size: 38,
                          );
                        },
                      ),
                    )
                  : const Icon(
                      Icons.menu_book_rounded,
                      color: AppTheme.primaryPurple,
                      size: 38,
                    ),
              ),

              const SizedBox(width: 14),

              // Book information
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book['title']?.toString() ?? 'Untitled',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryPurple,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      book['author']?.toString() ?? 'Unknown Author',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Genre chips
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: genres.take(2).map((genre) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.softLavender,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            genre,
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppTheme.primaryPurple,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 9),

                    Row(
                      children: [
                        const Icon(
                          Icons.person_outline_rounded,
                          size: 14,
                          color: Colors.black45,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            book['owner']?.toString() ?? 'Reader',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 4),

              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
                color: AppTheme.lavender,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleBooks = books.where((book) {
      final rawGenres = book['genre'];

      final genres = rawGenres is List
          ? rawGenres.map((genre) => genre.toString()).toList()
          : <String>[];

      // Category filter
      final matchesCategory = selectedCategory == 0 ||
          genres.contains(categories[selectedCategory]);

      // Search filter
      final title = (book['title'] ?? '').toString().toLowerCase();
      final author = (book['author'] ?? '').toString().toLowerCase();

      final matchesSearch =
          title.contains(searchQuery) ||
          author.contains(searchQuery) ||
          genres.any(
            (genre) => genre.toLowerCase().contains(searchQuery),
          );

      return matchesCategory && matchesSearch;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(
              Icons.menu_book_rounded,
              color: AppTheme.primaryPurple,
              size: 28,
            ),
            const SizedBox(width: 8),
            const Text(
              'BookClub',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 21,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NotificationsScreen(),
                ),
              );

              if (mounted) {
                _loadUnreadNotificationCount();
              }
            },
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_outlined,
                  color: AppTheme.primaryPurple,
                  size: 26,
                ),
                if (unreadNotificationCount > 0)
                  Positioned(
                    right: -6,
                    top: -5,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      child: Text(
                        unreadNotificationCount > 99
                            ? '99+'
                            : unreadNotificationCount.toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (communityRoles.contains('book_owner'))
            IconButton(
              icon: const Icon(Icons.menu_book_rounded),
              tooltip: 'Borrowing Requests',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BorrowRequestsScreen(),
                  ),
                );
              },
            ),
          if (communityRoles.contains('book_owner'))
            IconButton(
              icon: const Icon(Icons.swap_horiz),
              tooltip: 'Exchange Requests',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ExchangeRequestsScreen(),
                  ),
                );
              },
            ),
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.more_vert,
              color: AppTheme.primaryPurple,
            ),
            onSelected: (value) {
              if (value == 'logout') {
                _logout();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(
                      Icons.logout,
                      color: Colors.red,
                    ),
                    SizedBox(width: 10),
                    Text('Logout'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: selectedIndex == 3
        ? const ProfileScreen() 
        : selectedIndex == 2
          ? const BorrowingActivityScreen()
          : selectedIndex ==1
            ? _buildDiscoverScreen(visibleBooks)
            : _buildHomeScreen(),

      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Discover',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_horiz),
            label: 'Activities',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
