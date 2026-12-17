
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:excel/excel.dart';

class AdminEventsPage extends StatefulWidget {
  const AdminEventsPage({super.key});

  @override
  State<AdminEventsPage> createState() =>
      _AdminEventsPageState();
}

class _AdminEventsPageState extends State<AdminEventsPage> {
  final supabase = Supabase.instance.client;

  static const navy = Color(0xFF10294B);

  List<Map<String, dynamic>> events = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadEvents();
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> loadEvents() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await supabase
          .from('events')
          .select('*, event_registrations(count)')
          .order('event_date', ascending: true);

      if (!mounted) return;

      setState(() {
        events = List<Map<String, dynamic>>.from(data);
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

  int registrationCount(Map<String, dynamic> event) {
    final registrations = event['event_registrations'];
    if (registrations is List && registrations.isNotEmpty) {
      return (registrations.first['count'] as num?)?.toInt() ?? 0;
    }
    return 0;
  }

  String formatDate(String value) {
    final date = DateTime.parse(value).toLocal();
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/${date.year} - $hour:$minute';
  }

  Future<void> eventForm([Map<String, dynamic>? event]) async {
    final title = TextEditingController(
      text: event?['title'] ?? '',
    );

    final description = TextEditingController(
      text: event?['description'] ?? '',
    );

    final location = TextEditingController(
      text: event?['location'] ?? '',
    );

    final capacity = TextEditingController(
      text: event?['max_participants']?.toString() ?? '',
    );

    DateTime eventDate = event == null
        ? DateTime.now().add(const Duration(days: 1))
        : DateTime.parse(event['event_date']).toLocal();

    bool published = event?['is_published'] ?? false;
    bool saving = false;
    String? formError;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, updateDialog) {
            return AlertDialog(
              title: Text(
                event == null ? 'New Event' : 'Edit Event',
              ),
              content: SizedBox(
                width: 450,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: title,
                        decoration: const InputDecoration(
                          labelText: 'Event Title',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: description,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: location,
                        decoration: const InputDecoration(
                          labelText: 'Location',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: capacity,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Maximum Participants',
                          helperText: 'Leave empty for unlimited',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.calendar_month),
                        title: const Text('Event Date and Time'),
                        subtitle: Text(
                          formatDate(eventDate.toIso8601String()),
                        ),
                        onTap: saving ? null : () async {
                          final now = DateTime.now();
                          final firstDate = DateTime(now.year - 5);
                          final lastDate = DateTime(now.year + 10);

                          final date = await showDatePicker(
                            context: context,
                            initialDate: eventDate,
                            firstDate: firstDate,
                            lastDate: lastDate,
                          );

                          if (date == null || !context.mounted) {
                            return;
                          }

                          final time = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay.fromDateTime(
                              eventDate,
                            ),
                          );

                          if (time == null || !context.mounted) {
                            return;
                          }

                          updateDialog(() {
                            eventDate = DateTime(
                              date.year,
                              date.month,
                              date.day,
                              time.hour,
                              time.minute,
                            );
                          });
                        },
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Publish Event'),
                        subtitle: const Text(
                          'Make this event visible to parents',
                        ),
                        value: published,
                        onChanged: saving ? null : (value) {
                          updateDialog(() {
                            published = value;
                          });
                        },
                      ),
                      if (formError != null)
                        Text(
                          formError!,
                          style: const TextStyle(color: Colors.red),
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: saving ? null : () async {
                    final limitText = capacity.text.trim();
                    final limit = int.tryParse(limitText);

                    if (title.text.trim().isEmpty ||
                        description.text.trim().isEmpty ||
                        location.text.trim().isEmpty) {
                      updateDialog(() {
                        formError = 'Please complete all required fields.';
                      });
                      return;
                    }

                    if (limitText.isNotEmpty &&
                        (limit == null || limit <= 0)) {
                      updateDialog(() {
                        formError = 'Enter a valid participant limit.';
                      });
                      return;
                    }

                    if (event != null &&
                        limit != null &&
                        limit < registrationCount(event)) {
                      updateDialog(() {
                        formError =
                            'Limit cannot be below existing registrations.';
                      });
                      return;
                    }

                    updateDialog(() {
                      saving = true;
                      formError = null;
                    });

                    final values = {
                      'title': title.text.trim(),
                      'description': description.text.trim(),
                      'location': location.text.trim(),
                      'event_date': eventDate.toUtc().toIso8601String(),
                      'max_participants': limit,
                      'is_published': published,
                    };

                    try {
                      if (event == null) {
                        await supabase.from('events').insert(values);
                      } else {
                        await supabase
                            .from('events')
                            .update(values)
                            .eq('id', event['id'])
                            .select('id')
                            .single();
                      }

                      if (!dialogContext.mounted) return;

                      Navigator.pop(dialogContext);
                      showMessage('Event saved successfully.');
                      if (mounted) await loadEvents();
                    } catch (e) {
                      if (!dialogContext.mounted) return;
                      updateDialog(() {
                        saving = false;
                        formError = e.toString();
                      });
                    }
                  },
                  child: Text(saving ? 'Saving...' : 'Save Event'),
                ),
              ],
            );
          },
        );
      },
    );

    title.dispose();
    description.dispose();
    location.dispose();
    capacity.dispose();
  }

  Future<void> deleteEvent(Map<String, dynamic> event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Event?'),
        content: Text(
          'Permanently delete "${event['title']}"? '
          'Associated registrations may also be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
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
          .from('events')
          .delete()
          .eq('id', event['id'])
          .select('id')
          .single();

      showMessage('Event deleted.');
      if (mounted) await loadEvents();
    } catch (e) {
      showMessage('Unable to delete event: $e');
    }
  }

  Future<void> viewParticipants(
    Map<String, dynamic> event,
  ) async {
    try {
      final data = await supabase
          .from('event_registrations')
          .select('parent_id, registered_at')
          .eq('event_id', event['id'])
          .order('registered_at');
          final parentIds = data
    .map((item) => item['parent_id'].toString())
    .toSet()
    .toList();

final profiles = parentIds.isEmpty
    ? <Map<String, dynamic>>[]
    : await supabase
        .from('profiles')
        .select('id, full_name, phone')
        .inFilter('id', parentIds);

final profilesById = {
  for (final profile in profiles)
    profile['id'].toString(): profile,
};

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Participants (${data.length})'),
          content: SizedBox(
            width: 450,
            child: data.isEmpty
                ? const Text('No registrations yet.')
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: data.length,
                    itemBuilder: (context, index) {
                      final item = data[index];

                      return ListTile(
                        leading: CircleAvatar(
                          child: Text('${index + 1}'),
                        ),
                        title: SelectableText(
  profilesById[item['parent_id'].toString()]?['full_name']
      ?.toString() ?? 'Unknown parent',
),
subtitle: Text(
  'Phone: ${profilesById[item['parent_id'].toString()]?['phone'] ?? 'Not available'}\n'
  'Registered: ${formatDate(item['registered_at'])}',
),
                      );
                    },
                  ),
          ),
          actions: [
  ElevatedButton.icon(
    onPressed: data.isEmpty
        ? null
        : () => exportParticipants(
              event,
              data,
              profilesById,
            ),
    icon: const Icon(Icons.download),
    label: const Text('Export to Excel'),
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFF217346),
      foregroundColor: Colors.white,
    ),
  ),
  TextButton(
    onPressed: () => Navigator.pop(context),
    child: const Text('Close'),
  ),
],
        ),
      );
    } catch (e) {
      showMessage('Unable to load participants: $e');
    }
  }
