
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminDonationsPage extends StatefulWidget {
  const AdminDonationsPage({super.key});

  @override
  State<AdminDonationsPage> createState() =>
      _AdminDonationsPageState();
}

class _AdminDonationsPageState
    extends State<AdminDonationsPage> {
  final supabase = Supabase.instance.client;

  static const navy = Color(0xFF10294B);

  List<Map<String, dynamic>> donations = [];

  bool isLoading = true;
  String? errorMessage;
  String selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    loadDonations();
  }

  Future<void> loadDonations() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await supabase
    .from('donations')
    .select('''
      *,
      parent:profiles!parent_id(full_name),
      campaign:donation_campaigns!campaign_id(title)
    ''')
    .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        donations = List<Map<String, dynamic>>.from(data);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }
Future<void> viewReceipt(String path) async {
  try {
    final signedUrl = await supabase.storage
        .from('donation-receipts')
        .createSignedUrl(path, 300);

    final opened = await launchUrl(
      Uri.parse(signedUrl),
      mode: LaunchMode.externalApplication,
      webOnlyWindowName: '_blank',
    );

    if (!opened) {
      throw Exception('Unable to open receipt.');
    }
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Unable to open receipt: $e'),
      ),
    );
  }
}

Future<void> reviewDonation(
  Map<String, dynamic> donation,
  String newStatus,
) async {
  final noteController = TextEditingController();
  final isApproval = newStatus == 'approved';

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(
        isApproval
            ? 'Approve Donation'
            : 'Reject Donation',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isApproval
                ? 'Have you verified the payment receipt '
                  'and confirmed the payment?'
                : 'Please enter the reason for rejection.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: noteController,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: isApproval
                  ? 'Admin Note (Optional)'
                  : 'Rejection Reason',
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(dialogContext, false);
          },
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: isApproval
                ? Colors.green
                : Colors.red,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            if (!isApproval &&
                noteController.text.trim().isEmpty) {
              return;
            }

            Navigator.pop(dialogContext, true);
          },
          child: Text(
            isApproval ? 'Approve' : 'Reject',
          ),
        ),
      ],
    ),
  );

  final adminNote = noteController.text.trim();

  if (confirmed != true || !mounted) return;

  try {
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception('Please log in again.');
    }

    final updated = await supabase
        .from('donations')
        .update({
          'status': newStatus,
          'reviewed_by': user.id,
          'reviewed_at':
              DateTime.now().toUtc().toIso8601String(),
          'admin_note': adminNote,
        })
        .eq('id', donation['id'])
        .eq('status', 'pending')
        .select('id');

    if (updated.isEmpty) {
      throw Exception(
        'Donation already reviewed or permission denied.',
      );
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isApproval
            ? Colors.green
            : Colors.red,
        content: Text(
          'Donation $newStatus successfully!',
        ),
      ),
    );

    await loadDonations();
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Review failed: $e'),
      ),
    );
  }
}
  int countStatus(String status) {
    return donations
        .where((d) => d['status'] == status)
        .length;
  }

  Color statusColor(String status) {
    switch (status) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  Widget summaryCard(String label, String status) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Text(
                countStatus(status).toString(),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: statusColor(status),
                ),
              ),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }

  Widget donationCard(Map<String, dynamic> donation) {
    final status =
        donation['status']?.toString() ?? 'pending';

    final amount =
        double.tryParse(donation['amount'].toString()) ?? 0;

    final reference =
        donation['transaction_reference']?.toString() ?? '-';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '\$${amount.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                ),
                Chip(
                  label: Text(status.toUpperCase()),
                  backgroundColor:
                      statusColor(status).withAlpha(30),
                  labelStyle: TextStyle(
                    color: statusColor(status),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Transaction: $reference'),
            const SizedBox(height: 8),
            Text(
  'Parent: ${donation['parent']?['full_name'] ?? 'Unknown parent'}',
),
            const SizedBox(height: 8),
           Text(
  'Campaign: ${donation['campaign']?['title'] ?? 'Unknown campaign'}',
),
            const SizedBox(height: 8),
            Text('Submitted: ${donation['created_at']}'),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  donation['receipt_url'] != null
                      ? Icons.check_circle
                      : Icons.warning,
                  color: donation['receipt_url'] != null
                      ? Colors.green
                      : Colors.orange,
                ),
                const SizedBox(width: 8),
                Text(
                  donation['receipt_url'] != null
                      ? 'Receipt attached'
                      : 'No receipt attached',
                ),
              ],
            ),
           if (donation['receipt_url'] != null &&
    status != 'rejected') ...[
  const SizedBox(height: 12),
  SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: () {
        viewReceipt(
          donation['receipt_url'].toString(),
        );
      },
      icon: const Icon(Icons.receipt_long),
      label: const Text('View Payment Receipt'),
    ),
  ),
],
            if (status == 'pending') ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
  style: ElevatedButton.styleFrom(
    backgroundColor: Colors.green,
    foregroundColor: Colors.white,
  ),
  onPressed: () {
    reviewDonation(donation, 'approved');
  },
  icon: const Icon(Icons.check),
  label: const Text('Approve'),
),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
  style: OutlinedButton.styleFrom(
    foregroundColor: Colors.red,
  ),
  onPressed: () {
    reviewDonation(donation, 'rejected');
  },
  icon: const Icon(Icons.close),
  label: const Text('Reject'),
),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredDonations = selectedFilter == 'all'
        ? donations
        : donations
            .where((d) => d['status'] == selectedFilter)
            .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Donation Management'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: isLoading ? null : loadDonations,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(errorMessage!),
                        TextButton(
                          onPressed: loadDonations,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadDonations,
                  child: ListView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    children: [
                      const Text(
                        'Donation Overview',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          summaryCard('Pending', 'pending'),
                          summaryCard('Approved', 'approved'),
                          summaryCard('Rejected', 'rejected'),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final filter in [
                            'all',
                            'pending',
                            'approved',
                            'rejected',
                          ])
                            ChoiceChip(
                              label: Text(
                                filter[0].toUpperCase() +
                                    filter.substring(1),
                              ),
                              selected:
                                  selectedFilter == filter,
                              onSelected: (selected) {
                                setState(() {
                                  selectedFilter = filter;
                                });
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      if (filteredDonations.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(30),
                            child: Text('No donations found.'),
                          ),
                        ),
                      ...filteredDonations.map(donationCard),
                    ],
                  ),
                ),
    );
  }
}
