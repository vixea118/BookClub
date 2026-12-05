
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_theme.dart';

class ExchangeRequestsScreen extends StatefulWidget {
  const ExchangeRequestsScreen({super.key});

  @override
  State<ExchangeRequestsScreen> createState() =>
      _ExchangeRequestsScreenState();
}

class _ExchangeRequestsScreenState
    extends State<ExchangeRequestsScreen> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> requests = [];
  final Set<String> processingIds = {};

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      if (mounted) {
        setState(() => isLoading = false);
      }
      return;
    }

    try {
      final data = await supabase
          .from('exchange_requests')
          .select(
            'id, proposer_id, receiver_id, '
            'proposer_book_id, receiver_book_id, '
            'status, created_at, '
            'proposer_confirmed_at, receiver_confirmed_at',
          )
          .or(
            'proposer_id.eq.${user.id},receiver_id.eq.${user.id}',
          )
          .order('created_at', ascending: false);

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
          .expand((request) => [
                request['proposer_book_id'].toString(),
                request['receiver_book_id'].toString(),
              ])
          .toSet()
          .toList();

      final memberIds = loadedRequests
          .expand((request) => [
                request['proposer_id'].toString(),
                request['receiver_id'].toString(),
              ])
          .toSet()
          .toList();

      final books = await supabase
          .from('books')
          .select('id, title, author')
          .inFilter('id', bookIds);

      final profiles = await supabase.rpc(
        'get_profile_names',
        params: {
          'p_user_ids': memberIds,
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
        final proposerBook =
            bookMap[request['proposer_book_id'].toString()];

        final receiverBook =
            bookMap[request['receiver_book_id'].toString()];

        final proposer =
            profileMap[request['proposer_id'].toString()];

        final receiver =
            profileMap[request['receiver_id'].toString()];

        request['proposer_name'] =
            proposer?['full_name'] ?? 'Unknown Member';

        request['receiver_name'] =
            receiver?['full_name'] ?? 'Unknown Member';

        request['proposer_book_title'] =
            proposerBook?['title'] ?? 'Unknown Book';

        request['proposer_book_author'] =
            proposerBook?['author'] ?? 'Unknown Author';

        request['receiver_book_title'] =
            receiverBook?['title'] ?? 'Unknown Book';

        request['receiver_book_author'] =
            receiverBook?['author'] ?? 'Unknown Author';
      }

      if (!mounted) return;

      setState(() {
        requests = loadedRequests;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load exchanges: $error'),
        ),
      );
    }
  }

  Future<void> _updateStatus(
    String requestId,
    String newStatus,
  ) async {
    setState(() => processingIds.add(requestId));

    try {
      await supabase
          .from('exchange_requests')
          .update({'status': newStatus})
          .eq('id', requestId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus == 'accepted'
                ? 'Exchange request accepted!'
                : 'Exchange request rejected.',
          ),
        ),
      );

      await _loadRequests();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update exchange: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => processingIds.remove(requestId));
      }
    }
  }

  Future<void> _confirmExchange(
    String requestId,
  ) async {
    setState(() => processingIds.add(requestId));

    try {
      final message = await supabase.rpc(
        'confirm_book_exchange',
        params: {
          'p_exchange_id': requestId,
        },
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message.toString()),
          duration: const Duration(seconds: 4),
        ),
      );

      await _loadRequests();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to confirm exchange: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => processingIds.remove(requestId));
      }
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'accepted':
        return Colors.green;
      case 'completed':
        return Colors.blue;
      case 'rejected':
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  Widget _buildBookDetails(
    String label,
    String title,
    String author,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.softLavender,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryPurple,
              fontSize: 15,
            ),
          ),
          Text(
            'by $author',
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestCard(
    Map<String, dynamic> request,
  ) {
    final user = supabase.auth.currentUser!;
    final requestId = request['id'].toString();
    final status = request['status'].toString();

    final isProposer =
        request['proposer_id'].toString() == user.id;

    final isReceiver = !isProposer;
    final isProcessing = processingIds.contains(requestId);

    final proposerConfirmed =
        request['proposer_confirmed_at'] != null;

    final receiverConfirmed =
        request['receiver_confirmed_at'] != null;

    final myConfirmation = isProposer
        ? proposerConfirmed
        : receiverConfirmed;

    final requestDate = request['created_at'] == null
        ? 'Date unavailable'
        : DateTime.parse(
            request['created_at'].toString(),
          ).toLocal().toString().split('.').first;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 16),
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
                    Icons.swap_horiz,
                    color: AppTheme.primaryPurple,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isProposer
                        ? 'You proposed an exchange'
                        : '${request['proposer_name']} proposed an exchange',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: _statusColor(status),
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _buildBookDetails(
              'BOOK OFFERED',
              request['proposer_book_title'].toString(),
              request['proposer_book_author'].toString(),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Center(
                child: Icon(
                  Icons.swap_vert,
                  color: AppTheme.primaryPurple,
                  size: 28,
                ),
              ),
            ),
            _buildBookDetails(
              'BOOK REQUESTED',
              request['receiver_book_title'].toString(),
              request['receiver_book_author'].toString(),
            ),
            const SizedBox(height: 12),
            Text(
              'Other member: ${isProposer ? request['receiver_name'] : request['proposer_name']}',
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Requested: $requestDate',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),

            if (status == 'pending' && isReceiver) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isProcessing
                          ? null
                          : () => _updateStatus(
                                requestId,
                                'rejected',
                              ),
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isProcessing
                          ? null
                          : () => _updateStatus(
                                requestId,
                                'accepted',
                              ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            AppTheme.primaryPurple,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Accept'),
                    ),
                  ),
                ],
              ),
            ],

            if (status == 'pending' && isProposer) ...[
              const SizedBox(height: 14),
              const Text(
                'Waiting for the receiver to respond.',
                style: TextStyle(
                  color: Colors.orange,
                  fontSize: 13,
                ),
              ),
            ],

            if (status == 'accepted') ...[
              const SizedBox(height: 16),
              const Text(
                'Both members must confirm before ownership is transferred.',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Your confirmation: ${myConfirmation ? 'Confirmed' : 'Pending'}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Other member: ${(isProposer ? receiverConfirmed : proposerConfirmed) ? 'Confirmed' : 'Pending'}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              if (!myConfirmation)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: isProcessing
                        ? null
                        : () => _confirmExchange(requestId),
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Confirm Exchange'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryPurple,
                      foregroundColor: Colors.white,
                    ),
                  ),
                )
              else
                const Text(
                  'Your confirmation has been recorded.',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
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
          'Exchange Requests',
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
                    'No exchange requests yet.',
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
