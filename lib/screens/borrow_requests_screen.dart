
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_theme.dart';

class BorrowRequestsScreen extends StatefulWidget {
  const BorrowRequestsScreen({super.key});

  @override
  State<BorrowRequestsScreen> createState() =>
      _BorrowRequestsScreenState();
}

class _BorrowRequestsScreenState extends State<BorrowRequestsScreen> {
  List<Map<String, dynamic>> requests = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    if (user == null) return;

    try {
      final data = await supabase
          .from('borrow_requests')
          .select(
            'id, book_id, requester_id, status, request_date',
          )
          .eq('owner_id', user.id)
          .order('request_date', ascending: false);

      final loadedRequests =
          List<Map<String, dynamic>>.from(data);

      if (loadedRequests.isEmpty) {
        if (!mounted) return;

        setState(() {
          requests = [];
          isLoading = false;
        });
        return;
      }

      final bookIds = loadedRequests
          .map((request) => request['book_id'].toString())
          .toSet()
          .toList();

      final requesterIds = loadedRequests
          .map((request) => request['requester_id'].toString())
          .toSet()
          .toList();

      final books = await supabase
          .from('books')
          .select('id, title, author')
          .inFilter('id', bookIds);

      final profiles = await supabase.rpc(
        'get_profile_names',
        params: {
          'p_user_ids': requesterIds,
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

      for (final request in loadedRequests) {
        final book = bookMap[request['book_id'].toString()];
        final profile =
            profileMap[request['requester_id'].toString()];

        request['book_title'] =
            book?['title'] ?? 'Unknown Book';

        request['book_author'] =
            book?['author'] ?? 'Unknown Author';

        request['requester_name'] =
            profile?['full_name'] ?? 'Unknown Member';
      }

      if (!mounted) return;

      setState(() {
        requests = loadedRequests;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load requests: $error'),
        ),
      );
    }
  }

  Future<void> _updateRequest(
    String requestId,
    String newStatus,
  ) async {
    try {
      await Supabase.instance.client
          .from('borrow_requests')
          .update({
            'status': newStatus,
          })
          .eq('id', requestId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus == 'approved'
                ? 'Borrowing request approved!'
                : newStatus == 'rejected'
                    ? 'Borrowing request rejected.'
                    : 'Book marked as returned!.',
          ),
        ),
      );

      await _loadRequests();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update request: $error'),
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

  Widget _buildRequestCard(Map<String, dynamic> request) {
    final status = request['status'].toString();
    final isPending = status == 'pending';

    final requestDate = request['request_date'] == null
        ? 'Date unavailable'
        : DateTime.parse(
            request['request_date'].toString(),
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
                    Icons.person,
                    color: AppTheme.primaryPurple,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    request['requester_name'].toString(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: _statusColor(status),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Text(
              request['book_title'].toString(),
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryPurple,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'by ${request['book_author']}',
              style: const TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 10),
            Text(
              'Requested: $requestDate',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
            if (isPending) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _updateRequest(
                        request['id'].toString(),
                        'rejected',
                      ),
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _updateRequest(
                        request['id'].toString(),
                        'approved',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryPurple,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Approve'),
                    ),
                  ),
                ],
              ),
            ] else if (status == 'approved') ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _updateRequest(
                    request['id'].toString(),
                    'returned',
                  ),
                  icon: const Icon(Icons.assignment_return),
                  label: const Text('Mark as Returned'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryPurple,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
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
          'Borrowing Requests',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : requests.isEmpty
              ? const Center(
                  child: Text(
                    'No borrowing requests yet.',
                    style: TextStyle(
                      color: Colors.black54,
                      fontSize: 16,
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadRequests,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: requests.length,
                    itemBuilder: (context, index) {
                      return _buildRequestCard(
                        requests[index],
                      );
                    },
                  ),
                ),
    );
  }
}
