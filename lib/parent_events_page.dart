import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ParentEventsPage extends StatefulWidget {
  const ParentEventsPage({super.key});

  @override
  State<ParentEventsPage> createState() =>
      _ParentEventsPageState();
}

class _ParentEventsPageState extends State<ParentEventsPage> {
  final supabase = Supabase.instance.client;

  static const navy = Color(0xFF10294B);

  List<Map<String, dynamic>> events = [];
  bool isLoading = true;
  String? errorMessage;

  final Set<String> processingEvents = {};

  @override
  void initState() {
    super.initState();
    loadEvents();
  }

  Future<void> loadEvents() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await supabase
          .from('events')
          .select()
          .eq('is_published', true)
          .gte(
            'event_date',
            DateTime.now().toUtc().toIso8601String(),
          )
          .order('event_date', ascending: true);

      final loadedEvents =
          List<Map<String, dynamic>>.from(data);

      for (final event in loadedEvents) {
        final summary = await supabase
            .rpc(
              'get_event_registration_summary',
              params: {
                'p_event_id': event['id'],
              },
            )
            .single();

        event['registered_count'] =
            summary['registered_count'];

        event['is_registered'] =
            summary['is_registered'];
      }

      if (!mounted) return;

      setState(() {
        events = loadedEvents;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage =
            'Unable to load events. Please try again.';
        isLoading = false;
      });

      debugPrint('Event loading error: $e');
    }
  }

  Future<void> changeRegistration(
    Map<String, dynamic> event,
  ) async {
    final eventId = event['id'].toString();
    final isRegistered = event['is_registered'] == true;

    if (processingEvents.contains(eventId)) return;

    if (isRegistered) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Cancel Registration'),
          content: Text(
            'Are you sure you want to cancel your '
            'registration for ${event['title']}?',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, false),
              child: const Text('Keep Registration'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, true),
              child: const Text('Yes, Cancel'),
            ),
          ],
        ),
      );

      if (confirmed != true || !mounted) return;
    }

    if (!mounted ||
        processingEvents.contains(eventId)) return;

    setState(() {
      processingEvents.add(eventId);
    });

    try {
      await supabase.rpc(
        isRegistered
            ? 'cancel_event_registration'
            : 'register_for_event',
        params: {
          'p_event_id': eventId,
        },
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.green,
          content: Text(
            isRegistered
                ? 'Registration cancelled successfully.'
                : 'You have successfully registered!',
          ),
        ),
      );

      await loadEvents();
    } catch (e) {
      if (!mounted) return;

      debugPrint('Registration error: $e');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          content: Text(
            e is PostgrestException && e.code == 'P0001'
                ? e.message
                : 'Unable to update registration. '
                    'Please try again.',
          ),
        ),
      );

      await loadEvents();
    } finally {
      if (mounted) {
        setState(() {
          processingEvents.remove(eventId);
        });
      }
    }
  }

  String formatDate(String value) {
    final date = DateTime.parse(value).toLocal();

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/${date.year} - $hour:$minute';
  }

  Widget eventInfo(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, color: navy, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  Widget eventCard(Map<String, dynamic> event) {
    final eventId = event['id'].toString();

    final int registeredCount =
        (event['registered_count'] as num).toInt();

    final int? maxParticipants =
        (event['max_participants'] as num?)?.toInt();

    final bool isRegistered =
        event['is_registered'] == true;

    final bool isProcessing =
        processingEvents.contains(eventId);

    final bool isFull =
        maxParticipants != null &&
        registeredCount >= maxParticipants;

    final int? availablePlaces = maxParticipants == null
        ? null
        : (maxParticipants - registeredCount)
            .clamp(0, maxParticipants)
            .toInt();

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: navy,
                  child: Icon(
                    Icons.calendar_month,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    event['title'] ?? '',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                ),
                if (isRegistered)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Registered',
                      style: TextStyle(
                        color: Colors.green.shade900,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 16),

            Text(event['description'] ?? ''),

            const SizedBox(height: 12),

            eventInfo(
              Icons.access_time,
              formatDate(event['event_date']),
            ),

            eventInfo(
              Icons.location_on,
              event['location'] ?? '',
            ),

            eventInfo(
              Icons.people,
              maxParticipants == null
                  ? '$registeredCount registered '
                      '• Unlimited places'
                  : '$registeredCount / '
                      '$maxParticipants participants',
            ),

            if (maxParticipants != null &&
                maxParticipants > 0) ...[
              const SizedBox(height: 10),

              LinearProgressIndicator(
                value: (registeredCount / maxParticipants)
                    .clamp(0.0, 1.0)
                    .toDouble(),
                backgroundColor: Colors.grey.shade200,
                color: isFull ? Colors.red : navy,
                minHeight: 7,
              ),

              const SizedBox(height: 8),

              Text(
                isFull
                    ? 'Event is full'
                    : '$availablePlaces places available',
                style: TextStyle(
                  color: isFull
                      ? Colors.red
                      : Colors.green.shade700,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],

            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      isRegistered ? Colors.red : navy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: isProcessing ||
                        (isFull && !isRegistered)
                    ? null
                    : () => changeRegistration(event),
                icon: isProcessing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : Icon(
                        isRegistered
                            ? Icons.person_remove
                            : Icons.person_add,
                      ),
                label: Text(
                  isProcessing
                      ? 'Please wait...'
                      : isRegistered
                          ? 'Cancel Registration'
                          : isFull
                              ? 'Event Full'
                              : 'Register for Event',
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
      backgroundColor: const Color(0xFFF2F4F8),
      appBar: AppBar(
        title: const Text('Upcoming Events'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: isLoading ||
                    processingEvents.isNotEmpty
                ? null
                : loadEvents,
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
                      Text(errorMessage!),
                      TextButton(
                        onPressed: loadEvents,
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () async {
                    if (processingEvents.isEmpty) {
                      await loadEvents();
                    }
                  },
                  child: ListView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    children: [
                      const Text(
                        'PTA Events',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Connect, participate and enjoy.',
                      ),
                      const SizedBox(height: 24),
                      if (events.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(40),
                          child: Column(
                            children: [
                              Icon(
                                Icons.event_busy,
                                size: 60,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 16),
                              Text('No upcoming events yet.'),
                            ],
                          ),
                        ),
                      ...events.map(eventCard),
                    ],
                  ),
                ),
    );
  }
}