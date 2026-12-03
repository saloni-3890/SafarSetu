import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/digital_id_service.dart';

class DigitalIDScreen extends StatefulWidget {
  const DigitalIDScreen({super.key});

  @override
  State<DigitalIDScreen> createState() => _DigitalIDScreenState();
}

class _DigitalIDScreenState extends State<DigitalIDScreen> {
  final DigitalIDService service = DigitalIDService();
  final TextEditingController verifyController = TextEditingController();

  Map<String, dynamic>? digitalID;
  Map<String, dynamic>? verificationResult;

  bool loading = false;
  bool verifying = false;

  static const Color purple = Color(0xFF7965C1);
  static const Color navy = Color(0xFF25243A);

  Future<void> loadDigitalID() async {
    setState(() {
      loading = true;
      verificationResult = null;
    });

    final result = await service.createOrGetDigitalID();

    if (!mounted) return;

    setState(() {
      loading = false;
      if (result['success'] == true) {
        digitalID = Map<String, dynamic>.from(result['digitalID']);
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result['message'] ?? 'Request completed')),
    );
  }

  Future<void> verifyDigitalID() async {
    final idNumber = verifyController.text.trim();

    if (idNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a Digital ID number')),
      );
      return;
    }

    setState(() {
      verifying = true;
      verificationResult = null;
    });

    final result = await service.verifyDigitalID(idNumber);

    if (!mounted) return;

    setState(() {
      verifying = false;
      verificationResult = result;
    });
  }

  @override
  void dispose() {
    verifyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final idNumber = digitalID?['idNumber']?.toString() ?? '';
    final status = digitalID?['status']?.toString() ?? 'PENDING';

    return Scaffold(
      backgroundColor: const Color(0xFFF9F8FD),
      appBar: AppBar(
        title: const Text(
          'Tourist Digital ID',
          style: TextStyle(color: navy, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFFF9F8FD),
        foregroundColor: navy,
        elevation: 0,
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
                    colors: [Color(0xFF6553AC), Color(0xFF8976D0)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.verified_user_rounded,
                      color: Colors.white,
                      size: 38,
                    ),
                    SizedBox(height: 14),
                    Text(
                      'Your Blockchain Digital ID',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'A secure digital travel identity backed by Hyperledger Fabric.',
                      style: TextStyle(color: Colors.white, height: 1.5),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              if (digitalID == null) ...[
                const Text(
                  'Generate your Digital ID',
                  style: TextStyle(
                    color: navy,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your ID will be created on the blockchain. If it already exists, your existing ID will be displayed.',
                  style: TextStyle(color: Colors.black54, height: 1.5),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: loading ? null : loadDigitalID,
                    icon: loading
                        ? const SizedBox(
                            height: 19,
                            width: 19,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.add_card_rounded),
                    label: Text(
                      loading ? 'PLEASE WAIT...' : 'GENERATE / LOAD DIGITAL ID',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: purple,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ] else ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFECE9F5)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.badge_rounded, size: 42, color: purple),
                      const SizedBox(height: 12),
                      const Text(
                        'YOUR DIGITAL ID NUMBER',
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        idNumber,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: navy,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 17),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: status == 'VERIFIED'
                              ? Colors.green.shade50
                              : Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: status == 'VERIFIED'
                                ? Colors.green.shade700
                                : Colors.orange.shade800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Digital ID QR Code',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: navy,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      QrImageView(
                        data: idNumber,
                        version: QrVersions.auto,
                        size: 190,
                        backgroundColor: Colors.white,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Scan this QR code to get the Digital ID number for verification.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.black54, fontSize: 12),
                      ),
                      const SizedBox(height: 15),
                      if (digitalID?['issuer'] != null)
                        Text('Issuer: ${digitalID!['issuer']}'),
                      if (digitalID?['verifiedAt'] != null)
                        Text('Verified at: ${digitalID!['verifiedAt']}'),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: loading ? null : loadDigitalID,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Refresh Digital ID'),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 28),
              const Divider(),
              const SizedBox(height: 18),

              const Text(
                'Verify a Digital ID',
                style: TextStyle(
                  color: navy,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter a Digital ID number to verify its authenticity against the blockchain.',
                style: TextStyle(color: Colors.black54, height: 1.5),
              ),
              const SizedBox(height: 14),

              TextField(
                controller: verifyController,
                decoration: InputDecoration(
                  hintText: 'Example: SAFAR-1-1796295974471',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                  prefixIcon: const Icon(Icons.badge_outlined),
                ),
              ),
              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: verifying ? null : verifyDigitalID,
                  icon: verifying
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.verified_outlined),
                  label: Text(
                    verifying ? 'VERIFYING...' : 'VERIFY ON BLOCKCHAIN',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF25877E),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),

              if (verificationResult != null) ...[
                const SizedBox(height: 16),
                _verificationCard(verificationResult!),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _verificationCard(Map<String, dynamic> result) {
    final valid = result['valid'] == true;
    final status = result['status']?.toString() ?? 'ERROR';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: valid ? Colors.green.shade50 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: valid ? Colors.green.shade200 : Colors.red.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                valid ? Icons.verified_rounded : Icons.error_outline,
                color: valid ? Colors.green : Colors.red,
                size: 27,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  valid ? 'GENUINE DIGITAL ID' : 'VERIFICATION FAILED',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: valid ? Colors.green.shade800 : Colors.red.shade800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text('Status: $status'),
          const SizedBox(height: 5),
          Text(result['message']?.toString() ?? 'No verification message'),
          if (result['digitalID'] != null) ...[
            const SizedBox(height: 8),
            Text('ID: ${result['digitalID']['idNumber'] ?? '-'}'),
            Text('Issuer: ${result['digitalID']['issuer'] ?? '-'}'),
          ],
        ],
      ),
    );
  }
}
