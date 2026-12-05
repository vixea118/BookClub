
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_theme.dart';
import 'exchange_create_screen.dart';

class BookDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> book;

  const BookDetailsScreen({
    super.key,
    required this.book,
  });

  @override
  State<BookDetailsScreen> createState() => _BookDetailsScreenState();
}

class _BookDetailsScreenState extends State<BookDetailsScreen> {
  bool isSubmitting = false;
  bool requestSubmitted = false;
  bool isLoadingRoles = true;
  bool isEditing = false;
  bool isSaving = false;
  bool isDeleting = false;

  final ImagePicker _picker = ImagePicker();
  XFile? selectedCoverImage;

  List<String> communityRoles = [];
  List<String> selectedGenres = [];

  final titleController = TextEditingController();
  final authorController = TextEditingController();
  final descriptionController = TextEditingController();

  final List<String> availableGenres = [
    'Fiction',
    'Fantasy',
    'Romance',
    'Mystery',
    'Education',
    'Self-help',
    'Science',
    'History',
    'Other',
  ];

  @override
  void initState() {
    super.initState();

    titleController.text = widget.book['title']?.toString() ?? '';
    authorController.text = widget.book['author']?.toString() ?? '';
    descriptionController.text =
        widget.book['description']?.toString() ?? '';

    final rawGenres = widget.book['genre'];

    selectedGenres = rawGenres is List
        ? rawGenres.map((genre) => genre.toString()).toList()
        : [];

    _loadCommunityRoles();
  }

  @override
  void dispose() {
    titleController.dispose();
    authorController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadCommunityRoles() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    if (user == null) {
      if (!mounted) return;
      setState(() => isLoadingRoles = false);
      return;
    }

    try {
      final profile = await supabase
          .from('profiles')
          .select('community_roles')
          .eq('id', user.id)
          .maybeSingle();

      final roles = profile?['community_roles'];

      if (!mounted) return;

      setState(() {
        communityRoles = roles is List
            ? roles.map((role) => role.toString()).toList()
            : [];
        isLoadingRoles = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        communityRoles = [];
        isLoadingRoles = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load community roles: $error'),
        ),
      );
    }
  }

  Future<String> _uploadNewCover(String userId) async {
    final image = selectedCoverImage!;

    final extension = image.name.contains('.')
        ? image.name.split('.').last.toLowerCase()
        : 'jpg';

    final contentType = switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };

    final imagePath =
        '$userId/${DateTime.now().microsecondsSinceEpoch}.$extension';

    final imageBytes = await image.readAsBytes();

    await Supabase.instance.client.storage
        .from('book-covers')
        .uploadBinary(
          imagePath,
          imageBytes,
          fileOptions: FileOptions(contentType: contentType),
        );

