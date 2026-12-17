
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'parent_donation_history_page.dart';

class ParentDonationsPage extends StatefulWidget {
  const ParentDonationsPage({super.key});

  @override
  State<ParentDonationsPage> createState() =>
      _ParentDonationsPageState();
}

class _ParentDonationsPageState
    extends State<ParentDonationsPage> {
  final supabase = Supabase.instance.client;

  static const navy = Color(0xFF10294B);

  List<Map<String, dynamic>> campaigns = [];
  bool isLoading = true;
  bool loadFailed = false;

  @override
  void initState() {
    super.initState();
    loadCampaigns();
  }

  Future<void> loadCampaigns() async {
    setState(() {
      isLoading = true;
      loadFailed = false;
    });

    try {
      final data = await supabase.rpc(
  'get_donation_campaign_progress_v2',
);
      if (!mounted) return;

      setState(() {
        campaigns = List<Map<String, dynamic>>.from(data);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        loadFailed = true;
      });
    }
  }

  double number(dynamic value) {
    return double.tryParse(value.toString()) ?? 0;
  }

  String money(dynamic value) {
    return '\$${number(value).toStringAsFixed(2)}';
  }

  Future<void> openDonationDialog(
    Map<String, dynamic> campaign,
  ) async {
    String donationAmount = '';
    String transactionReference = '';
    String? receiptPath;
    String? receiptName;
    bool isUploading = false;
    bool isSubmitting = false;
    String? errorMessage;

    final submitted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final amount =
                double.tryParse(donationAmount.trim());

            final validAmount =
                amount != null &&
                amount.isFinite &&
                amount > 0 &&
                amount <= 9999999999.99 &&
                RegExp(r'^\d+(\.\d{1,2})?$')
                    .hasMatch(donationAmount.trim());

            final busy = isUploading || isSubmitting;

            final canSubmit =
                validAmount &&
                transactionReference.trim().isNotEmpty &&
                receiptPath != null &&
                !busy;

            return PopScope(
              canPop: !busy,
              child: AlertDialog(
                title: const Text('Make a Donation'),
                content: SingleChildScrollView(
                  child: SizedBox(
                    width: 340,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          campaign['title']?.toString() ??
                              'Campaign',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: navy,
                          ),
                        ),
                        const SizedBox(height: 20),

                        TextField(
                          enabled: !busy,
                          onChanged: (value) {
                            setDialogState(() {
                              donationAmount = value;
                            });
                          },
                          keyboardType:
                              const TextInputType
                                  .numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText:
                                'Donation Amount (USD)',
                            prefixText: '\$ ',
                            border: OutlineInputBorder(),
                          ),
                        ),

                        const SizedBox(height: 16),

                        TextField(
                          enabled: !busy,
                          onChanged: (value) {
                            setDialogState(() {
                              transactionReference = value;
                            });
                          },
                          decoration: const InputDecoration(
                            labelText:
                                'Transaction Reference',
                            border: OutlineInputBorder(),
                          ),
                        ),

                        const SizedBox(height: 16),

                        const Text(
                          'Payment Receipt',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 8),

                        OutlinedButton.icon(
                          onPressed: busy
                              ? null
                              : () async {
                                  setDialogState(() {
                                    isUploading = true;
                                    errorMessage = null;
                                  });

                                  try {
                                    final result =
                                        await FilePicker
                                            .pickFiles(
                                      type: FileType.custom,
                                      allowedExtensions: [
                                        'jpg',
                                        'jpeg',
                                        'png',
                                        'pdf',
                                      ],
                                    );

                                    if (result.isEmpty) {
                                      return;
                                    }

                                    final file = result.first;
                                    final user =
                                        supabase.auth
                                            .currentUser;

                                    if (user == null) {
                                      throw Exception(
                                        'Please log in first.',
                                      );
                                    }

                                    final bytes =
                                        await file.readAsBytes();

                                    if (bytes.isEmpty ||
                                        bytes.length >
                                            5 * 1024 * 1024) {
                                      throw Exception(
                                        'Choose a valid receipt '
                                        'no larger than 5 MB.',
                                      );
                                    }

                                    final extension = file.name
                                        .split('.')
                                        .last
                                        .toLowerCase();

                                    if (![
                                      'jpg',
                                      'jpeg',
                                      'png',
                                      'pdf',
                                    ].contains(extension)) {
                                      throw Exception(
                                        'Unsupported file type.',
                                      );
                                    }

                                    final contentType =
                                        extension == 'pdf'
                                            ? 'application/pdf'
                                            : extension == 'png'
                                                ? 'image/png'
                                                : 'image/jpeg';

                                    final path =
                                        '${user.id}/'
                                        '${DateTime.now().microsecondsSinceEpoch}'
                                        '.$extension';

                                    await supabase.storage
                                        .from(
                                          'donation-receipts',
                                        )
                                        .uploadBinary(
                                          path,
                                          bytes,
                                          fileOptions:
                                              FileOptions(
                                            contentType:
                                                contentType,
                                            upsert: false,
                                          ),
                                        );

                                    if (!context.mounted) {
                                      return;
                                    }

                                    setDialogState(() {
                                      receiptPath = path;
                                      receiptName = file.name;
                                    });
                                  } catch (e) {
                                    if (!context.mounted) {
                                      return;
                                    }

                                    setDialogState(() {
                                      errorMessage =
                                          'Upload failed: $e';
                                    });
                                  } finally {
                                    if (context.mounted) {
                                      setDialogState(() {
                                        isUploading = false;
                                      });
                                    }
                                  }
                                },
                          icon: Icon(
                            receiptPath == null
                                ? Icons.upload_file
                                : Icons.check_circle,
                          ),
                          label: Text(
                            isUploading
                                ? 'Uploading...'
                                : receiptPath == null
                                    ? 'Upload Receipt'
                                    : 'Change Receipt',
                          ),
                        ),

                        if (receiptName != null) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  receiptName!,
                                  style: const TextStyle(
                                    color: Colors.green,
                                    fontWeight:
                                        FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],

                        const SizedBox(height: 12),

                        const Text(
                          'Your donation will be reviewed '
                          'by the PTA administration.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),

                        if (errorMessage != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            errorMessage!,
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                actions: [
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => Navigator.pop(
                              dialogContext,
                              false,
                            ),
                    child: const Text('Cancel'),
                  ),

                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: navy,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: !canSubmit
                        ? null
                        : () async {
                            setDialogState(() {
                              isSubmitting = true;
                              errorMessage = null;
                            });

                            try {
                              final user =
                                  supabase.auth.currentUser;

                              if (user == null) {
                                throw Exception(
                                  'Please log in first.',
                                );
                              }

                              final campaignId =
                                  campaign['campaign_id'] ??
                                      campaign['id'];

                              if (campaignId == null) {
                                throw Exception(
                                  'Campaign ID not found.',
                                );
                              }

                              await supabase
                                  .from('donations')
                                  .insert({
                                'campaign_id': campaignId,
                                'parent_id': user.id,
                                'amount': amount,
                                'transaction_reference':
                                    transactionReference
                                        .trim(),
                                'receipt_url': receiptPath,
                                'status': 'pending',
                              });

                              if (!dialogContext.mounted) {
                                return;
                              }

                              Navigator.pop(
                                dialogContext,
                                true,
                              );
                            } catch (e) {
                              if (!context.mounted) return;

                              setDialogState(() {
                                isSubmitting = false;
                                errorMessage =
                                    'Submission failed: $e';
                              });
                            }
                          },
                    child: Text(
                      isSubmitting
                          ? 'Submitting...'
                          : 'Submit Donation',
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (submitted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.green,
          content: Text(
            'Donation submitted successfully! '
            'Awaiting PTA approval.',
          ),
        ),
      );

      await loadCampaigns();
    }
  }

  Widget campaignCard(
    Map<String, dynamic> campaign,
  ) {
    final progress =
        number(campaign['progress_percentage']);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.volunteer_activism,
              color: navy,
              size: 36,
            ),

            const SizedBox(height: 12),

            Text(
              campaign['title']?.toString() ?? 'Campaign',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Text('Collected'),
                      Text(
                        money(campaign['collected_amount']),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Text('Target'),
                      Text(
                        money(campaign['target_amount']),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            LinearProgressIndicator(
              value: (progress / 100)
                  .clamp(0.0, 1.0)
                  .toDouble(),
              minHeight: 10,
              backgroundColor: Colors.grey.shade200,
              color: Colors.green,
              borderRadius: BorderRadius.circular(10),
            ),

            const SizedBox(height: 10),

            Text(
              '${progress.toStringAsFixed(1)}% achieved',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              '${campaign['total_contributors'] ?? 0}'
              ' contributors',
            ),

            const SizedBox(height: 8),

            Text(
              'Remaining: '
              '${money(campaign['remaining_amount'])}',
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                ),
                onPressed: campaign['is_active'] == true
    ? () => openDonationDialog(campaign)
    : null,
icon: Icon(
  campaign['is_active'] == true
      ? Icons.favorite
      : Icons.lock,
),
label: Text(
  campaign['is_active'] == true
      ? 'Donate Now'
      : 'Campaign Closed',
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
        title: const Text('Donations'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        actions: [
  IconButton(
    icon: const Icon(Icons.history),
    tooltip: 'My Donation History',
    onPressed: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              const ParentDonationHistoryPage(),
        ),
      );
    },
  ),
  IconButton(
    onPressed: isLoading ? null : loadCampaigns,
    icon: const Icon(Icons.refresh),
  ),
],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : loadFailed
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Unable to load campaigns.',
                      ),
                      TextButton(
                        onPressed: loadCampaigns,
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadCampaigns,
                  child: ListView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    children: [
                      const Text(
                        'Together, we make a difference.',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Support our PTA charity campaigns '
                        'and community projects.',
                      ),

                      const SizedBox(height: 24),

                      const Text(
                        'Donation Campaigns',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 16),

                      if (campaigns.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(30),
                          child: Center(
                            child: Text(
                              'No donation campaigns available.',
                            ),
                          ),
                        ),

                      ...campaigns.map(campaignCard),
                    ],
                  ),
                ),
    );
  }
}
