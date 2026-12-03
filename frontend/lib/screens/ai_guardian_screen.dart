import 'dart:async';

import 'package:flutter/material.dart';

import '../services/guardian_service.dart';
import '../services/guardian_monitoring_service.dart';
import '../services/sos_service.dart';

class AiGuardianScreen extends StatefulWidget {
  const AiGuardianScreen({super.key});

  @override
  State<AiGuardianScreen> createState() => _AiGuardianScreenState();
}

class _AiGuardianScreenState extends State<AiGuardianScreen> {
  static const Color purple = Color(0xFF7965C1);
  static const Color teal = Color(0xFF36A99D);
  static const Color navy = Color(0xFF25243A);
  static const Color background = Color(0xFFF9F8FD);

  bool guardianEnabled = false;
  bool voiceDetection = true;
  bool panicDetection = true;
  bool phoneSnatchDetection = true;

  bool _loading = true;
  bool _saving = false;
  bool _monitoring = false;
  bool _alertShowing = false;

  String? _error;

  List<Map<String, dynamic>> _events = [];

  StreamSubscription<Map<String, dynamic>>? _eventSubscription;

  @override
  void initState() {
    super.initState();
    _listenToGuardianEvents();
    _loadSettings();
  }

  void _listenToGuardianEvents() {
    _eventSubscription = GuardianMonitoringService.events.listen(
      (event) async {
        if (!mounted || !guardianEnabled) return;

        final type = event['eventType']?.toString() ?? '';
        final description =
            event['description']?.toString() ?? 'Safety event detected';

        try {
          await GuardianService.createEvent(
            eventType: type,
            description: description,
          );

          await _loadEvents();
        } catch (e) {
          debugPrint('Guardian event save failed: $e');
        }

        if (!mounted || !guardianEnabled) return;

        await _showDetectionAlert(description);
      },
      onError: (error) {
        debugPrint('Guardian event stream error: $error');
      },
    );
  }

