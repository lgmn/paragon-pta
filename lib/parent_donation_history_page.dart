
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ParentDonationHistoryPage extends StatefulWidget {
  const ParentDonationHistoryPage({super.key});

  @override
  State<ParentDonationHistoryPage> createState() =>
      _ParentDonationHistoryPageState();
}

class _ParentDonationHistoryPageState
    extends State<ParentDonationHistoryPage> {
  final supabase = Supabase.instance.client;

  static const navy = Color(0xFF10294B);

  List<Map<String, dynamic>> donations = [];

  bool isLoading = true;
  String? errorMessage;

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
      final user = supabase.auth.currentUser;

      if (user == null) {
        throw Exception('Please log in first.');
      }

      final data = await supabase
          .from('donations')
          .select('''
            id,
            amount,
            status,
            transaction_reference,
            admin_note,
            created_at,
            campaign:donation_campaigns!campaign_id(title)
          ''')
          .eq('parent_id', user.id)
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

  double number(dynamic value) {
    return double.tryParse(value.toString()) ?? 0;
  }

  double get approvedTotal {
    return donations
        .where((d) => d['status'] == 'approved')
        .fold<double>(
          0,
          (total, d) => total + number(d['amount']),
        );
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

  String formatDate(dynamic value) {
    final date = DateTime.tryParse(value.toString());

    if (date == null) return '-';

    final local = date.toUtc().add(
      const Duration(hours: 7),
    );

    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');

    return '$day/$month/${local.year} $hour:$minute';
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
                  fontSize: 26,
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

    final note =
        donation['admin_note']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '\$${number(donation['amount']).toStringAsFixed(2)}',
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
            Text(
              donation['campaign']?['title'] ??
                  'Donation Campaign',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Transaction: ${donation['transaction_reference'] ?? '-'}',
            ),
            const SizedBox(height: 8),
            Text(
              'Submitted: ${formatDate(donation['created_at'])}',
            ),
            const SizedBox(height: 12),

            if (status == 'pending')
              const Text(
                'Your donation is awaiting PTA approval.',
                style: TextStyle(color: Colors.orange),
              ),

            if (status == 'approved')
              const Text(
                'Thank you for your contribution!',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),

            if (status == 'rejected')
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  note.isEmpty
                      ? 'Please contact the PTA administrator.'
                      : 'Rejection reason: $note',
                  style: const TextStyle(
                    color: Colors.red,
                  ),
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
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('My Donation History'),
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
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Unable to load donation history.',
                      ),
                      TextButton(
                        onPressed: loadDonations,
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadDonations,
                  child: ListView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    children: [
                      Card(
                        color: navy,
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.volunteer_activism,
                                color: Colors.white,
                                size: 40,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'My Approved Contributions',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '\$${approvedTotal.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${donations.length} submitted donations',
                                style: const TextStyle(
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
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
                      const Text(
                        'Donation History',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (donations.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(30),
                            child: Text(
                              'You have not made any donations yet.',
                            ),
                          ),
                        ),
                      ...donations.map(donationCard),
                    ],
                  ),
                ),
    );
  }
}
