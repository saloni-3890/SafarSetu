import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

class FakeCallScreen extends StatefulWidget {
  const FakeCallScreen({super.key});

  @override
  State<FakeCallScreen> createState() => _FakeCallScreenState();
}

class _FakeCallScreenState extends State<FakeCallScreen> {
  final TextEditingController callerController = TextEditingController(
    text: 'Mom',
  );

  int selectedDelay = 5;
  Timer? timer;

  bool callStarted = false;

  @override
  void dispose() {
    timer?.cancel();
    callerController.dispose();
    super.dispose();
  }

  void startFakeCall() {
    final callerName = callerController.text.trim();

    if (callerName.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter caller name')));
      return;
    }

    setState(() {
      callStarted = true;
    });

    timer = Timer(Duration(seconds: selectedDelay), () {
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => IncomingCallScreen(callerName: callerName),
        ),
      );
    });
  }

  void cancelFakeCall() {
    timer?.cancel();

    setState(() {
      callStarted = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    const primaryPurple = Color(0xFF7965C1);
    const lightPurple = Color(0xFFF1EDFC);
    const darkNavy = Color(0xFF25243A);
    const softBackground = Color(0xFFF9F8FD);

    return Scaffold(
      backgroundColor: softBackground,
      appBar: AppBar(
        backgroundColor: softBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: darkNavy),
        title: const Text(
          'Fake Call',
          style: TextStyle(
            color: darkNavy,
            fontWeight: FontWeight.bold,
            fontSize: 21,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF7965C1), Color(0xFF9B87D8)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: primaryPurple.withValues(alpha: 0.20),
                              blurRadius: 15,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(
                                Icons.phone_callback_rounded,
                                color: Colors.white,
                                size: 38,
                              ),
                            ),
                            const SizedBox(height: 22),
                            const Text(
                              'Fake Call Simulator',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 9),
                            Text(
                              'Create a simulated incoming call whenever '
                              'you need a reason to step away from an '
                              'uncomfortable situation.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 14,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      const Text(
                        'Caller Details',
                        style: TextStyle(
                          color: darkNavy,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 13),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFECE8F7)),
                        ),
                        child: TextField(
                          controller: callerController,
                          enabled: !callStarted,
                          decoration: InputDecoration(
                            labelText: 'Caller Name',
                            hintText: 'e.g. Mom, Dad, Friend',
                            prefixIcon: const Icon(
                              Icons.person_outline,
                              color: primaryPurple,
                            ),
                            filled: true,
                            fillColor: softBackground,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            disabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 25),
                      const Text(
                        'Schedule Your Call',
                        style: TextStyle(
                          color: darkNavy,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        'Choose when your simulated call should arrive.',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [5, 10, 30].map((seconds) {
                          final selected = selectedDelay == seconds;

                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 9),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(15),
                                onTap: callStarted
                                    ? null
                                    : () {
                                        setState(() {
                                          selectedDelay = seconds;
                                        });
                                      },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 17,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? lightPurple
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(15),
                                    border: Border.all(
                                      color: selected
                                          ? primaryPurple
                                          : const Color(0xFFECE8F7),
                                      width: selected ? 1.7 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        '$seconds',
                                        style: TextStyle(
                                          color: selected
                                              ? primaryPurple
                                              : darkNavy,
                                          fontSize: 23,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        'seconds',
                                        style: TextStyle(
                                          color: selected
                                              ? primaryPurple
                                              : Colors.grey.shade600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 22),
                      if (callStarted)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3E8),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.notifications_active_outlined,
                                color: Color(0xFFE68A36),
                              ),
                              SizedBox(width: 11),
                              Expanded(
                                child: Text(
                                  'Your fake call is scheduled. Get ready!',
                                  style: TextStyle(
                                    color: Color(0xFFAD672A),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 15),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: callStarted
                    ? OutlinedButton.icon(
                        onPressed: cancelFakeCall,
                        icon: const Icon(Icons.close_rounded),
                        label: const Text(
                          'CANCEL FAKE CALL',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      )
                    : ElevatedButton.icon(
                        onPressed: startFakeCall,
                        icon: const Icon(Icons.phone_rounded),
                        label: const Text(
                          'START FAKE CALL',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryPurple,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  'For safety situations only',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// INCOMING CALL SCREEN
// ============================================================

class IncomingCallScreen extends StatefulWidget {
  final String callerName;

  const IncomingCallScreen({super.key, required this.callerName});

  @override
  State<IncomingCallScreen> createState() => _IncomingCallScreenState();
}

class _IncomingCallScreenState extends State<IncomingCallScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _startRingtone();
  }

  Future<void> _startRingtone() async {
    try {
      await HapticFeedback.vibrate();

      await _audioPlayer.setReleaseMode(ReleaseMode.loop);

      await _audioPlayer.play(AssetSource('sounds/ringtone.mp3'));
    } catch (e) {
      debugPrint('Ringtone error: $e');
    }
  }

  Future<void> _stopRingtone() async {
    await _audioPlayer.stop();
    await _audioPlayer.dispose();
  }

  @override
  void dispose() {
    _audioPlayer.stop();
    _audioPlayer.dispose();
    super.dispose();
  }

  void acceptCall() async {
    await _stopRingtone();

    if (!mounted) return;

    Navigator.pop(context);
  }

  void declineCall() async {
    await _stopRingtone();

    if (!mounted) return;

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black87,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 80),

            const Text(
              'Incoming Call',
              style: TextStyle(color: Colors.white70, fontSize: 18),
            ),

            const SizedBox(height: 35),

            const CircleAvatar(
              radius: 65,
              backgroundColor: Colors.white24,
              child: Icon(Icons.person, size: 75, color: Colors.white),
            ),

            const SizedBox(height: 25),

            Text(
              widget.callerName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            const Text(
              'Mobile',
              style: TextStyle(color: Colors.white60, fontSize: 16),
            ),

            const Spacer(),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 55),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      FloatingActionButton(
                        heroTag: 'decline',
                        backgroundColor: Colors.red,
                        onPressed: declineCall,
                        child: const Icon(Icons.call_end, color: Colors.white),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Decline',
                        style: TextStyle(color: Colors.white),
                      ),
                    ],
                  ),

                  Column(
                    children: [
                      FloatingActionButton(
                        heroTag: 'accept',
                        backgroundColor: Colors.green,
                        onPressed: acceptCall,
                        child: const Icon(Icons.call, color: Colors.white),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Accept',
                        style: TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }
}