  Future<void> _loadSettings() async {
    try {
      final settings = await GuardianService.getSettings();

      if (!mounted) return;

      setState(() {
        guardianEnabled = settings['guardianEnabled'] ?? false;
        voiceDetection = settings['voiceDetection'] ?? true;
        panicDetection = settings['panicDetection'] ?? true;
        phoneSnatchDetection = settings['phoneSnatchDetection'] ?? true;

        _loading = false;
        _error = null;
      });

      await _applyDetectionSettings();

      if (guardianEnabled) {
        await _startMonitoring();
      } else {
        await _stopMonitoring();
      }

      await _loadEvents();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _applyDetectionSettings() async {
    await GuardianMonitoringService.updateDetectionSettings(
      voiceDetection: voiceDetection,
      phoneSnatchDetection: phoneSnatchDetection,
    );
  }

  Future<void> _loadEvents() async {
    try {
      final events = await GuardianService.getEvents();

      if (!mounted) return;

      setState(() {
        _events = events;
      });
    } catch (e) {
      debugPrint('Guardian history error: $e');
    }
  }

  Future<void> _startMonitoring() async {
    try {
      await _applyDetectionSettings();

      final granted = await GuardianMonitoringService.requestPermissions();

      if (!granted) {
        throw Exception(
          'Microphone and notification permissions are required.',
        );
      }

      final started = await GuardianMonitoringService.startMonitoring();

      if (!started) {
        throw Exception('Could not start Guardian monitoring.');
      }

      if (!mounted) return;

      setState(() {
        _monitoring = true;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _monitoring = false;
      });

      rethrow;
    }
  }

  Future<void> _stopMonitoring() async {
    try {
      await GuardianMonitoringService.stopMonitoring();
    } catch (e) {
      debugPrint('Guardian stop error: $e');
    }

    if (!mounted) return;

    setState(() {
      _monitoring = false;
    });
  }

  Future<void> _updateSetting(String key, bool value) async {
    if (_saving) return;

    final oldGuardian = guardianEnabled;
    final oldVoice = voiceDetection;
    final oldPanic = panicDetection;
    final oldMotion = phoneSnatchDetection;

    setState(() {
      switch (key) {
        case 'guardianEnabled':
          guardianEnabled = value;
          break;
        case 'voiceDetection':
          voiceDetection = value;
          break;
        case 'panicDetection':
          panicDetection = value;
          break;
        case 'phoneSnatchDetection':
          phoneSnatchDetection = value;
          break;
      }

      _saving = true;
    });

    try {
      if (key == 'guardianEnabled') {
        if (value) {
          await _startMonitoring();
        } else {
          await _stopMonitoring();
        }
      } else if (key == 'voiceDetection' || key == 'phoneSnatchDetection') {
        await _applyDetectionSettings();
      }

      final settings = await GuardianService.updateSettings({key: value});

      if (!mounted) return;

      setState(() {
        guardianEnabled = settings['guardianEnabled'] ?? guardianEnabled;
        voiceDetection = settings['voiceDetection'] ?? voiceDetection;
        panicDetection = settings['panicDetection'] ?? panicDetection;
        phoneSnatchDetection =
            settings['phoneSnatchDetection'] ?? phoneSnatchDetection;

        _saving = false;
      });

      await _applyDetectionSettings();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Guardian settings saved successfully'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        guardianEnabled = oldGuardian;
        voiceDetection = oldVoice;
        panicDetection = oldPanic;
        phoneSnatchDetection = oldMotion;
        _saving = false;
      });

      try {
        await _applyDetectionSettings();

        if (oldGuardian) {
          await _startMonitoring();
        } else {
          await _stopMonitoring();
        }
      } catch (restoreError) {
        debugPrint('Guardian restore failed: $restoreError');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Update failed: $e')));
    }
  }

  Future<void> _showDetectionAlert(String description) async {
    if (!mounted || _alertShowing) return;

    _alertShowing = true;

    int seconds = 10;
    Timer? timer;

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              timer ??= Timer.periodic(const Duration(seconds: 1), (t) {
                if (seconds <= 1) {
                  t.cancel();

                  if (Navigator.of(dialogContext).canPop()) {
                    Navigator.of(dialogContext).pop(false);
                  }
                } else {
                  seconds--;
                  setDialogState(() {});
                }
              });

              return AlertDialog(
                icon: const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.red,
                  size: 42,
                ),
                title: const Text('Possible Safety Threat'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(description),
                    const SizedBox(height: 12),
                    Text(
                      'Confirm SOS within $seconds seconds if you need help.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop(false);
                    },
                    child: const Text('I am Safe'),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      Navigator.of(dialogContext).pop(true);
                    },
                    child: const Text('Confirm SOS'),
                  ),
                ],
              );
            },
          );
        },
      );

      timer?.cancel();

      if (confirmed == true && mounted) {
        try {
          await SosService().activateSOS();

          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('SOS activated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        } catch (e) {
          if (!mounted) return;

          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('SOS failed: $e')));
        }
      }
    } finally {
      timer?.cancel();
      _alertShowing = false;
    }
  }

  @override
  void dispose() {
    _eventSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        foregroundColor: navy,
        title: const Text(
          'AI Guardian',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _loading || _saving ? null : _loadSettings,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: purple))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_error != null) _errorCard(),
                  _guardianCard(),
                  const SizedBox(height: 24),
                  const Text(
                    'Safety Status',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _statusCard(
                          icon: Icons.shield_outlined,
                          title: 'Guardian Mode',
                          value: guardianEnabled ? 'Active' : 'Inactive',
                          color: guardianEnabled ? teal : Colors.grey,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _statusCard(
                          icon: Icons.sensors,
                          title: 'Device Monitoring',
                          value: _monitoring ? 'Running' : 'Stopped',
                          color: _monitoring ? teal : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Smart Detection',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Manage your safety detection preferences.',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  _settingTile(
                    icon: Icons.mic_none_rounded,
                    title: 'Voice Detection',
                    subtitle: 'Detect possible distress words',
                    value: voiceDetection,
                    onChanged: (v) => _updateSetting('voiceDetection', v),
                  ),
                  _settingTile(
                    icon: Icons.crisis_alert_rounded,
                    title: 'Panic Detection',
                    subtitle: 'Emergency detection preference',
                    value: panicDetection,
                    onChanged: (v) => _updateSetting('panicDetection', v),
                  ),
                  _settingTile(
                    icon: Icons.phone_android_rounded,
                    title: 'Phone Snatch Detection',
                    subtitle: 'Detect sudden phone movement',
                    value: phoneSnatchDetection,
                    onChanged: (v) => _updateSetting('phoneSnatchDetection', v),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Recent Guardian Events',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_events.isEmpty)
                    _emptyEvents()
                  else
                    ..._events.take(10).map(_eventTile),
                  const SizedBox(height: 16),
                  _infoCard(),
                  if (_saving) ...[
                    const SizedBox(height: 18),
                    const LinearProgressIndicator(color: purple),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _guardianCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7965C1), Color(0xFF9B87D8)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.shield_moon_outlined, color: Colors.white, size: 42),
          const SizedBox(height: 16),
          const Text(
            'Your AI Safety Companion',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            guardianEnabled
                ? 'Guardian Mode is switched on.'
                : 'Enable Guardian Mode to start monitoring.',
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.security, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    guardianEnabled ? 'Guardian Mode ON' : 'Guardian Mode OFF',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Switch(
                  value: guardianEnabled,
                  activeColor: teal,
                  onChanged: _saving
                      ? null
                      : (v) => _updateSetting('guardianEnabled', v),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 27),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              color: navy,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _settingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: purple.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: purple, size: 23),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: navy,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeColor: teal,
            onChanged: _saving || !guardianEnabled ? null : onChanged,
          ),
        ],
      ),
    );
  }

  Widget _eventTile(Map<String, dynamic> event) {
    final type = event['eventType']?.toString() ?? 'GUARDIAN_EVENT';

    final description =
        event['description']?.toString() ?? 'Safety event detected';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.orange),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  type.replaceAll('_', ' '),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                Text(
                  description,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyEvents() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Text(
        'No Guardian events recorded yet.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.grey),
      ),
    );
  }

  Widget _infoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: purple),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Voice recognition may pause or stop depending on Android. '
              'Sudden movement can also create false alerts. Always check '
              'the alert before confirming SOS. Monitoring requires the '
              'visible Android foreground notification.',
              style: TextStyle(color: navy, fontSize: 13, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorCard() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Could not connect to Guardian backend',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            _error!,
            style: const TextStyle(color: Colors.red, fontSize: 12),
          ),
          TextButton(onPressed: _loadSettings, child: const Text('Retry')),
        ],
      ),
    );
  }
}
