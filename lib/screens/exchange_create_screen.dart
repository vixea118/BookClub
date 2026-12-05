
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_theme.dart';

class ExchangeCreateScreen extends StatefulWidget {
  final Map<String, dynamic> book;

  const ExchangeCreateScreen({
    super.key,
    required this.book,
  });

  @override
  State<ExchangeCreateScreen> createState() =>
      _ExchangeCreateScreenState();
}

class _ExchangeCreateScreenState
    extends State<ExchangeCreateScreen> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> myBooks = [];
  String? selectedBookId;

  bool isLoading = true;
  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadMyBooks();
  }

  Future<void> _loadMyBooks() async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      setState(() => isLoading = false);
      return;
    }

    try {
      final response = await supabase
          .from('books')
          .select('id, title, author')
          .eq('owner_id', user.id)
          .eq('status', 'available');

      if (!mounted) return;

      setState(() {
        myBooks = List<Map<String, dynamic>>.from(response);
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load your books: $error'),
        ),
      );
    }
  }

  Future<void> _submitExchangeRequest() async {
    final user = supabase.auth.currentUser;

    if (user == null || selectedBookId == null) return;

    final receiverId = widget.book['owner_id'].toString();
    final receiverBookId = widget.book['id'].toString();

    if (user.id == receiverId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You cannot exchange books with yourself.'),
        ),
      );
      return;
    }

    setState(() => isSubmitting = true);

    try {
      await supabase.from('exchange_requests').insert({
        'proposer_id': user.id,
        'receiver_id': receiverId,
        'proposer_book_id': selectedBookId,
        'receiver_book_id': receiverBookId,
        'status': 'pending',
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Exchange request submitted successfully!'),
        ),
      );

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to submit exchange request: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final targetTitle =
        widget.book['title']?.toString() ?? 'Untitled';

    final targetAuthor =
        widget.book['author']?.toString() ?? 'Unknown Author';

    return Scaffold(
      backgroundColor: AppTheme.backgroundCream,
      appBar: AppBar(
        title: const Text('Propose Book Exchange'),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'You want to receive:',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    color: Colors.white,
                    child: ListTile(
                      leading: const Icon(
                        Icons.menu_book,
                        color: AppTheme.primaryPurple,
                      ),
                      title: Text(targetTitle),
                      subtitle: Text('by $targetAuthor'),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Choose a book to offer:',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (myBooks.isEmpty)
                    const Text(
                      'You have no available books to offer.',
                    )
                  else
                    DropdownButtonFormField<String>(
                      initialValue: selectedBookId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        hintText: 'Select your book',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: myBooks.map((book) {
                        return DropdownMenuItem<String>(
                          value: book['id'].toString(),
                          child: Text(
                            book['title']?.toString() ?? 'Untitled',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedBookId = value;
                        });
                      },
                    ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: myBooks.isEmpty ||
                              selectedBookId == null ||
                              isSubmitting
                          ? null
                          : _submitExchangeRequest,
                      icon: isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.swap_horiz),
                      label: Text(
                        isSubmitting
                            ? 'Submitting...'
                            : 'Send Exchange Request',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryPurple,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
