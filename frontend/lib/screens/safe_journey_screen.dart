import 'package:flutter/material.dart';
import '../services/safe_journey_service.dart';
import '../services/sms_service.dart';

class SafeJourneyScreen extends StatefulWidget {
  const SafeJourneyScreen({super.key});

  @override
  State<SafeJourneyScreen> createState() => _SafeJourneyScreenState();
}

class _SafeJourneyScreenState extends State<SafeJourneyScreen> {
  final destinationController = TextEditingController();

  DateTime? expectedArrival;

  Map<String, dynamic>? activeJourney;

  bool loading = true;
  bool actionLoading = false;

  @override
  void initState() {
    super.initState();
    loadActiveJourney();
    processMissedJourneyAlerts();
  }

  @override
  void dispose() {
    destinationController.dispose();
    super.dispose();
  }

  Future<void> loadActiveJourney() async {
    try {
      final journey = await SafeJourneyService.getActiveJourney();

      if (!mounted) return;

      setState(() {
        activeJourney = journey;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> selectArrivalTime() async {
    final now = DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
    );

    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
    );

    if (time == null) return;

    final selected = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    if (selected.isBefore(DateTime.now())) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a future arrival time.')),
      );
      return;
    }

    setState(() {
      expectedArrival = selected;
    });
  }

  Future<void> startJourney() async {
    if (destinationController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your destination.')),
      );
      return;
    }

