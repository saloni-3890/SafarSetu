import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../services/ride_safety_service.dart';
import '../services/emergency_contact_service.dart';
import '../services/sms_service.dart';

const Color ridePurple = Color(0xFF7965C1);
const Color rideNavy = Color(0xFF25243A);
const Color rideBackground = Color(0xFFF9F8FD);
const Color rideTeal = Color(0xFF36A99D);

class RideSafetyScreen extends StatefulWidget {
  const RideSafetyScreen({super.key});

  @override
  State<RideSafetyScreen> createState() => _RideSafetyScreenState();
}

class _RideSafetyScreenState extends State<RideSafetyScreen> {
  final destinationController = TextEditingController();
  final driverController = TextEditingController();
  final vehicleController = TextEditingController();

  final EmergencyContactService _contactService = EmergencyContactService();

  final SmsService _smsService = SmsService();

  bool rideStarted = false;
  bool isLoading = true;
  bool isStartingRide = false;
  bool isEndingRide = false;
  bool isTrackingLocation = false;

  bool smsPermissionGranted = false;
  bool rideStartSmsSent = false;
  bool isSendingLocationUpdate = false;

  int? activeRideId;

  String? locationMessage;

  List<dynamic> rideContacts = [];

  Position? lastSmsPosition;
  DateTime? lastSmsTime;

  StreamSubscription<Position>? positionSubscription;

  @override
  void initState() {
    super.initState();
    _restoreActiveRide();
  }

  @override
  void dispose() {
    positionSubscription?.cancel();
    destinationController.dispose();
    driverController.dispose();
    vehicleController.dispose();
    super.dispose();
  }

  // LOAD EMERGENCY CONTACTS AND SMS PERMISSION
  Future<void> _prepareRideSms() async {
    try {
      rideContacts = await _contactService.getContacts();

      if (!mounted) return;

      if (rideContacts.isEmpty) {
        debugPrint('No emergency contacts found.');
        return;
      }

      smsPermissionGranted = await _smsService.requestPermission();

      debugPrint('SMS permission: $smsPermissionGranted');
      debugPrint('Emergency contacts: ${rideContacts.length}');

      if (!smsPermissionGranted && mounted) {
        _showMessage(
          'SMS permission denied. Ride tracking can still continue.',
          isError: true,
        );
      }
    } catch (e) {
      debugPrint('Ride SMS preparation error: $e');
    }
  }

  // SEND SMS TO ALL EMERGENCY CONTACTS
  Future<bool> _sendRideSmsToContacts(
    Future<bool> Function(String phone) sendMessage,
  ) async {
    if (!smsPermissionGranted) return false;

    if (rideContacts.isEmpty) {
      debugPrint('No emergency contacts available.');
      return false;
    }

    bool allSent = true;

    for (final contact in rideContacts) {
      final phone = contact['phone']?.toString().trim();

      if (phone == null || phone.isEmpty) continue;

      try {
        final sent = await sendMessage(phone);

        debugPrint('Ride SMS to ${contact['name']}: $sent');

        if (!sent) {
          allSent = false;
        }
      } catch (e) {
        allSent = false;
        debugPrint('SMS failed for ${contact['name']}: $e');
      }
    }

    return allSent;
  }

  // SEND RIDE STARTED SMS
  Future<void> _sendRideStartedSms(Position position) async {
    if (rideStartSmsSent) return;

    // Mark before sending to avoid duplicate SMS from simultaneous GPS events.
    rideStartSmsSent = true;

    lastSmsPosition = position;
    lastSmsTime = DateTime.now();

    final sent = await _sendRideSmsToContacts((phone) {
      return _smsService.sendRideStartedSms(
        phone: phone,
        destination: destinationController.text.trim(),
        driverName: driverController.text.trim(),
        vehicleNumber: vehicleController.text.trim(),
        latitude: position.latitude,
        longitude: position.longitude,
      );
    });

    if (mounted) {
      _showMessage(
        sent
            ? 'Ride details shared with your trusted contacts.'
            : 'Ride started, but some SMS messages could not be sent.',
        isError: !sent,
      );
    }
  }

