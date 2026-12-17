import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';

class AdminDonationCampaignsPage extends StatefulWidget {
  const AdminDonationCampaignsPage({super.key});

  @override
  State<AdminDonationCampaignsPage> createState() =>
      _AdminDonationCampaignsPageState();
}

class _AdminDonationCampaignsPageState
    extends State<AdminDonationCampaignsPage> {
  final supabase = Supabase.instance.client;

  static const navy = Color(0xFF10294B);

  List<Map<String, dynamic>> campaigns = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadCampaigns();
  }

  Future<void> loadCampaigns() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await supabase
          .from('donation_campaigns')
          .select()
          .order('start_date', ascending: false);

      if (!mounted) return;

      setState(() {
        campaigns = List<Map<String, dynamic>>.from(data);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Widget campaignCard(Map<String, dynamic> campaign) {
    final published = campaign['is_published'] == true;
    final active = campaign['is_active'] == true;
    final target = (campaign['target_amount'] as num?) ?? 0;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    campaign['title'] ?? '',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                ),
                Chip(
                  label: Text(published ? 'Published' : 'Draft'),
                  backgroundColor: published
                      ? Colors.green.shade100
                      : Colors.orange.shade100,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(campaign['description'] ?? ''),
            const SizedBox(height: 16),
            const Text('Campaign Target'),
            Text(
              '\$${target.toStringAsFixed(2)}',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            const SizedBox(height: 12),
            Text('Start date: ${campaign['start_date']}'),
            Text('End date: ${campaign['end_date'] ?? 'Not set'}'),
            const SizedBox(height: 12),
            Text(
              active ? 'Active campaign' : 'Closed campaign',
              style: TextStyle(
                color: active ? Colors.green : Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: campaign['is_published'] == true
                      ? Colors.orange
                      : Colors.green,
                ),
                onPressed: () async {
                  try {
                    final newStatus = campaign['is_published'] != true;

                    await Supabase.instance.client
                        .from('donation_campaigns')
                        .update({'is_published': newStatus})
                        .eq('id', campaign['id'])
                        .select('id')
                        .single();

                    if (!mounted) return;

                    loadCampaigns();

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          newStatus
                              ? 'Campaign published successfully!'
                              : 'Campaign unpublished successfully!',
                        ),
                      ),
                    );
                  } catch (e) {
                    if (!mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to update campaign: $e')),
                    );
                  }
                },
                icon: Icon(
                  campaign['is_published'] == true
                      ? Icons.visibility_off
                      : Icons.visibility,
                ),
                label: Text(
                  campaign['is_published'] == true
                      ? 'Unpublish Campaign'
                      : 'Publish Campaign',
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => editCampaign(campaign),
                icon: const Icon(Icons.edit),
                label: const Text('Edit Campaign'),
                style: OutlinedButton.styleFrom(foregroundColor: navy),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  try {
                    await Supabase.instance.client
                        .from('donation_campaigns')
                        .update({'is_active': !active})
                        .eq('id', campaign['id'])
                        .select('id')
                        .single();

                    if (!mounted) return;
                    await loadCampaigns();

                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          active
                              ? 'Campaign closed successfully'
                              : 'Campaign reopened successfully',
                        ),
                      ),
                    );
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to update campaign: $e')),
                    );
                  }
                },
                icon: Icon(active ? Icons.lock : Icons.lock_open),
                label: Text(active ? 'Close Campaign' : 'Reopen Campaign'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: active ? Colors.red : Colors.green,
                ),
              ),
            ),
            const SizedBox(height: 8),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text('Delete Campaign'),
                      content: const Text(
                        'Are you sure you want to permanently delete this campaign?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext, true),
                          child: const Text(
                            'Delete',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  );

                  if (confirmed != true || !mounted) return;

                  try {
                    await supabase
                        .from('donation_campaigns')
                        .delete()
                        .eq('id', campaign['id'])
                        .select('id')
                        .single();

                    if (!mounted) return;

                    await loadCampaigns();

                    if (!mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Campaign deleted successfully'),
                      ),
                    );
                  } catch (e) {
                    if (!mounted) return;

                    await showDialog<void>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Cannot Delete Campaign'),
                        content: Text(
                          e is PostgrestException && e.code == '23503'
                              ? 'This campaign contains donation records and cannot be deleted.\n\nYou can close or unpublish the campaign instead.'
                              : 'Unable to delete this campaign. Please try again or contact the administrator.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('OK'),
                          ),
                        ],
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete Campaign'),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> editCampaign(Map<String, dynamic> campaign) async {
    String title = campaign['title'] ?? '';
    String description = campaign['description'] ?? '';
    String target = campaign['target_amount'].toString();
    String? error;
    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Campaign'),
              content: SizedBox(
                width: 450,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        initialValue: title,
                        enabled: !saving,
                        decoration: const InputDecoration(
                          labelText: 'Campaign Title',
                        ),
                        onChanged: (value) => title = value,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        initialValue: description,
                        enabled: !saving,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                        ),
                        onChanged: (value) => description = value,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        initialValue: target,
                        enabled: !saving,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Target Amount (USD)',
                        ),
                        onChanged: (value) => target = value,
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 12),
                        Text(error!, style: const TextStyle(color: Colors.red)),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final amount = double.tryParse(target.trim());

                          if (title.trim().isEmpty ||
                              amount == null ||
                              !amount.isFinite ||
                              amount <= 0) {
                            setDialogState(() {
                              error = 'Enter a valid title and target amount.';
                            });
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                            error = null;
                          });

                          try {
                            await Supabase.instance.client
                                .from('donation_campaigns')
                                .update({
                                  'title': title.trim(),
                                  'description': description.trim(),
                                  'target_amount': amount,
                                })
                                .eq('id', campaign['id'])
                                .select('id')
                                .single();

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }

                            if (mounted) {
                              loadCampaigns();
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Campaign updated successfully!',
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            if (!dialogContext.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = 'Unable to update campaign: $e';
                            });
                          }
                        },
                  child: Text(saving ? 'Saving...' : 'Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> createCampaign() async {
    String title = '';
    String description = '';
    String target = '';
    String accountHolder = '';
    String paymentLink = '';
    String paymentInstructions = '';
    String? paymentQrUrl;
    bool uploadingQr = false;
    String? error;
    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Create New Campaign'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Campaign Title',
                      ),
                      onChanged: (value) => title = value,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Description',
                      ),
                      maxLines: 3,
                      onChanged: (value) => description = value,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Target Amount (USD)',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (value) => target = value,
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Account Holder Name',
                      ),
                      onChanged: (value) => accountHolder = value,
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Payment Link',
                        hintText: 'https://...',
                      ),
                      keyboardType: TextInputType.url,
                      onChanged: (value) => paymentLink = value,
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Payment Instructions',
                      ),
                      maxLines: 3,
                      onChanged: (value) => paymentInstructions = value,
                    ),
                    const SizedBox(height: 16),

                    const Text(
                      'Payment QR Code',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 8),

                    if (paymentQrUrl != null)
                      Image.network(
                        paymentQrUrl!,
                        height: 180,
                        fit: BoxFit.contain,
                      ),

                    OutlinedButton.icon(
                      onPressed: uploadingQr || saving
                          ? null
                          : () async {
                              try {
                                setDialogState(() {
                                  uploadingQr = true;
                                  error = null;
                                });

                                final result = await FilePicker.pickFiles(
                                  type: FileType.custom,
                                  allowedExtensions: ['png', 'jpg', 'jpeg'],
                                );

                                if (result.isEmpty) return;

                                final file = result.first;
                                final bytes = await file.readAsBytes();

                                if (bytes.length > 5 * 1024 * 1024) {
                                  throw Exception(
                                    'QR image must be under 5 MB.',
                                  );
                                }

                                final extension = file.name
                                    .split('.')
                                    .last
                                    .toLowerCase();

                                final path =
                                    'qr_${DateTime.now().microsecondsSinceEpoch}.$extension';

                                await supabase.storage
                                    .from('campaign-payment-qr')
                                    .uploadBinary(
                                      path,
                                      bytes,
                                      fileOptions: FileOptions(
                                        contentType: extension == 'png'
                                            ? 'image/png'
                                            : 'image/jpeg',
                                        upsert: false,
                                      ),
                                    );

                                if (!context.mounted) return;

                                setDialogState(() {
                                  paymentQrUrl = supabase.storage
                                      .from('campaign-payment-qr')
                                      .getPublicUrl(path);
                                });
                              } catch (e) {
                                if (context.mounted) {
                                  setDialogState(() {
                                    error = 'QR upload failed: $e';
                                  });
                                }
                              } finally {
                                if (context.mounted) {
                                  setDialogState(() {
                                    uploadingQr = false;
                                  });
                                }
                              }
                            },
                      icon: const Icon(Icons.qr_code),
                      label: Text(
                        uploadingQr ? 'Uploading...' : 'Upload Payment QR Code',
                      ),
                    ),

                    const SizedBox(height: 12),
                    if (error != null)
                      Text(error!, style: const TextStyle(color: Colors.red)),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: (saving || uploadingQr) ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: (saving || uploadingQr)
                      ? null
                      : () async {
                          final amount = double.tryParse(target.trim());

                          if (title.trim().isEmpty ||
                              amount == null ||
                              !amount.isFinite ||
                              amount <= 0) {
                            setDialogState(() {
                              error = 'Enter a valid title and target amount.';
                            });
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                            error = null;
                          });

                          try {
                            await Supabase.instance.client
                                .from('donation_campaigns')
                                .insert({
                                  'title': title.trim(),
                                  'description': description.trim(),
                                  'target_amount': amount,
                                  'is_published': false,
                                  'is_active': true,
                                  'account_holder': accountHolder.trim(),
                                  'payment_link': paymentLink.trim(),
                                  'payment_instructions': paymentInstructions
                                      .trim(),
                                  'payment_qr_url': paymentQrUrl,
                                });

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }

                            if (!mounted) return;

                            loadCampaigns();

                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text('Campaign created successfully!'),
                              ),
                            );
                          } catch (e) {
                            if (!dialogContext.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = 'Failed to create campaign: $e';
                            });
                          }
                        },
                  child: Text(saving ? 'Creating...' : 'Create Campaign'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        onPressed: createCampaign,
        icon: const Icon(Icons.add),
        label: const Text('Create Campaign'),
      ),
      appBar: AppBar(
        title: const Text('Campaign Management'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: isLoading ? null : loadCampaigns,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
          ? Center(child: Text(errorMessage!))
          : campaigns.isEmpty
          ? const Center(child: Text('No campaigns found.'))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Donation Campaigns',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 16),
                ...campaigns.map(campaignCard),
              ],
            ),
    );
  }
}