    if (expectedArrival == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select expected arrival time.')),
      );
      return;
    }

    setState(() {
      actionLoading = true;
    });

    try {
      await SafeJourneyService.startJourney(
        destination: destinationController.text.trim(),
        expectedArrival: expectedArrival!,
      );

      if (!mounted) return;

      destinationController.clear();

      setState(() {
        expectedArrival = null;
      });

      await loadActiveJourney();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🛡️ Safe Journey started successfully!')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) {
        setState(() {
          actionLoading = false;
        });
      }
    }
  }

  Future<void> processMissedJourneyAlerts() async {
    try {
      final response = await SafeJourneyService.getPendingMissedAlerts();

      final journeys = response['journeys'] as List? ?? [];
      final contacts = response['contacts'] as List? ?? [];

      if (journeys.isEmpty || contacts.isEmpty) return;

      final smsService = SmsService();

      final permissionGranted = await smsService.requestPermission();

      if (!permissionGranted) {
        debugPrint('SMS permission not granted.');
        return;
      }

      for (final journey in journeys) {
        bool allSmsSent = true;

        for (final contact in contacts) {
          final phone = contact['phone']?.toString() ?? '';

          if (phone.trim().isEmpty) {
            allSmsSent = false;
            continue;
          }

          final sent = await smsService.sendJourneyMissedSms(
            phone: phone,
            destination: journey['destination']?.toString() ?? 'Unknown',
            expectedArrival:
                journey['expectedArrival']?.toString() ?? 'Not available',
          );

          if (!sent) {
            allSmsSent = false;
          }
        }

        if (allSmsSent) {
          final journeyId = int.tryParse(journey['id'].toString());

          if (journeyId != null) {
            await SafeJourneyService.markMissedAlertSent(journeyId);
          }
        }
      }
    } catch (e) {
      debugPrint('Missed journey SMS error: $e');
    }
  }

  Future<void> checkIn() async {
    setState(() {
      actionLoading = true;
    });

    try {
      await SafeJourneyService.checkIn();

      await loadActiveJourney();

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('✅ Check-in successful!')));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) {
        setState(() {
          actionLoading = false;
        });
      }
    }
  }

  Future<void> completeJourney() async {
    setState(() {
      actionLoading = true;
    });

    try {
      await SafeJourneyService.completeJourney();

      await loadActiveJourney();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🎉 Journey completed safely!')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) {
        setState(() {
          actionLoading = false;
        });
      }
    }
  }

  Future<void> cancelJourney() async {
    setState(() {
      actionLoading = true;
    });

    try {
      await SafeJourneyService.cancelJourney();

      await loadActiveJourney();

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Journey cancelled.')));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) {
        setState(() {
          actionLoading = false;
        });
      }
    }
  }

  String formatDateTime(dynamic value) {
    if (value == null) return 'Not available';

    final parsedDate = DateTime.tryParse(value.toString());

    if (parsedDate == null) return 'Not available';

    // Convert UTC time to device local time (IST in India)
    final date = parsedDate.toLocal();

    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '${date.day}/${date.month}/${date.year} '
        '$hour:$minute $period';
  }

  Widget buildActiveJourney() {
    final journey = activeJourney!;

    const Color primaryPurple = Color(0xFF7965C1);
    const Color darkNavy = Color(0xFF25243A);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF7965C1), Color(0xFF9B87DB)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.shield_rounded, color: Colors.white, size: 42),
                SizedBox(height: 18),
                Text(
                  'Your journey is active!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 7),
                Text(
                  'Stay safe. Remember to check in during your journey.',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.5,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Journey Details',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: darkNavy,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE5F6F0),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.circle, color: Color(0xFF36A99D), size: 9),
                    SizedBox(width: 6),
                    Text(
                      'ACTIVE',
                      style: TextStyle(
                        color: Color(0xFF238B7D),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: primaryPurple.withValues(alpha: 0.12)),
            ),
            child: Column(
              children: [
                _infoRow(
                  Icons.location_on_rounded,
                  'Destination',
                  journey['destination'] ?? 'Unknown',
                ),
                const Divider(height: 28),
                _infoRow(
                  Icons.access_time_rounded,
                  'Expected Arrival',
                  formatDateTime(journey['expectedArrival']),
                ),
                const Divider(height: 28),
                _infoRow(
                  Icons.check_circle_outline_rounded,
                  'Last Check-In',
                  formatDateTime(journey['lastCheckIn']),
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton.icon(
              onPressed: actionLoading ? null : checkIn,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                elevation: 0,
              ),
              icon: const Icon(Icons.check_circle_rounded),
              label: const Text(
                'CHECK IN',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: actionLoading ? null : completeJourney,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF238B7D),
                    side: const BorderSide(color: Color(0xFF36A99D)),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.task_alt_rounded, size: 19),
                  label: const Text('Complete'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: actionLoading ? null : cancelJourney,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFE05B6B),
                    side: const BorderSide(color: Color(0xFFE05B6B)),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 19),
                  label: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String title, String value) {
    const Color primaryPurple = Color(0xFF7965C1);
    const Color darkNavy = Color(0xFF25243A);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFF1EDFC),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: primaryPurple, size: 21),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: darkNavy,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget buildStartJourney() {
    const Color primaryPurple = Color(0xFF7965C1);
    const Color lightPurple = Color(0xFFF1EDFC);
    const Color darkNavy = Color(0xFF25243A);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),

          Center(
            child: Container(
              height: 125,
              width: 125,
              decoration: BoxDecoration(
                color: lightPurple,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: primaryPurple.withValues(alpha: 0.12),
                    blurRadius: 20,
                    spreadRadius: 3,
                  ),
                ],
              ),
              child: const Icon(
                Icons.shield_rounded,
                size: 70,
                color: primaryPurple,
              ),
            ),
          ),

          const SizedBox(height: 25),

          const Text(
            'Plan Your Safe Journey',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: darkNavy,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            'Let someone know where you are going and when you expect to arrive.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Colors.grey.shade600,
            ),
          ),

          const SizedBox(height: 32),

          const Text(
            'Journey Details',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: darkNavy,
            ),
          ),

          const SizedBox(height: 16),

          TextField(
            controller: destinationController,
            decoration: InputDecoration(
              labelText: 'Destination',
              hintText: 'e.g. College, Home, Metro Station',
              prefixIcon: const Icon(
                Icons.location_on_outlined,
                color: primaryPurple,
              ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: primaryPurple.withValues(alpha: 0.2),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: primaryPurple, width: 1.5),
              ),
            ),
          ),

          const SizedBox(height: 20),

          InkWell(
            onTap: selectArrivalTime,
            borderRadius: BorderRadius.circular(16),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Expected Arrival',
                prefixIcon: const Icon(
                  Icons.access_time_rounded,
                  color: primaryPurple,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: primaryPurple.withValues(alpha: 0.2),
                  ),
                ),
              ),
              child: Text(
                expectedArrival == null
                    ? 'Select arrival date and time'
                    : formatDateTime(expectedArrival),
                style: TextStyle(
                  fontSize: 14,
                  color: expectedArrival == null
                      ? Colors.grey.shade600
                      : darkNavy,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),

          const SizedBox(height: 28),

          SizedBox(
            height: 56,
            child: ElevatedButton.icon(
              onPressed: actionLoading ? null : startJourney,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryPurple,
                foregroundColor: Colors.white,
                disabledBackgroundColor: primaryPurple.withValues(alpha: 0.5),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: actionLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.play_arrow_rounded),
              label: Text(
                actionLoading ? 'STARTING...' : 'START SAFE JOURNEY',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),

          const SizedBox(height: 22),

          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: lightPurple,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: primaryPurple,
                  size: 23,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Remember to check in during your journey and mark it complete once you reach your destination safely.',
                    style: TextStyle(
                      color: darkNavy,
                      height: 1.5,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Safe Journey',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : activeJourney != null
          ? SingleChildScrollView(child: buildActiveJourney())
          : buildStartJourney(),
    );
  }
}