Future<void> exportParticipants(
  Map<String, dynamic> event,
  List<Map<String, dynamic>> data,
  Map<String, Map<String, dynamic>> profilesById,
) async {
  try {
    final excel = Excel.createExcel();
    final sheet = excel['Participants'];

    sheet.appendRow([
      TextCellValue('No.'),
      TextCellValue('Full Name'),
      TextCellValue('Phone Number'),
      TextCellValue('Event'),
      TextCellValue('Registration Date'),
    ]);

    for (int i = 0; i < data.length; i++) {
      final item = data[i];
      final profile =
          profilesById[item['parent_id'].toString()];

      sheet.appendRow([
        IntCellValue(i + 1),
        TextCellValue(
          profile?['full_name']?.toString() ?? '',
        ),
        TextCellValue(
          profile?['phone']?.toString() ?? '',
        ),
        TextCellValue(
          event['title']?.toString() ?? '',
        ),
        TextCellValue(
          formatDate(item['registered_at']),
        ),
      ]);
    }

    excel.setDefaultSheet('Participants');
    excel.delete('Sheet1');

    final bytes = excel.encode();

    if (bytes == null) {
      throw Exception('Unable to generate Excel file');
    }

    final fileName = (event['title'] ?? 'Event')
        .toString()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

    excel.save(fileName: '${fileName}_Participants.xlsx');

    if (mounted) {
      showMessage('Excel file generated successfully.');
    }
  } catch (e) {
    if (mounted) {
      showMessage('Unable to export participants: $e');
    }
  }
}
  Widget statCard(String label, int number, IconData icon) {
    return Expanded(
      child: Card(
        color: navy,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 20,
            horizontal: 4,
          ),
          child: Column(
            children: [
              Icon(icon, color: Colors.white),
              const SizedBox(height: 10),
              Text(
                '$number',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget eventCard(Map<String, dynamic> event) {
    final published = event['is_published'] == true;
    final count = registrationCount(event);
    final limit = event['max_participants'] as int?;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    event['title'],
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
            const SizedBox(height: 8),
            Text(event['description']),
            const SizedBox(height: 12),
            Text(
              'Date: ${formatDate(event['event_date'])}',
            ),
            const SizedBox(height: 6),
            Text('Location: ${event['location']}'),
            const SizedBox(height: 12),
            Text(
              limit == null
                  ? '$count registered / Unlimited'
                  : '$count / $limit participants',
            ),
            if (limit != null && limit > 0) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (count / limit).clamp(0.0, 1.0).toDouble(),
                color: navy,
              ),
            ],
            const Divider(height: 26),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: () => viewParticipants(event),
                  icon: const Icon(Icons.people),
                  label: const Text('Participants'),
                ),
                TextButton.icon(
                  onPressed: () => eventForm(event),
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: () => deleteEvent(event),
                  icon: const Icon(Icons.delete, color: Colors.red),
                  label: const Text(
                    'Delete',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final publishedCount = events
        .where((event) => event['is_published'] == true)
        .length;

    final totalRegistrations = events.fold<int>(
      0,
      (total, event) => total + registrationCount(event),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F9),
      appBar: AppBar(
        title: const Text('Manage Events'),
        centerTitle: true,
        backgroundColor: navy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: isLoading ? null : loadEvents,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        onPressed: () => eventForm(),
        icon: const Icon(Icons.add),
        label: const Text('New Event'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(child: Text(errorMessage!))
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 1050,
                    ),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        16, 16, 16, 100,
                      ),
                      children: [
                        Row(
                          children: [
                            statCard(
                              'Total Events',
                              events.length,
                              Icons.calendar_month,
                            ),
                            statCard(
                              'Published',
                              publishedCount,
                              Icons.check_circle,
                            ),
                            statCard(
                              'Registrations',
                              totalRegistrations,
                              Icons.people,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        if (events.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(40),
                            child: Center(
                              child: Text('No events created yet.'),
                            ),
                          ),
                        ...events.map(eventCard),
                      ],
                    ),
                  ),
                ),
    );
  }
}
