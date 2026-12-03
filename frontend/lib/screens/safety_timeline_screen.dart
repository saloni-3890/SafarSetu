import 'package:flutter/material.dart';
import '../services/safety_timeline_service.dart';

class SafetyTimelineScreen extends StatefulWidget {
  const SafetyTimelineScreen({super.key});

  @override
  State<SafetyTimelineScreen> createState() => _SafetyTimelineScreenState();
}

class _SafetyTimelineScreenState extends State<SafetyTimelineScreen> {
  static const Color primaryPurple = Color(0xFF7965C1);

  List<Map<String, dynamic>> timelineEvents = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchTimeline();
  }

  Future<void> fetchTimeline() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await SafetyTimelineService.getSafetyTimeline();

      final List<dynamic> events = response['events'] ?? [];

      if (!mounted) return;

      setState(() {
        timelineEvents = events
            .map((event) => Map<String, dynamic>.from(event))
            .toList();
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage = error.toString();
        isLoading = false;
      });
    }
  }

  IconData getEventIcon(String type, String title) {
    if (type == 'sos') {
      return title.toLowerCase().contains('resolved')
          ? Icons.check_circle_outline
          : Icons.sos;
    }

    if (type == 'check_in') {
      return Icons.location_on_outlined;
    }

    if (title.toLowerCase().contains('completed')) {
      return Icons.task_alt;
    }

    if (title.toLowerCase().contains('cancelled')) {
      return Icons.cancel_outlined;
    }

    if (title.toLowerCase().contains('missed')) {
      return Icons.warning_amber_rounded;
    }

    return Icons.directions_walk;
  }

  Color getEventColor(String type, String title) {
    if (type == 'sos') {
      return title.toLowerCase().contains('resolved')
          ? Colors.green
          : Colors.red;
    }

    if (type == 'check_in') {
      return Colors.blue;
    }

    if (title.toLowerCase().contains('missed')) {
      return Colors.orange;
    }

    if (title.toLowerCase().contains('cancelled')) {
      return Colors.red;
    }

    return primaryPurple;
  }

  String formatEventTime(dynamic value) {
    if (value == null) return 'Time unavailable';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return 'Time unavailable';

    final localDate = date.toLocal();

    final hour = localDate.hour % 12 == 0 ? 12 : localDate.hour % 12;

    final minute = localDate.minute.toString().padLeft(2, '0');
    final period = localDate.hour >= 12 ? 'PM' : 'AM';

    return '${localDate.day}/${localDate.month}/${localDate.year} '
        '• $hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FC),
      appBar: AppBar(
        title: const Text(
          'Safety Timeline',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: fetchTimeline,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh timeline',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: fetchTimeline,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: primaryPurple.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.timeline, size: 38, color: primaryPurple),
                    SizedBox(height: 12),
                    Text(
                      'Your Safety Journey',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Keep track of your journeys, SOS alerts, '
                      'check-ins and important safety activities.',
                      style: TextStyle(color: Colors.black54, height: 1.5),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              const Text(
                'Recent Activities',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 20),

              if (isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child: CircularProgressIndicator(color: primaryPurple),
                  ),
                )
              else if (errorMessage != null)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 42,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Unable to load activities',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: fetchTimeline,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (timelineEvents.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child: Column(
                      children: [
                        Icon(Icons.history, size: 45, color: Colors.grey),
                        SizedBox(height: 12),
                        Text(
                          'No activities yet',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Your SOS alerts and safe journey '
                          'activities will appear here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...List.generate(timelineEvents.length, (index) {
                  final event = timelineEvents[index];

                  final title = event['title']?.toString() ?? 'Activity';
                  final description = event['description']?.toString() ?? '';
                  final type = event['type']?.toString() ?? '';

                  final color = getEventColor(type, title);
                  final icon = getEventIcon(type, title);

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: color.withOpacity(0.12),
                            child: Icon(icon, color: color),
                          ),
                          if (index != timelineEvents.length - 1)
                            Container(
                              width: 2,
                              height: 75,
                              color: Colors.grey.shade300,
                            ),
                        ],
                      ),

                      const SizedBox(width: 14),

                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 18),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                description,
                                style: const TextStyle(
                                  color: Colors.black54,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                formatEventTime(event['time']),
                                style: const TextStyle(
                                  color: primaryPurple,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
