import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../services/sos_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Color voicePurple = Color(0xFF7965C1);
const Color voiceNavy = Color(0xFF25243A);
const Color voiceBackground = Color(0xFFF9F8FD);

class VoiceProtectionScreen extends StatefulWidget {
  const VoiceProtectionScreen({super.key});

  @override
  State<VoiceProtectionScreen> createState() => _VoiceProtectionScreenState();
}

class _VoiceProtectionScreenState extends State<VoiceProtectionScreen> {
  final TextEditingController phraseController = TextEditingController(
    text: 'Help me',
  );
  final SpeechToText speech = SpeechToText();
  final SosService sosService = SosService();
  bool isListening = false;
  String recognizedWords = '';
  bool phraseDetected = false;
  bool voiceProtectionEnabled = false;
  bool panicPhraseEnabled = true;
  bool loudSoundAlertEnabled = false;
  Future<void> startVoiceDetection() async {
    bool available = await speech.initialize(
      onStatus: (status) {
        if (status == 'notListening' && mounted) {
          setState(() {
            isListening = false;
          });
        }
      },
      onError: (error) {
        debugPrint('Speech Recognition Error: $error');
      },
    );

    if (!available) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Speech recognition is not available.')),
      );
      return;
    }

    setState(() {
      isListening = true;
      recognizedWords = '';
      phraseDetected = false;
    });

    await speech.listen(
      onResult: (result) {
        if (!mounted) return;

        setState(() {
          recognizedWords = result.recognizedWords;
        });

        if (!phraseDetected &&
            phraseController.text.trim().isNotEmpty &&
            recognizedWords.toLowerCase().contains(
              phraseController.text.trim().toLowerCase(),
            )) {
          phraseDetected = true;
          speech.stop();

          setState(() {
            isListening = false;
          });

          showVoiceSOSDialog();
        }
      },
    );
  }

  void showVoiceSOSDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Emergency Phrase Detected!'),
        content: const Text(
          'Your emergency phrase was detected. Do you want to activate SOS?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);

              try {
                final success = await sosService.activateSOS();

                if (!mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'SOS Activated! Emergency contacts notified.'
                          : 'SOS could not be activated.',
                    ),
                  ),
                );
              } catch (e) {
                if (!mounted) return;

                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('SOS failed: $e')));
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('ACTIVATE SOS'),
          ),
        ],
      ),
    );
  }

  Future<void> stopVoiceDetection() async {
    await speech.stop();

    if (mounted) {
      setState(() {
        isListening = false;
      });
    }
  }

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      voiceProtectionEnabled = prefs.getBool('voiceProtectionEnabled') ?? false;

      panicPhraseEnabled = prefs.getBool('panicPhraseEnabled') ?? true;

      loudSoundAlertEnabled = prefs.getBool('loudSoundAlertEnabled') ?? false;

      phraseController.text = prefs.getString('emergencyPhrase') ?? 'Help me';
    });
  }

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  @override
  void dispose() {
    speech.stop();
    phraseController.dispose();
    super.dispose();
  }

  Future<void> saveSettings() async {
    if (panicPhraseEnabled && phraseController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an emergency phrase')),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool('voiceProtectionEnabled', voiceProtectionEnabled);

    await prefs.setBool('panicPhraseEnabled', panicPhraseEnabled);

    await prefs.setBool('loudSoundAlertEnabled', loudSoundAlertEnabled);

    await prefs.setString('emergencyPhrase', phraseController.text.trim());

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Voice Protection settings saved successfully'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: voiceBackground,
      appBar: AppBar(
        title: const Text(
          'Voice Protection',
          style: TextStyle(color: voiceNavy, fontWeight: FontWeight.bold),
        ),
        backgroundColor: voiceBackground,
        elevation: 0,
        iconTheme: const IconThemeData(color: voiceNavy),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFDA8BA7), Color(0xFFD96C8B)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.mic_rounded, color: Colors.white, size: 38),
                    SizedBox(height: 15),
                    Text(
                      'Your Voice, Your Safety',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Configure emergency voice phrases and '
                      'sound alert preferences.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              Container(
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: const Color(0xFFECE9F5)),
                ),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Voice Protection',
                    style: TextStyle(
                      color: voiceNavy,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: const Text(
                    'Enable voice protection preferences',
                    style: TextStyle(fontSize: 12),
                  ),
                  activeThumbColor: voicePurple,
                  value: voiceProtectionEnabled,
                  onChanged: (value) {
                    setState(() {
                      voiceProtectionEnabled = value;
                    });
                  },
                ),
              ),

              const SizedBox(height: 22),

              const Text(
                'Emergency Voice Settings',
                style: TextStyle(
                  color: voiceNavy,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 13),

              Container(
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: const Color(0xFFECE9F5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Panic Phrase',
                        style: TextStyle(
                          color: voiceNavy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Configure a personal emergency phrase.',
                        style: TextStyle(fontSize: 12),
                      ),
                      activeThumbColor: voicePurple,
                      value: panicPhraseEnabled,
                      onChanged: voiceProtectionEnabled
                          ? (value) {
                              setState(() {
                                panicPhraseEnabled = value;
                              });
                            }
                          : null,
                    ),

                    if (panicPhraseEnabled) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Your Emergency Phrase',
                        style: TextStyle(
                          color: voiceNavy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 9),
                      TextField(
                        controller: phraseController,
                        enabled: voiceProtectionEnabled,
                        decoration: InputDecoration(
                          hintText: 'Enter emergency phrase',
                          prefixIcon: const Icon(
                            Icons.record_voice_over_rounded,
                            color: voicePurple,
                          ),
                          filled: true,
                          fillColor: voiceBackground,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (voiceProtectionEnabled && panicPhraseEnabled) ...[
                const SizedBox(height: 15),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: isListening
                        ? stopVoiceDetection
                        : startVoiceDetection,
                    icon: Icon(
                      isListening ? Icons.stop_rounded : Icons.mic_rounded,
                    ),
                    label: Text(
                      isListening ? 'Stop Listening' : 'Start Voice Detection',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isListening ? Colors.red : voicePurple,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),

                if (recognizedWords.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text('Recognized: $recognizedWords'),
                ],
              ],
              const SizedBox(height: 15),

              Container(
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: const Color(0xFFECE9F5)),
                ),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Loud Sound Alert',
                    style: TextStyle(
                      color: voiceNavy,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Enable preference for loud sound alerts.',
                    style: TextStyle(fontSize: 12),
                  ),
                  activeThumbColor: voicePurple,
                  value: loudSoundAlertEnabled,
                  onChanged: voiceProtectionEnabled
                      ? (value) {
                          setState(() {
                            loudSoundAlertEnabled = value;
                          });
                        }
                      : null,
                ),
              ),

              const SizedBox(height: 22),

              SizedBox(
                width: double.infinity,
                height: 53,
                child: ElevatedButton.icon(
                  onPressed: saveSettings,
                  icon: const Icon(Icons.save_rounded),
                  label: const Text(
                    'Save Settings',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: voicePurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