    return Supabase.instance.client.storage
        .from('book-covers')
        .getPublicUrl(imagePath);
  }

  Future<void> _pickNewCover() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (image != null && mounted) {
        setState(() {
          selectedCoverImage = image;
        });
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to select image: $error'),
        ),
      );
    }
  }
  
  Future<void> _saveBookChanges() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    if (user == null) return;

    if (titleController.text.trim().isEmpty ||
        authorController.text.trim().isEmpty ||
        selectedGenres.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete the title, author, and genres.'),
        ),
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      // Remember the current cover before replacing it.
      final oldCoverUrl =
          widget.book['cover_image_url']?.toString() ?? '';

      String? newCoverUrl;

      if (selectedCoverImage != null) {
        newCoverUrl = await _uploadNewCover(user.id);
        debugPrint('NEW COVER URL: $newCoverUrl');
      }

      final updateData = {
        'title': titleController.text.trim(),
        'author': authorController.text.trim(),
        'genre': selectedGenres,
        'description': descriptionController.text.trim().isEmpty
            ? null
            : descriptionController.text.trim(),
        if (newCoverUrl != null) 'cover_image_url': newCoverUrl,
      };

      final updatedBook = await supabase
          .from('books')
          .update(updateData)
          .eq('id', widget.book['id'].toString())
          .eq('owner_id', user.id)
          .select()
          .single();

      debugPrint(
        'SAVED COVER URL: ${updatedBook['cover_image_url']}',
      );

      // Update the screen with the saved book details.
      if (!mounted) return;

      setState(() {
        widget.book.addAll(updatedBook);
        selectedCoverImage = null;
        isEditing = false;
      });

      // Remove the previous cover only after the database update succeeds.
      if (newCoverUrl != null && oldCoverUrl.trim().isNotEmpty) {
        try {
          await _deleteBookCover(
            user.id,
            coverUrl: oldCoverUrl,
          );

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Old cover cleanup completed.'),
              ),
            );
          }
        } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Old cover cleanup failed: $error'),
              ),
            );
          }
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Book details updated successfully!'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update book: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  void _cancelEditing() {
    setState(() {
      titleController.text = widget.book['title']?.toString() ?? '';
      authorController.text = widget.book['author']?.toString() ?? '';
      descriptionController.text =
          widget.book['description']?.toString() ?? '';

      final rawGenres = widget.book['genre'];
      selectedGenres = rawGenres is List
          ? rawGenres.map((genre) => genre.toString()).toList()
          : [];

      isEditing = false;
    });
  }
  
  Future<void> _deleteBookCover(
    String userId, {
    String? coverUrl,
  }) async {
    final imageUrl = coverUrl ??
        widget.book['cover_image_url']?.toString() ??
        '';

    if (imageUrl.trim().isEmpty) {
      debugPrint('Cover cleanup: No cover URL found.');
      return;
    }

    final uri = Uri.tryParse(imageUrl);

    if (uri == null) {
      debugPrint('Cover cleanup: Invalid cover URL.');
      return;
    }

    final segments = uri.pathSegments;
    final bucketIndex = segments.indexOf('book-covers');

    if (bucketIndex == -1 ||
        bucketIndex + 1 >= segments.length) {
      debugPrint('Cover cleanup: Bucket path not found.');
      debugPrint('URL path segments: $segments');
      return;
    }

    final imagePath = segments.skip(bucketIndex + 1).join('/');

    debugPrint('Cover cleanup path: $imagePath');

    if (!imagePath.startsWith('$userId/')) {
      debugPrint('Cover cleanup: User ID does not match.');
      return;
    }

    final removedFiles = await Supabase.instance.client.storage
        .from('book-covers')
        .remove([imagePath]);

    debugPrint('Cover cleanup removed files: ${removedFiles.length}');
  }

  Future<void> _deleteBook() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    if (user == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Book?'),
          content: const Text(
            'Are you sure you want to delete this book? '
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: TextButton.styleFrom(
                foregroundColor: Colors.red,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() => isDeleting = true);

    try {
      // Check whether this book has any borrowing history.
      final existingRequest = await supabase
          .from('borrow_requests')
          .select('id')
          .eq('book_id', widget.book['id'].toString())
          .limit(1)
          .maybeSingle();

      if (!mounted) return;

      if (existingRequest != null) {
        setState(() => isDeleting = false);

        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'This book cannot be deleted because it has borrowing '
              'request history.',
            ),
          ),
        );
        return;
      }

      // Delete only if the current user owns the book.
      final deletedBook = await supabase
          .from('books')
          .delete()
          .eq('id', widget.book['id'].toString())
          .eq('owner_id', user.id)
          .select('id')
          .maybeSingle();

      if (!mounted) return;

      setState(() => isDeleting = false);

      if (deletedBook == null) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to delete this book. Please check your permissions.',
            ),
          ),
        );
        return;
      }

      // Delete the cover image after the book record is deleted.
      try {
        await _deleteBookCover(user.id);
      } catch (error) {
        debugPrint('Book cover cleanup failed: $error');
      }

      messenger.showSnackBar(
        const SnackBar(
          content: Text('Book deleted successfully!'),
        ),
      );

      navigator.pop(true);
    } catch (error) {
      if (!mounted) return;

      setState(() => isDeleting = false);

      messenger.showSnackBar(
        SnackBar(
          content: Text('Unable to delete book: $error'),
        ),
      );
    }
  }

  Future<void> _submitBorrowRequest() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    if (user == null) return;

    if (!communityRoles.contains('reader')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You need the Reader role to borrow books.'),
        ),
      );
      return;
    }

    final bookId = widget.book['id'].toString();
    final ownerId = widget.book['owner_id'].toString();

    if (user.id == ownerId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You cannot borrow your own book.'),
        ),
      );
      return;
    }

    setState(() => isSubmitting = true);

    try {
      final existingRequest = await supabase
          .from('borrow_requests')
          .select('id')
          .eq('book_id', bookId)
          .eq('requester_id', user.id)
          .eq('status', 'pending')
          .maybeSingle();

      if (existingRequest != null) {
        if (!mounted) return;

        setState(() => requestSubmitted = true);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'You already have a pending request for this book.',
            ),
          ),
        );
        return;
      }

      print('DEBUG BOOK ID: $bookId');
      print('DEBUG OWNER ID: $ownerId');
      print('DEBUG REQUESTER ID: ${user.id}');

      await supabase.from('borrow_requests').insert({
        'book_id': bookId,
        'requester_id': user.id,
        'owner_id': ownerId,
        'status': 'pending',
      });

      if (!mounted) return;

      setState(() => requestSubmitted = true);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Borrowing request submitted successfully!'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to submit request: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isSubmitting = false);
      }
    }
  }

  Future<void> _openExchangeScreen() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ExchangeCreateScreen(
          book: widget.book,
        ),
      ),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Exchange request created successfully!'),
        ),
      );
    }
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: 'Enter $label',
            filled: true,
            fillColor: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildGenreSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Genres',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: availableGenres.map((genre) {
            final selected = selectedGenres.contains(genre);

            return FilterChip(
              label: Text(genre),
              selected: selected,
              selectedColor: AppTheme.lavender,
              onSelected: (value) {
                setState(() {
                  if (value) {
                    selectedGenres.add(genre);
                  } else {
                    selectedGenres.remove(genre);
                  }
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;

    final rawGenres = book['genre'];
    final genres = rawGenres is List
        ? rawGenres.map((genre) => genre.toString()).toList()
        : <String>[];

    final title = book['title']?.toString() ?? 'Untitled';
    final author = book['author']?.toString() ?? 'Unknown Author';
    final description = book['description']?.toString() ?? '';
    final coverUrl = book['cover_image_url']?.toString() ?? '';
    final owner = book['owner']?.toString() ?? 'Reader';
    final status = book['status']?.toString() ?? 'unavailable';

    final isAvailable = status == 'available';

    final currentUser = Supabase.instance.client.auth.currentUser;
    final isOwner = currentUser?.id == book['owner_id']?.toString();

    final canBorrow = communityRoles.contains('reader');
    final canExchange = communityRoles.contains('book_owner');

    final buttonLabel = isLoadingRoles
        ? 'Checking permissions...'
        : requestSubmitted
            ? 'Request Submitted'
            : isOwner
                ? 'Your Book'
                : !canBorrow
                    ? 'Reader Role Required'
                    : !isAvailable
                        ? 'Currently Unavailable'
                        : 'Request to Borrow';

    return Scaffold(
      backgroundColor: AppTheme.backgroundCream,
      appBar: AppBar(
        title: const Text(
          'Book Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 170,
                height: 220,
                decoration: BoxDecoration(
                  color: AppTheme.softLavender,
                  borderRadius: BorderRadius.circular(16),
                ),
                clipBehavior: Clip.antiAlias,
                child: coverUrl.trim().isNotEmpty
                    ? Image.network(
                        coverUrl,
                        width: 170,
                        height: 220,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.menu_book_rounded,
                            size: 85,
                            color: AppTheme.primaryPurple,
                          );
                        },
                      )
                    : const Icon(
                        Icons.menu_book_rounded,
                        size: 85,
                        color: AppTheme.primaryPurple,
                      ),
              ),
            ),
            const SizedBox(height: 28),

            if (isOwner && !isEditing) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    setState(() => isEditing = true);
                  },
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit Book'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: isDeleting ? null : _deleteBook,
                  icon: isDeleting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.delete_outline),
                  label: Text(
                    isDeleting ? 'Deleting...' : 'Delete Book',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                  ),
                ),
              ),
            ],

            if (isEditing && isOwner) ...[
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 170,
                      height: 220,
                      decoration: BoxDecoration(
                        color: AppTheme.softLavender,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: selectedCoverImage != null
                          ? Image.file(
                              File(selectedCoverImage!.path),
                              width: 170,
                              height: 220,
                              fit: BoxFit.contain,
                            )
                          : coverUrl.trim().isNotEmpty
                              ? Image.network(
                                  coverUrl,
                                  width: 170,
                                  height: 220,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) {
                                    return const Icon(
                                      Icons.menu_book_rounded,
                                      size: 85,
                                      color: AppTheme.primaryPurple,
                                    );
                                  },
                                )
                              : const Icon(
                                  Icons.menu_book_rounded,
                                  size: 85,
                                  color: AppTheme.primaryPurple,
                                ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: isSaving ? null : _pickNewCover,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: Text(
                        selectedCoverImage == null
                            ? 'Change Cover'
                            : 'Choose Different Cover',
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              _buildTextField(
                label: 'Book Title',
                controller: titleController,
              ),
              _buildTextField(
                label: 'Author',
                controller: authorController,
              ),
              _buildGenreSelector(),
              _buildTextField(
                label: 'Description',
                controller: descriptionController,
                maxLines: 4,
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isSaving ? null : _cancelEditing,
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isSaving ? null : _saveBookChanges,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryPurple,
                        foregroundColor: Colors.white,
                      ),
                      child: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save Changes'),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Text(
                title,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryPurple,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'by $author',
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Genres',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: genres.map((genre) {
                  return Chip(
                    label: Text(genre),
                    backgroundColor: AppTheme.softLavender,
                    labelStyle: const TextStyle(
                      color: AppTheme.primaryPurple,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              const Text(
                'Description',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description.isEmpty
                    ? 'No description provided.'
                    : description,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: Colors.black87,
                ),
              ),
            ],

            const SizedBox(height: 24),
            const Text(
              'Book Owner',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              color: Colors.white,
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppTheme.softLavender,
                  child: Icon(
                    Icons.person,
                    color: AppTheme.primaryPurple,
                  ),
                ),
                title: Text(owner),
                subtitle: const Text('Community Member'),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Text(
                  'Availability: ',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  isAvailable ? 'Available' : 'Unavailable',
                  style: TextStyle(
                    color: isAvailable ? Colors.green : Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),

            if (!isOwner)
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: (
                    isLoadingRoles ||
                    !isAvailable ||
                    !canBorrow ||
                    isSubmitting ||
                    requestSubmitted
                  )
                      ? null
                      : _submitBorrowRequest,
                  icon: isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.bookmark_add_outlined),
                  label: Text(
                    isSubmitting ? 'Submitting...' : buttonLabel,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryPurple,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            if (!isOwner && canExchange && isAvailable) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: isLoadingRoles
                      ? null
                      : _openExchangeScreen,
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text('Propose Book Exchange'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryPurple,
                    side: const BorderSide(
                      color: AppTheme.primaryPurple,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
