import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SirenScreen extends StatefulWidget {
  const SirenScreen({super.key});

  @override
  State<SirenScreen> createState() => _SirenScreenState();
}

class _SirenScreenState extends State<SirenScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();

  bool isPlaying = false;

  @override
  void dispose() {
    _audioPlayer.stop();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> startSiren() async {
    try {
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);

      await _audioPlayer.play(AssetSource('sounds/siren.wav'));

      await HapticFeedback.vibrate();

      if (!mounted) return;

      setState(() {
        isPlaying = true;
      });
    } catch (e) {
      debugPrint('Siren error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to start siren: $e')));
    }
  }

  Future<void> stopSiren() async {
    await _audioPlayer.stop();

    if (!mounted) return;

    setState(() {
      isPlaying = false;
    });
  }

  @override
  @override
  Widget build(BuildContext context) {
    const Color primaryPurple = Color(0xFF7965C1);
    const Color darkNavy = Color(0xFF25243A);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F8FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Emergency Siren',
          style: TextStyle(fontWeight: FontWeight.bold, color: darkNavy),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Spacer(),

            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: isPlaying ? 200 : 175,
              height: isPlaying ? 200 : 175,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isPlaying
                    ? const Color(0xFFFFE4E8)
                    : const Color(0xFFF1EDFC),
                border: Border.all(
                  color: isPlaying
                      ? const Color(0xFFE74D65)
                      : primaryPurple.withValues(alpha: 0.25),
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isPlaying ? const Color(0xFFE74D65) : primaryPurple)
                        .withValues(alpha: 0.15),
                    blurRadius: 25,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  Icons.notifications_active_rounded,
                  size: 90,
                  color: isPlaying ? const Color(0xFFE74D65) : primaryPurple,
                ),
              ),
            ),

            const SizedBox(height: 35),

            Text(
              isPlaying ? 'SIREN ACTIVE' : 'Emergency Siren',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: darkNavy,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              isPlaying
                  ? 'The emergency alarm is currently playing. Tap below to stop it.'
                  : 'Use the emergency siren to attract attention and alert people when you feel unsafe.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
                height: 1.6,
              ),
            ),

            const SizedBox(height: 25),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: primaryPurple.withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isPlaying ? Icons.volume_up_rounded : Icons.shield_outlined,
                    color: isPlaying ? const Color(0xFFE74D65) : primaryPurple,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isPlaying
                          ? 'Alarm is running continuously'
                          : 'Ready to activate emergency alarm',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: darkNavy,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(),

            SizedBox(
              width: double.infinity,
              height: 58,
              child: ElevatedButton.icon(
                onPressed: isPlaying ? stopSiren : startSiren,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isPlaying
                      ? const Color(0xFFE74D65)
                      : primaryPurple,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: Icon(
                  isPlaying ? Icons.stop_rounded : Icons.volume_up_rounded,
                ),
                label: Text(
                  isPlaying ? 'STOP SIREN' : 'START SIREN',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 15),

            Text(
              'Use responsibly in emergency situations.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
