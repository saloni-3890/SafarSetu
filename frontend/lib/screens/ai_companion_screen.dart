import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:share_plus/share_plus.dart';

import '../services/ai_service.dart';
import '../services/sos_service.dart';

class AiCompanionScreen extends StatefulWidget {
  const AiCompanionScreen({super.key});

  @override
  State<AiCompanionScreen> createState() => _AiCompanionScreenState();
}

class _AiCompanionScreenState extends State<AiCompanionScreen> {
  final TextEditingController _problemController = TextEditingController();

  bool _loading = false;
  Map<String, dynamic>? _result;
  String? _error;
  final SosService _sosService = SosService();
  Future<void> _analyzeProblem() async {
    final problem = _problemController.text.trim();

    if (problem.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please describe your problem first.')),
      );
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });

    try {
      final result = await AiService.analyzeProblem(problem);

      if (!mounted) return;

      setState(() {
        _result = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Unable to analyze your problem. Please try again.';
      });
    }
  }

  Future<void> _activateSosFromAi() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Activate Emergency SOS?'),
          content: const Text(
            'This will share your current location and alert your emergency contacts.\n\n'
            'Only continue if you are in immediate danger.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('ACTIVATE SOS'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      if (!mounted) return;

      setState(() {
        _loading = true;
      });

      await _sosService.activateSOS();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '🚨 SOS Activated!\n'
            'Location saved and emergency contacts notified.',
          ),
          duration: Duration(seconds: 5),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('SOS failed: $e'),
          duration: const Duration(seconds: 4),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _callEmergency() async {
    final uri = Uri.parse('tel:112');

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open emergency dialer.')),
      );
    }
  }

  Future<void> _shareCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission is required.')),
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final lat = position.latitude;
      final lng = position.longitude;

      final mapsLink =
          'https://www.google.com/maps/search/?api=1&query=$lat,$lng';

      await SharePlus.instance.share(
        ShareParams(
          text:
              '''
🚨 I may need help.

📍 My current location:
$mapsLink

Latitude: $lat
Longitude: $lng
''',
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to share location: $e')));
    }
  }

  @override
  void dispose() {
    _problemController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F8FD),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF9F8FD),
        foregroundColor: const Color(0xFF25243A),
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.psychology_rounded, color: Color(0xFF7965C1), size: 27),
            SizedBox(width: 9),
            Text(
              'SafarSetu AI',
              style: TextStyle(
                color: Color(0xFF25243A),
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(21),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8976D0), Color(0xFF6553AC)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7965C1).withValues(alpha: 0.18),
                      blurRadius: 15,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.auto_awesome, color: Colors.white, size: 28),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Your AI Safety Companion',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'You are not alone. Share what is happening, '
                      'and let SafarSetu AI help you understand your situation.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 13,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 15),
                    const Row(
                      children: [
                        Icon(Icons.lock_outline, color: Colors.white, size: 16),
                        SizedBox(width: 7),
                        Text(
                          'Your safety matters',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 27),

              const Text(
                'What’s bothering you?',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF25243A),
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Describe your situation. We are here to help you.',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.black54,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 17),

              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFECE9F5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.edit_note_rounded,
                          color: Color(0xFF7965C1),
                          size: 22,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Describe your situation',
                          style: TextStyle(
                            color: Color(0xFF25243A),
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _problemController,
                      maxLines: 6,
                      decoration: InputDecoration(
                        hintText: 'Tell us what happened...',
                        hintStyle: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 14,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF9F8FD),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.all(15),
                      ),
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _loading ? null : _analyzeProblem,
                        icon: _loading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.auto_awesome),
                        label: Text(
                          _loading ? 'Analyzing...' : 'Analyze Situation',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7965C1),
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(0xFF7965C1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 23),

              if (_error != null) _buildError(),

              if (_result != null) _buildResult(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildError() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFFFDDE2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFE74D65)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _error!,
              style: const TextStyle(color: Color(0xFFE74D65), height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResult() {
    final category = _result?['category'] ?? 'GENERAL';
    final riskLevel = _result?['riskLevel'] ?? 'NOT_APPLICABLE';
    final summary = _result?['summary'] ?? '';

    final keyPoints = List<String>.from(_result?['keyPoints'] ?? []);

    final actionPlan = List<String>.from(_result?['actionPlan'] ?? []);

    final whenToSeekHelp = _result?['whenToSeekHelp'] ?? '';

    final supportMessage = _result?['supportMessage'] ?? '';

    final safetyRecommendation = _result?['safetyRecommendation'] ?? '';

    final risk = riskLevel.toString().toUpperCase();

    final Color riskColor = risk == 'CRITICAL' || risk == 'HIGH'
        ? const Color(0xFFE74D65)
        : risk == 'MEDIUM'
        ? const Color(0xFFE49B48)
        : const Color(0xFF36A99D);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.analytics_outlined, color: Color(0xFF7965C1), size: 23),
            SizedBox(width: 9),
            Text(
              'AI Analysis Results',
              style: TextStyle(
                color: Color(0xFF25243A),
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),

        const SizedBox(height: 17),

        _buildSectionTitle('Problem Category'),
        _buildCard(
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFF1EDFC),
                child: Icon(Icons.psychology_rounded, color: Color(0xFF7965C1)),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  category.replaceAll('_', ' '),
                  style: const TextStyle(
                    color: Color(0xFF25243A),
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 17),

        _buildSectionTitle('Risk Level'),
        _buildCard(
          child: Row(
            children: [
              Icon(Icons.shield_rounded, color: riskColor, size: 27),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  risk,
                  style: TextStyle(
                    color: riskColor,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: riskColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Risk Assessment',
                  style: TextStyle(
                    color: riskColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 17),

        _buildSectionTitle('Situation'),
        _buildCard(
          child: Text(
            summary,
            style: const TextStyle(
              color: Color(0xFF25243A),
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ),

        const SizedBox(height: 17),

        if (keyPoints.isNotEmpty) ...[
          _buildSectionTitle('Key Points'),
          _buildList(keyPoints),
          const SizedBox(height: 17),
        ],

        if (actionPlan.isNotEmpty) ...[
          _buildSectionTitle('Action Plan'),
          _buildList(actionPlan),
          const SizedBox(height: 17),
        ],

        if (whenToSeekHelp.isNotEmpty &&
            whenToSeekHelp != 'NOT_APPLICABLE') ...[
          _buildSectionTitle('When to Seek Help'),
          _buildCard(
            child: Text(
              whenToSeekHelp,
              style: const TextStyle(
                color: Color(0xFF25243A),
                fontSize: 14,
                height: 1.6,
              ),
            ),
          ),
          const SizedBox(height: 17),
        ],

        if (safetyRecommendation.isNotEmpty &&
            safetyRecommendation != 'NOT_APPLICABLE') ...[
          _buildSectionTitle('Safety Recommendation'),
          _buildCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  color: Color(0xFF7965C1),
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    safetyRecommendation,
                    style: const TextStyle(
                      color: Color(0xFF25243A),
                      fontSize: 14,
                      height: 1.6,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 17),
        ],

        if (risk == 'HIGH' || risk == 'CRITICAL') ...[
          _buildSectionTitle('Immediate Safety Actions'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0F1),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFFFDDE2)),
            ),
            child: Column(
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFE74D65),
                      size: 24,
                    ),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Your situation may require immediate attention.',
                        style: TextStyle(
                          color: Color(0xFF25243A),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),

                SizedBox(
                  width: double.infinity,
                  height: 49,
                  child: ElevatedButton.icon(
                    onPressed: _callEmergency,
                    icon: const Icon(Icons.call),
                    label: const Text('CALL EMERGENCY 112'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE74D65),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                SizedBox(
                  width: double.infinity,
                  height: 49,
                  child: OutlinedButton.icon(
                    onPressed: _shareCurrentLocation,
                    icon: const Icon(Icons.location_on_outlined),
                    label: const Text('SHARE MY LOCATION'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF25243A),
                      side: const BorderSide(color: Color(0xFF7965C1)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                SizedBox(
                  width: double.infinity,
                  height: 49,
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : _activateSosFromAi,
                    icon: const Icon(Icons.warning_rounded),
                    label: const Text('ACTIVATE SOS'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7965C1),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 17),
        ],

        if (supportMessage.isNotEmpty) ...[
          _buildSectionTitle('A Message for You'),
          _buildCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.favorite_rounded,
                  color: Color(0xFFD96C8B),
                  size: 23,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    supportMessage,
                    style: const TextStyle(
                      color: Color(0xFF25243A),
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF25243A),
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFECE9F5)),
      ),
      child: child,
    );
  }

  Widget _buildList(List<String> items) {
    return Column(
      children: items.map((item) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 9),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFECE9F5)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF36A99D),
                size: 19,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  item,
                  style: const TextStyle(
                    color: Color(0xFF25243A),
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
