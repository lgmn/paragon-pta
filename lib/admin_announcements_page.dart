
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminAnnouncementsPage extends StatefulWidget {
  const AdminAnnouncementsPage({super.key});

  @override
  State<AdminAnnouncementsPage> createState() =>
      _AdminAnnouncementsPageState();
}

class _AdminAnnouncementsPageState
    extends State<AdminAnnouncementsPage> {
  final supabase = Supabase.instance.client;

  static const navy = Color(0xFF10294B);

  List<Map<String, dynamic>> announcements = [];
  bool isLoading = true;
  bool isSaving = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadAnnouncements();
  }

  Future<void> loadAnnouncements() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await supabase
          .from('announcements')
          .select()
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        announcements = List<Map<String, dynamic>>.from(data);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Unable to load announcements.';
        isLoading = false;
      });
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> openAnnouncementEditor(
      [Map<String, dynamic>? announcement]) async {
    final formKey = GlobalKey<FormState>();

    String title = announcement?['title'] ?? '';
    String content = announcement?['content'] ?? '';
    bool published = announcement?['is_published'] ?? false;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                announcement == null
                    ? 'New Announcement'
                    : 'Edit Announcement',
              ),
              content: SizedBox(
                width: 500,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          initialValue: title,
                          decoration: const InputDecoration(
                            labelText: 'Announcement Title',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null ||
                                value.trim().isEmpty) {
                              return 'Please enter a title';
                            }
                            return null;
                          },
                          onChanged: (value) => title = value,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          initialValue: content,
                          maxLines: 6,
                          decoration: const InputDecoration(
                            labelText: 'Announcement Content',
                            border: OutlineInputBorder(),
                            alignLabelWithHint: true,
                          ),
                          validator: (value) {
                            if (value == null ||
                                value.trim().isEmpty) {
                              return 'Please enter content';
                            }
                            return null;
                          },
                          onChanged: (value) => content = value,
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile(
                          title: const Text('Publish Announcement'),
                          subtitle: const Text(
                            'Make it visible to parents',
                          ),
                          value: published,
                          onChanged: (value) {
                            setDialogState(() {
                              published = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;

                    Navigator.pop(dialogContext, {
                      'title': title.trim(),
                      'content': content.trim(),
                      'is_published': published,
                    });
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null || !mounted) return;

    setState(() => isSaving = true);

    try {
      if (announcement == null) {
        await supabase
            .from('announcements')
            .insert(result)
            .select('id')
            .single();
      } else {
        await supabase
            .from('announcements')
            .update(result)
            .eq('id', announcement['id'])
            .select('id')
            .single();
      }

      showMessage('Announcement saved successfully');
      if (mounted) await loadAnnouncements();
    } catch (e) {
      showMessage('Unable to save announcement.');
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  Future<void> deleteAnnouncement(
      Map<String, dynamic> announcement) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Announcement'),
        content: const Text(
          'Are you sure? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => isSaving = true);

    try {
      await supabase
          .from('announcements')
          .delete()
          .eq('id', announcement['id'])
          .select('id')
          .single();

      showMessage('Announcement deleted');
      if (mounted) await loadAnnouncements();
    } catch (e) {
      showMessage('Unable to delete announcement.');
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final publishedCount = announcements
        .where((item) => item['is_published'] == true)
        .length;

    final draftCount = announcements.length - publishedCount;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        title: const Text('Manage Announcements'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: isLoading || isSaving
                ? null
                : loadAnnouncements,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        onPressed: isLoading || isSaving
            ? null
            : () => openAnnouncementEditor(),
        icon: const Icon(Icons.add),
        label: const Text('New Announcement'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(child: Text(errorMessage!))
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 1000,
                    ),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        20, 20, 20, 100,
                      ),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: summaryCard(
                                'Total',
                                announcements.length,
                                Icons.campaign,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: summaryCard(
                                'Published',
                                publishedCount,
                                Icons.check_circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: summaryCard(
                                'Drafts',
                                draftCount,
                                Icons.edit_note,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        if (isSaving)
                          const LinearProgressIndicator(),
                        if (announcements.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(40),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.campaign_outlined,
                                  size: 70,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 16),
                                Text('No announcements yet'),
                                SizedBox(height: 8),
                                Text(
                                  'Create your first announcement.',
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ...announcements.map((item) {
                          final published =
                              item['is_published'] == true;

                          return Card(
                            color: Colors.white,
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item['title'] ?? '',
                                          style: const TextStyle(
                                            fontSize: 19,
                                            fontWeight: FontWeight.bold,
                                            color: navy,
                                          ),
                                        ),
                                      ),
                                      Chip(
                                        label: Text(
                                          published
                                              ? 'Published'
                                              : 'Draft',
                                        ),
                                        backgroundColor: published
                                            ? Colors.green.shade100
                                            : Colors.orange.shade100,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(item['content'] ?? ''),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.end,
                                    children: [
                                      TextButton.icon(
                                        onPressed: isSaving
                                            ? null
                                            : () =>
                                                openAnnouncementEditor(
                                                  item,
                                                ),
                                        icon: const Icon(Icons.edit),
                                        label: const Text('Edit'),
                                      ),
                                      TextButton.icon(
                                        onPressed: isSaving
                                            ? null
                                            : () =>
                                                deleteAnnouncement(item),
                                        icon: const Icon(
                                          Icons.delete_outline,
                                        ),
                                        label: const Text('Delete'),
                                        style: TextButton.styleFrom(
                                          foregroundColor: Colors.red,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget summaryCard(String label, int count, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 18,
        horizontal: 8,
      ),
      decoration: BoxDecoration(
        color: navy,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 26),
          const SizedBox(height: 8),
          Text(
            '$count',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