  // RESTORE ACTIVE RIDE FROM BACKEND
  Future<void> _restoreActiveRide() async {
    try {
      final ride = await RideSafetyService.getActiveRide();

      if (!mounted) return;

      if (ride != null) {
        final rideId = int.tryParse(ride['id'].toString());

        setState(() {
          activeRideId = rideId;

          destinationController.text = ride['destination']?.toString() ?? '';

          driverController.text = ride['driverName']?.toString() ?? '';

          vehicleController.text = ride['vehicleNumber']?.toString() ?? '';

          rideStarted = rideId != null;
        });

        if (rideStarted) {
          // Do not resend Ride Started SMS for an existing ride.
          rideStartSmsSent = true;

          await _prepareRideSms();
          await _startLocationTracking();
        }
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Unable to restore active ride: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // START RIDE AND SAVE TO BACKEND
  Future<void> startRide() async {
    if (destinationController.text.trim().isEmpty ||
        driverController.text.trim().isEmpty ||
        vehicleController.text.trim().isEmpty) {
      _showMessage('Please fill in all ride details.', isError: true);
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      isStartingRide = true;
    });

    try {
      final result = await RideSafetyService.startRide(
        destination: destinationController.text.trim(),
        driverName: driverController.text.trim(),
        vehicleNumber: vehicleController.text.trim(),
      );

      final ride = result['ride'];

      if (ride == null) {
        throw Exception('Ride details were not returned by server.');
      }

      final rideId = int.tryParse(ride['id'].toString());

      if (rideId == null) {
        throw Exception('Invalid ride ID received from server.');
      }

      if (!mounted) return;

      setState(() {
        activeRideId = rideId;
        rideStarted = true;
      });

      // Reset SMS state for this new ride.
      rideStartSmsSent = false;
      lastSmsPosition = null;
      lastSmsTime = null;

      // Fetch contacts and request SMS permission.
      await _prepareRideSms();

      // Start GPS tracking and send initial location.
      await _startLocationTracking();

      if (mounted) {
        _showMessage('Your safe ride has started!');
      }
    } catch (e) {
      if (mounted) {
        _showMessage(
          e.toString().replaceFirst('Exception: ', ''),
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isStartingRide = false;
        });
      }
    }
  }

  // CHECK LOCATION PERMISSION AND START GPS STREAM
  Future<void> _startLocationTracking() async {
    final rideId = activeRideId;

    if (rideId == null) return;

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            isTrackingLocation = false;
            locationMessage = 'Please enable your device location.';
          });
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            isTrackingLocation = false;
            locationMessage =
                'Location permission is required for GPS updates.';
          });
        }
        return;
      }

      await positionSubscription?.cancel();

      const locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 20,
      );

      positionSubscription =
          Geolocator.getPositionStream(
            locationSettings: locationSettings,
          ).listen(
            (Position position) async {
              await _sendLocationUpdate(position);
            },
            onError: (error) {
              debugPrint('GPS stream error: $error');

              if (mounted) {
                setState(() {
                  isTrackingLocation = false;
                  locationMessage = 'GPS tracking interrupted.';
                });
              }
            },
          );

      if (mounted) {
        setState(() {
          isTrackingLocation = true;
          locationMessage =
              'Location updates are being shared during this session.';
        });
      }

      // GET AND SEND INITIAL LOCATION
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      await _sendLocationUpdate(position);
    } catch (e) {
      debugPrint('Location tracking error: $e');

      if (mounted) {
        setState(() {
          isTrackingLocation = false;
          locationMessage = 'Unable to start GPS tracking.';
        });
      }
    }
  }

  // SEND GPS TO BACKEND AND SHARE LOCATION THROUGH SMS
  Future<void> _sendLocationUpdate(Position position) async {
    final rideId = activeRideId;

    if (rideId == null || !rideStarted || isSendingLocationUpdate) {
      return;
    }

    isSendingLocationUpdate = true;

    try {
      // 1. Update GPS location in backend.
      await RideSafetyService.updateLocation(
        rideId: rideId,
        latitude: position.latitude,
        longitude: position.longitude,
      );

      debugPrint(
        'Ride GPS updated: ${position.latitude}, ${position.longitude}',
      );

      // 2. First GPS update sends Ride Started SMS.
      if (!rideStartSmsSent) {
        await _sendRideStartedSms(position);
        return;
      }

      // 3. For restored rides, establish a new SMS baseline.
      if (lastSmsPosition == null || lastSmsTime == null) {
        lastSmsPosition = position;
        lastSmsTime = DateTime.now();
        return;
      }

      // 4. Calculate movement since the previous SMS.
      final distance = Geolocator.distanceBetween(
        lastSmsPosition!.latitude,
        lastSmsPosition!.longitude,
        position.latitude,
        position.longitude,
      );

      final minutesPassed = DateTime.now().difference(lastSmsTime!).inMinutes;

      // 5. Send SMS after 500 metres or 5 minutes.
      if (distance >= 500 || minutesPassed >= 5) {
        final sent = await _sendRideSmsToContacts((phone) {
          return _smsService.sendRideLocationSms(
            phone: phone,
            latitude: position.latitude,
            longitude: position.longitude,
          );
        });

        lastSmsPosition = position;
        lastSmsTime = DateTime.now();

        debugPrint('Ride location SMS sent: $sent');
      }
    } catch (e) {
      debugPrint('Backend location update failed: $e');
    } finally {
      isSendingLocationUpdate = false;
    }
  }

  // END RIDE AND SEND COMPLETION SMS
  Future<void> endRide() async {
    final rideId = activeRideId;

    if (rideId == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('End Safe Ride?'),
          content: const Text(
            'Are you sure you want to end your current ride session?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(
                'Continue Ride',
                style: TextStyle(color: ridePurple),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              child: const Text('End Ride'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    setState(() {
      isEndingRide = true;
    });

    try {
      // First complete the ride in backend.
      await RideSafetyService.endRide(rideId: rideId, status: 'COMPLETED');

      // Stop GPS updates.
      await positionSubscription?.cancel();
      positionSubscription = null;

      // Send completion SMS to emergency contacts.
      final sent = await _sendRideSmsToContacts((phone) {
        return _smsService.sendRideEndedSms(
          phone: phone,
          destination: destinationController.text.trim(),
        );
      });

      if (!mounted) return;

      setState(() {
        rideStarted = false;
        activeRideId = null;
        isTrackingLocation = false;
        locationMessage = null;

        rideStartSmsSent = false;
        lastSmsPosition = null;
        lastSmsTime = null;
        rideContacts = [];

        destinationController.clear();
        driverController.clear();
        vehicleController.clear();
      });

      _showMessage(
        sent
            ? 'Ride ended. Completion SMS sent to your contacts.'
            : 'Ride ended. Some completion SMS messages could not be sent.',
        isError: !sent,
      );
    } catch (e) {
      if (mounted) {
        _showMessage(
          e.toString().replaceFirst('Exception: ', ''),
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isEndingRide = false;
        });
      }
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : rideTeal,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: rideBackground,
      appBar: AppBar(
        title: const Text(
          'Ride Safety',
          style: TextStyle(color: rideNavy, fontWeight: FontWeight.bold),
        ),
        backgroundColor: rideBackground,
        elevation: 0,
        iconTheme: const IconThemeData(color: rideNavy),
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator(color: ridePurple))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 25),
                    if (rideStarted)
                      _buildActiveRideCard()
                    else
                      _buildRideForm(),
                    const SizedBox(height: 25),
                    _buildSafetyReminders(),
                    const SizedBox(height: 20),
                    _buildInformationCard(),
                  ],
                ),
              ),
      ),
    );
  }

  // TOP HEADER
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF8976D0), Color(0xFF6553AC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: ridePurple.withValues(alpha: 0.20),
            blurRadius: 15,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.directions_car_rounded,
            color: Colors.white,
            size: 38,
          ),
          const SizedBox(height: 14),
          const Text(
            'Travel with Confidence',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Keep your ride details organized and stay '
            'connected with your trusted circle.',
            style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _headerChip(Icons.shield_rounded, 'Ride Protection'),
              const SizedBox(width: 9),
              _headerChip(Icons.gps_fixed, 'GPS Support'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // RIDE DETAILS FORM
  Widget _buildRideForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Plan Your Safe Ride',
          style: TextStyle(
            color: rideNavy,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 7),
        const Text(
          'Enter your vehicle and driver details before travelling.',
          style: TextStyle(color: Colors.black54, fontSize: 13),
        ),
        const SizedBox(height: 20),
        _buildField(
          controller: destinationController,
          label: 'Destination',
          hint: 'Where are you going?',
          icon: Icons.location_on_outlined,
        ),
        const SizedBox(height: 16),
        _buildField(
          controller: driverController,
          label: 'Driver Name',
          hint: 'Enter driver name',
          icon: Icons.person_outline_rounded,
        ),
        const SizedBox(height: 16),
        _buildField(
          controller: vehicleController,
          label: 'Vehicle Number',
          hint: 'e.g. UP14 AB 1234',
          icon: Icons.directions_car_outlined,
        ),
        const SizedBox(height: 23),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton.icon(
            onPressed: isStartingRide ? null : startRide,
            icon: isStartingRide
                ? const SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.shield_rounded),
            label: Text(
              isStartingRide ? 'Starting Ride...' : 'Start Safe Ride',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: ridePurple,
              foregroundColor: Colors.white,
              disabledBackgroundColor: ridePurple.withValues(alpha: 0.6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              elevation: 2,
            ),
          ),
        ),
      ],
    );
  }

  // REUSABLE TEXT FIELD
  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: rideNavy,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 9),
        TextField(
          controller: controller,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: ridePurple),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 17,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFECE9F5)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFECE9F5)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: ridePurple, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  // ACTIVE RIDE CARD
  Widget _buildActiveRideCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFECE9F5)),
        boxShadow: [
          BoxShadow(
            color: ridePurple.withValues(alpha: 0.07),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: rideTeal, size: 25),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'Ride Session Active',
                  style: TextStyle(
                    color: rideTeal,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ),
              _statusChip(),
            ],
          ),
          const SizedBox(height: 22),
          _detailRow(
            Icons.location_on_rounded,
            'Destination',
            destinationController.text,
          ),
          _detailRow(Icons.person_rounded, 'Driver', driverController.text),
          _detailRow(
            Icons.directions_car_rounded,
            'Vehicle',
            vehicleController.text,
          ),
          _detailRow(
            Icons.confirmation_number_rounded,
            'Ride ID',
            activeRideId?.toString() ?? '-',
          ),
          const SizedBox(height: 15),
          const Divider(color: Color(0xFFECE9F5)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isTrackingLocation
                  ? const Color(0xFFEAF8F5)
                  : const Color(0xFFFFF5E8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  isTrackingLocation
                      ? Icons.gps_fixed_rounded
                      : Icons.location_searching_rounded,
                  color: isTrackingLocation ? rideTeal : Colors.orange,
                  size: 23,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isTrackingLocation
                            ? 'GPS Tracking Active'
                            : 'GPS Tracking Inactive',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isTrackingLocation
                              ? rideTeal
                              : Colors.orange.shade800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        locationMessage ?? 'Waiting for location permission.',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: isEndingRide ? null : endRide,
              icon: isEndingRide
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.stop_circle_outlined),
              label: Text(
                isEndingRide ? 'Ending Ride...' : 'End Ride Session',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF8F5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'ACTIVE',
        style: TextStyle(
          color: rideTeal,
          fontWeight: FontWeight.bold,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: ridePurple, size: 20),
          const SizedBox(width: 12),
          SizedBox(
            width: 85,
            child: Text(
              title,
              style: const TextStyle(color: Colors.black54, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(
                color: rideNavy,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // SAFETY REMINDERS
  Widget _buildSafetyReminders() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Safety Reminders',
          style: TextStyle(
            color: rideNavy,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 15),
        _reminderTile(
          Icons.share_location_rounded,
          'Share your ride details with trusted contacts.',
        ),
        _reminderTile(
          Icons.pin_drop_outlined,
          'Check that your destination is correct.',
        ),
        _reminderTile(
          Icons.emergency_outlined,
          'Use SOS if you need emergency assistance.',
        ),
        _reminderTile(
          Icons.verified_user_outlined,
          'Verify the driver and vehicle before starting your trip.',
        ),
      ],
    );
  }

  Widget _reminderTile(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: const Color(0xFFF1EDFC),
            child: Icon(icon, color: ridePurple, size: 20),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: rideNavy,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // INFORMATION CARD
  Widget _buildInformationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF0EDFA),
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: ridePurple, size: 21),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Ride details are saved in the app backend. '
              'Trusted contacts receive ride details and location '
              'updates through SMS when permission is available. '
              'GPS tracking works while this screen is active. '
              'Background tracking is not enabled.',
              style: TextStyle(color: rideNavy, fontSize: 12, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
