
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_theme.dart';

class BorrowingActivityScreen extends StatefulWidget {
  const BorrowingActivityScreen({super.key});

  @override
  State<BorrowingActivityScreen> createState() =>
      _BorrowingActivityScreenState();
}

class _BorrowingActivityScreenState
    extends State<BorrowingActivityScreen> {
  List<Map<String, dynamic>> activities = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    if (user == null) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      return;
    }

    try {
      final data = await supabase
          .from('borrow_requests')
          .select(
            'id, book_id, owner_id, status, request_date',
          )
          .eq('requester_id', user.id)
          .order('request_date', ascending: false);

      final loadedActivities =
          List<Map<String, dynamic>>.from(data);

      if (loadedActivities.isEmpty) {
        if (!mounted) return;

        setState(() {
          activities = [];
          isLoading = false;
        });
        return;
      }

      final bookIds = loadedActivities
          .map((activity) => activity['book_id'].toString())
          .toSet()
          .toList();

      final ownerIds = loadedActivities
          .map((activity) => activity['owner_id'].toString())
          .toSet()
          .toList();

      final books = await supabase
          .from('books')
          .select('id, title, author')
          .inFilter('id', bookIds);

      final profiles = await supabase.rpc(
        'get_profile_names',
        params: {
          'p_user_ids': ownerIds,
        },
      );

      final bookMap = {
        for (final book in books)
          book['id'].toString(): book,
      };

      final profileMap = {
        for (final profile in profiles)
          profile['id'].toString(): profile,
      };

      for (final activity in loadedActivities) {
        final book = bookMap[activity['book_id'].toString()];
        final owner =
            profileMap[activity['owner_id'].toString()];

        activity['book_title'] =
            book?['title'] ?? 'Unknown Book';

        activity['book_author'] =
            book?['author'] ?? 'Unknown Author';

        activity['owner_name'] =
            owner?['full_name'] ?? 'Unknown Member';
      }

      if (!mounted) return;

      setState(() {
        activities = loadedActivities;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load borrowing activity: $error'),
        ),
      );
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'returned':
        return Colors.blue;
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.orange;
    }
  }

  Widget _buildActivityCard(Map<String, dynamic> activity) {
    final status = activity['status'].toString();

    final requestDate = activity['request_date'] == null
        ? 'Date unavailable'
        : DateTime.parse(
            activity['request_date'].toString(),
          ).toLocal().toString().split('.').first;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: AppTheme.softLavender,
                  child: Icon(
                    Icons.menu_book_rounded,
                    color: AppTheme.primaryPurple,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    activity['book_title'].toString(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppTheme.primaryPurple,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor(status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      color: _statusColor(status),
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Text(
              'by ${activity['book_author']}',
              style: const TextStyle(
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Book owner: ${activity['owner_name']}',
              style: const TextStyle(
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Requested: $requestDate',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundCream,
      appBar: AppBar(
        title: const Text(
          'My Borrowing Activity',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : activities.isEmpty
              ? RefreshIndicator(
                  onRefresh: _loadActivities,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 180),
                      Icon(
                        Icons.menu_book_outlined,
                        size: 60,
                        color: AppTheme.lavender,
                      ),
                      SizedBox(height: 16),
                      Center(
                        child: Text(
                          'No borrowing activity yet.',
                          style: TextStyle(
                            color: Colors.black54,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      SizedBox(height: 8),
                      Center(
                        child: Text(
                          'Your borrowing requests will appear here.',
                          style: TextStyle(
                            color: Colors.black54,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadActivities,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: activities.length,
                    itemBuilder: (context, index) {
                      return _buildActivityCard(
                        activities[index],
                      );
                    },
                  ),
                ),
    );
  }
}
