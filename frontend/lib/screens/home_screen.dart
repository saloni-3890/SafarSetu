import 'package:flutter/material.dart';

import 'ai_companion_screen.dart';
import 'emergency_contacts_screen.dart';
import 'ai_guardian_screen.dart';
import 'evidence_vault_screen.dart';
import 'incident_reports_screen.dart';
import 'safety_timeline_screen.dart';
import 'voice_protection_screen.dart';
import 'ride_safety_screen.dart';
import 'login_screen.dart';
import 'stories_screen.dart';
import 'safe_journey_screen.dart';
import 'safety_toolkit_screen.dart';
import 'safety_map_screen.dart';
import '../services/auth_service.dart';
import '../services/sos_service.dart';
import 'digital_id_screen.dart';

import '../services/tourist_location_service.dart';

const Color primaryPurple = Color(0xFF7965C1);
const Color lightPurple = Color(0xFFF1EDFC);
const Color primaryTeal = Color(0xFF36A99D);
const Color darkNavy = Color(0xFF25243A);
const Color softBackground = Color(0xFFF9F8FD);
const Color sosRed = Color(0xFFE74D65);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final AuthService authService = AuthService();
  final SosService sosService = SosService();
  final TouristLocationService _touristLocationService =
      TouristLocationService();

  bool _isSafetyMonitoringOn = false;
  bool sosLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _touristLocationService.addListener(_onRiskUpdated);
  }

  void _onRiskUpdated() {
    if (mounted) setState(() {});
  }

  Future<void> activateSOS() async {
    if (sosLoading) return;

    setState(() => sosLoading = true);

    try {
      final success = await sosService.activateSOS();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Emergency SOS activated. Emergency contacts notified.'
                : 'SOS could not be activated.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('SOS failed: $e')));
    } finally {
      if (mounted) {
        setState(() => sosLoading = false);
      }
    }
  }

  void showSOSDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Emergency SOS'),
        content: const Text(
          'Are you sure you want to send an emergency alert?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              activateSOS();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: sosRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('ACTIVATE SOS'),
          ),
        ],
      ),
    );
  }

  Future<void> logout() async {
    _touristLocationService.stopMonitoring();

    setState(() {
      _isSafetyMonitoringOn = false;
    });

    final navigator = Navigator.of(context);

    await authService.logout();

    if (!mounted) return;

    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void openScreen(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature will be available soon.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _toggleSafetyMonitoring(bool value) async {
    if (value) {
      try {
        await _touristLocationService.startMonitoring();

        if (!mounted) {
          _touristLocationService.stopMonitoring();
          return;
        }

        setState(() {
          _isSafetyMonitoringOn = _touristLocationService.isMonitoring;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Active Safety Monitoring started.')),
        );
      } catch (e) {
        _touristLocationService.stopMonitoring();

        if (!mounted) return;

        setState(() {
          _isSafetyMonitoringOn = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } else {
      _touristLocationService.stopMonitoring();

      if (!mounted) return;

      setState(() {
        _isSafetyMonitoringOn = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Active Safety Monitoring stopped.')),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _touristLocationService.stopMonitoring();

      if (mounted && _isSafetyMonitoringOn) {
        setState(() {
          _isSafetyMonitoringOn = false;
        });
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _touristLocationService.removeListener(_onRiskUpdated);
    _touristLocationService.stopMonitoring();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: softBackground,
      appBar: AppBar(
        backgroundColor: softBackground,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.travel_explore_rounded, color: primaryPurple, size: 29),
            SizedBox(width: 9),
            Text(
              'Safar',
              style: TextStyle(
                color: darkNavy,
                fontWeight: FontWeight.bold,
                fontSize: 22,
              ),
            ),
            Text(
              'Setu',
              style: TextStyle(
                color: primaryPurple,
                fontWeight: FontWeight.bold,
                fontSize: 22,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: logout,
            icon: const Icon(Icons.logout_rounded, color: darkNavy),
            tooltip: 'Logout',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Hello, Traveller! 👋',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: darkNavy,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Explore new places. Travel with confidence.',
                style: TextStyle(fontSize: 14, color: Colors.black54),
              ),

              const SizedBox(height: 22),

              _digitalIdCard(),

              const SizedBox(height: 25),

              _guardianCard(),

              const SizedBox(height: 16),

              _activeSafetyMonitoringCard(),
              const SizedBox(height: 16),
              _touristRiskCard(),
              const SizedBox(height: 27),

              _sectionTitle('Your Travel Safety'),

              const SizedBox(height: 13),

              Row(
                children: [
                  Expanded(
                    child: _overviewCard(
                      icon: Icons.shield_outlined,
                      title: 'Travel Risk',
                      value: 'Journey risk information',
                      color: primaryPurple,
                      background: lightPurple,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _overviewCard(
                      icon: Icons.location_on_outlined,
                      title: 'Location',
                      value: 'Location permission required',
                      color: primaryTeal,
                      background: const Color(0xFFE3F5F2),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 27),

              _sectionTitle('Emergency Assistance'),
              const SizedBox(height: 13),
              _sosCard(),

              const SizedBox(height: 27),

              _sectionTitle('Explore Safety Services'),
              const SizedBox(height: 5),
              const Text(
                'Important services for a safer travel experience.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 15),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 13,
                mainAxisSpacing: 13,
                childAspectRatio: 1.4,
                children: [
                  _featureCard(
                    Icons.map_rounded,
                    'Live Safety Map',
                    const Color(0xFFE3F5F2),
                    primaryTeal,
                    () => openScreen(const SafetyMapScreen()),
                  ),
                  _featureCard(
                    Icons.navigation_rounded,
                    'Plan Safe Journey',
                    lightPurple,
                    primaryPurple,
                    () => openScreen(const SafeJourneyScreen()),
                  ),
                  _featureCard(
                    Icons.people_alt_rounded,
                    'Emergency Contacts',
                    const Color(0xFFEAF0FF),
                    const Color(0xFF6485C5),
                    () => openScreen(const EmergencyContactsScreen()),
                  ),
                  _featureCard(
                    Icons.report_problem_outlined,
                    'Report an Incident',
                    const Color(0xFFFFEDF1),
                    const Color(0xFFD96C8B),
                    () => openScreen(const IncidentReportsScreen()),
                  ),
                  _featureCard(
                    Icons.directions_car_rounded,
                    'Travel Safety',
                    const Color(0xFFE3F5F2),
                    primaryTeal,
                    () => openScreen(const RideSafetyScreen()),
                  ),
                  _featureCard(
                    Icons.health_and_safety_rounded,
                    'Safety Toolkit',
                    const Color(0xFFFFF3E3),
                    const Color(0xFFE49B48),
                    () => openScreen(const SafetyToolkitScreen()),
                  ),
                ],
              ),

              const SizedBox(height: 27),

              _sectionTitle('Nearby Help & Safe Places'),
              const SizedBox(height: 13),
              _nearbySafetyCard(),

              const SizedBox(height: 27),

              _sectionTitle('More Travel Services'),
              const SizedBox(height: 15),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 13,
                mainAxisSpacing: 13,
                childAspectRatio: 1.4,
                children: [
                  _featureCard(
                    Icons.psychology_rounded,
                    'Travel AI Assistant',
                    const Color(0xFFE3F5F2),
                    primaryTeal,
                    () => openScreen(const AiCompanionScreen()),
                  ),
                  _featureCard(
                    Icons.auto_stories_rounded,
                    'Travel Stories',
                    const Color(0xFFFFEDF1),
                    const Color(0xFFD96C8B),
                    () => openScreen(const StoriesScreen()),
                  ),
                  _featureCard(
                    Icons.lock_outline_rounded,
                    'Evidence Vault',
                    const Color(0xFFFFF3E3),
                    const Color(0xFFE49B48),
                    () => openScreen(const EvidenceVaultScreen()),
                  ),
                  _featureCard(
                    Icons.timeline_rounded,
                    'Travel Timeline',
                    const Color(0xFFF5EAFE),
                    const Color(0xFF9A6BC0),
                    () => openScreen(const SafetyTimelineScreen()),
                  ),
                  _featureCard(
                    Icons.mic_rounded,
                    'Voice Assistance',
                    const Color(0xFFEAF0FF),
                    const Color(0xFF6485C5),
                    () => openScreen(const VoiceProtectionScreen()),
                  ),
                ],
              ),

              const SizedBox(height: 25),

              Center(
                child: Text(
                  'SafarSetu • Your Journey, Your Safety',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: darkNavy,
        fontSize: 19,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _digitalIdCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6553AC), Color(0xFF8976D0)],
        ),
        borderRadius: BorderRadius.circular(21),
        boxShadow: [
          BoxShadow(
            color: primaryPurple.withValues(alpha: 0.20),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.badge_rounded, color: Colors.white, size: 27),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tourist Digital ID',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Icon(Icons.verified_user_rounded, color: Colors.white, size: 24),
            ],
          ),
          const SizedBox(height: 13),
          Text(
            'Your digital travel identity in one place.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 17),
          OutlinedButton.icon(
            onPressed: () => openScreen(const DigitalIDScreen()),
            icon: const Icon(Icons.qr_code_rounded),
            label: const Text('View Digital ID'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white),
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _guardianCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF36A99D), Color(0xFF25877E)],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: primaryTeal.withValues(alpha: 0.18),
            blurRadius: 15,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.travel_explore_rounded, color: Colors.white, size: 27),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'AI Travel Guardian',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _StatusPill(),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Smart Journey Monitoring',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Get journey safety assistance and alerts while exploring new destinations.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => openScreen(const AiGuardianScreen()),
            icon: const Icon(Icons.shield_rounded),
            label: const Text('Open Travel Guardian'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: primaryTeal,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _activeSafetyMonitoringCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: _isSafetyMonitoringOn ? primaryTeal : const Color(0xFFECE9F5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 49,
            width: 49,
            decoration: BoxDecoration(
              color: const Color(0xFFE3F5F2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.shield_outlined,
              color: primaryTeal,
              size: 27,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Active Safety Monitoring',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: darkNavy,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _isSafetyMonitoringOn
                      ? 'ON • GPS updates every 30 seconds'
                      : 'OFF • Turn on when you travel',
                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                ),
              ],
            ),
          ),
          Switch(
            value: _isSafetyMonitoringOn,
            activeThumbColor: primaryTeal,
            onChanged: _toggleSafetyMonitoring,
          ),
        ],
      ),
    );
  }

  Widget _touristRiskCard() {
    final assessment = _touristLocationService.riskAssessment;
    final serviceStatus = _touristLocationService.riskServiceStatus;

    final score = assessment?['riskScore'];
    final level = assessment?['riskLevel']?.toString() ?? 'NOT ASSESSED';
    final reasons = assessment?['reasons'];

    Color riskColor;
    switch (level) {
      case 'CAUTION':
        riskColor = const Color(0xFFE49B48);
        break;
      case 'HIGH_RISK':
        riskColor = const Color(0xFFE67E22);
        break;
      case 'CRITICAL':
        riskColor = sosRed;
        break;
      case 'NORMAL':
        riskColor = primaryTeal;
        break;
      default:
        riskColor = Colors.grey;
    }

    final reasonLabels = <String, String>{
      'high_speed': 'Unusually high movement speed',
      'unusual_movement': 'Unusual movement detected',
      'poor_gps_accuracy': 'GPS accuracy is poor',
      'restricted_or_high_risk_zone': 'You are in a risky zone',
    };

    final activeReasons = <String>[];

    if (reasons is Map) {
      for (final entry in reasonLabels.entries) {
        if (reasons[entry.key] == true) {
          activeReasons.add(entry.value);
        }
      }

      final zoneName = reasons['matched_zone']?.toString();
      if (zoneName != null && zoneName.isNotEmpty) {
        activeReasons.add('Nearby zone: $zoneName');
      }

      if (reasons['gps_filtered'] == true) {
        activeReasons.add('GPS noise filtered during assessment');
      }
    }

    final updatedAt = _touristLocationService.lastUpdated;
    final timeText = updatedAt == null
        ? 'Not available'
        : '${updatedAt.day.toString().padLeft(2, '0')}/'
              '${updatedAt.month.toString().padLeft(2, '0')}/'
              '${updatedAt.year} '
              '${updatedAt.hour.toString().padLeft(2, '0')}:'
              '${updatedAt.minute.toString().padLeft(2, '0')}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: riskColor.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.health_and_safety_rounded,
                color: primaryPurple,
                size: 24,
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'Your Travel Risk Score',
                  style: TextStyle(
                    color: darkNavy,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Icon(Icons.circle, size: 10, color: riskColor),
            ],
          ),
          const SizedBox(height: 18),
          if (assessment == null) ...[
            Text(
              serviceStatus == 'UNAVAILABLE'
                  ? 'Risk assessment service is currently unavailable.'
                  : 'Start Active Safety Monitoring to calculate your risk score.',
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your risk score will appear after the first GPS assessment.',
              style: TextStyle(color: Colors.black45, fontSize: 11),
            ),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  score?.toString() ?? '--',
                  style: TextStyle(
                    color: riskColor,
                    fontSize: 43,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  ' / 100',
                  style: TextStyle(color: Colors.black45, fontSize: 15),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: riskColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    level.replaceAll('_', ' '),
                    style: TextStyle(
                      color: riskColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: score is num
                    ? (score / 100).clamp(0.0, 1.0).toDouble()
                    : 0.0,
                minHeight: 9,
                backgroundColor: const Color(0xFFEDEAF4),
                valueColor: AlwaysStoppedAnimation<Color>(riskColor),
              ),
            ),
            const SizedBox(height: 15),
            const Text(
              'Assessment details',
              style: TextStyle(
                color: darkNavy,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            if (activeReasons.isEmpty)
              const Text(
                'No specific risk indicators detected in this assessment.',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              )
            else
              ...activeReasons.map(
                (reason) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, size: 15, color: riskColor),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          reason,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Text(
              'Last updated: $timeText',
              style: const TextStyle(color: Colors.black45, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }

  Widget _overviewCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
    required Color background,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 145),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECE9F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 21,
            backgroundColor: background,
            child: Icon(icon, color: color, size: 23),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: darkNavy,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 11,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sosCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFDDE2)),
      ),
      child: Column(
        children: [
          const Text(
            'Need immediate help?',
            style: TextStyle(
              color: darkNavy,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Send an emergency alert to get assistance.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, fontSize: 12),
          ),
          const SizedBox(height: 17),
          SizedBox(
            width: 155,
            height: 58,
            child: ElevatedButton.icon(
              onPressed: sosLoading ? null : showSOSDialog,
              icon: sosLoading
                  ? const SizedBox(
                      height: 19,
                      width: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.warning_rounded, color: Colors.white),
              label: Text(
                sosLoading ? 'SENDING' : 'SOS',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: sosRed,
                disabledBackgroundColor: sosRed,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Use only in an emergency',
            style: TextStyle(color: Colors.black54, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _featureCard(
    IconData icon,
    String title,
    Color background,
    Color iconColor,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: const Color(0xFFECE9F5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 21,
              backgroundColor: background,
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(height: 11),
            Text(
              title,
              style: const TextStyle(
                color: darkNavy,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nearbySafetyCard() {
    return InkWell(
      onTap: () => openScreen(const SafetyMapScreen()),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFECE9F5)),
        ),
        child: const Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: Color(0xFFE3F5F2),
              child: Icon(Icons.map_rounded, color: primaryTeal, size: 27),
            ),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Explore Nearby Safety Map',
                    style: TextStyle(
                      color: darkNavy,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Find nearby police stations, hospitals, safe places and reported locations.',
                    style: TextStyle(
                      color: Colors.black54,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: primaryPurple,
              size: 17,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: const Text(
        'Ready',
        style: TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
