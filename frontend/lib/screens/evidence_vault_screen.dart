import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

import '../services/evidence_service.dart';

class EvidenceVaultScreen extends StatefulWidget {
  const EvidenceVaultScreen({super.key});

  @override
  State<EvidenceVaultScreen> createState() => _EvidenceVaultScreenState();
}

class _EvidenceVaultScreenState extends State<EvidenceVaultScreen> {
  static const Color primaryPurple = Color(0xFF7965C1);

  final ImagePicker _imagePicker = ImagePicker();

  List<Map<String, dynamic>> evidenceList = [];
  bool isLoading = true;
  bool isUploading = false;

  @override
  void initState() {
    super.initState();
    loadEvidence();
  }

  Future<void> loadEvidence() async {
    if (mounted) {
      setState(() => isLoading = true);
    }

    try {
      final result = await EvidenceService.getEvidence();
      final List items = result['evidences'] ?? [];

      if (!mounted) return;

      setState(() {
        evidenceList = items
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);
      showMessage('Could not load evidence: $e');
    }
  }

  Future<void> addEvidence(String type) async {
    try {
      File? selectedFile;

      if (type == 'Photo') {
        final XFile? image = await _imagePicker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 90,
        );

        if (image != null) {
          selectedFile = File(image.path);
        }
      } else if (type == 'Video') {
        final XFile? video = await _imagePicker.pickVideo(
          source: ImageSource.gallery,
        );

        if (video != null) {
          selectedFile = File(video.path);
        }
      } else if (type == 'Audio') {
        final List<PlatformFile> result = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['mp3', 'wav', 'm4a', 'aac', 'ogg'],
        );

        if (result.isNotEmpty && result.first.path != null) {
          selectedFile = File(result.first.path!);
        }
      } else if (type == 'Document') {
        final List<PlatformFile> result = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf', 'doc', 'docx', 'txt'],
        );

        if (result.isNotEmpty && result.first.path != null) {
          selectedFile = File(result.first.path!);
        }
      }

      if (selectedFile == null) return;
      if (!mounted) return;

      setState(() => isUploading = true);

      await EvidenceService.uploadEvidence(selectedFile);

      if (!mounted) return;

      setState(() => isUploading = false);
      showMessage('$type uploaded successfully!');

      await loadEvidence();
    } catch (e) {
      if (!mounted) return;

      setState(() => isUploading = false);
      showMessage('Upload failed: $e');
    }
  }

  Future<void> deleteEvidence(Map<String, dynamic> item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Evidence?'),
        content: Text('Delete "${item['originalName']}" permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await EvidenceService.deleteEvidence(item['id'].toString());

      if (!mounted) return;

      showMessage('Evidence deleted successfully');
      await loadEvidence();
    } catch (e) {
      if (!mounted) return;
      showMessage('Delete failed: $e');
    }
  }

  Future<void> openEvidence(Map<String, dynamic> item) async {
    try {
      await EvidenceService.downloadEvidence(
        item['id'].toString(),
        item['originalName'].toString(),
      );
    } catch (e) {
      if (!mounted) return;
      showMessage('Could not open file: $e');
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  IconData getEvidenceIcon(String? type) {
    switch (type) {
      case 'PHOTO':
        return Icons.image_outlined;
      case 'VIDEO':
        return Icons.videocam_outlined;
      case 'AUDIO':
        return Icons.mic_none;
      default:
        return Icons.description_outlined;
    }
  }

  String formatSize(dynamic size) {
    final bytes = int.tryParse(size.toString()) ?? 0;

    if (bytes < 1024) {
      return '$bytes B';
    }

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FC),
      appBar: AppBar(
        title: const Text(
          'Evidence Vault',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(onPressed: loadEvidence, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: loadEvidence,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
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
                        Icon(
                          Icons.shield_outlined,
                          color: primaryPurple,
                          size: 38,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Your Safety Evidence',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Keep important photos, videos, audio recordings '
                          'and documents together in one place.',
                          style: TextStyle(color: Colors.black54, height: 1.5),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    'Add Evidence',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 14),

                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.5,
                    children: [
                      _addCard('Photo', Icons.image_outlined),
                      _addCard('Video', Icons.videocam_outlined),
                      _addCard('Audio', Icons.mic_none),
                      _addCard('Document', Icons.description_outlined),
                    ],
                  ),

                  const SizedBox(height: 28),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'My Evidence',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${evidenceList.length} Files',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  if (isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(30),
                        child: CircularProgressIndicator(color: primaryPurple),
                      ),
                    )
                  else if (evidenceList.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 35,
                        horizontal: 20,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.folder_open_outlined,
                            size: 48,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No Evidence Added Yet',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Your saved evidence will appear here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  else
                    ...evidenceList.map(
                      (item) => Card(
                        color: Colors.white,
                        margin: const EdgeInsets.only(bottom: 9),
                        child: ListTile(
                          onTap: () => openEvidence(item),
                          leading: Icon(
                            getEvidenceIcon(item['fileType']?.toString()),
                            color: primaryPurple,
                            size: 29,
                          ),
                          title: Text(
                            item['originalName']?.toString() ?? 'Evidence',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${item['fileType']} • '
                            '${formatSize(item['fileSize'])}',
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'open') {
                                openEvidence(item);
                              } else if (value == 'delete') {
                                deleteEvidence(item);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'open',
                                child: Text('Open / Download'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(
                                  'Delete',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  const SizedBox(height: 20),

                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, color: Colors.orange),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Your evidence is stored on the backend server. '
                            'Cloud backup is not enabled yet. Keep your '
                            'original copies safely.',
                            style: TextStyle(
                              color: Colors.black87,
                              height: 1.4,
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

          if (isUploading)
            Positioned.fill(
              child: Container(
                color: Colors.black26,
                child: const Center(
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.all(22),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: primaryPurple),
                          SizedBox(height: 14),
                          Text('Uploading evidence...'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _addCard(String title, IconData icon) {
    return InkWell(
      onTap: isUploading ? null : () => addEvidence(title),
      borderRadius: BorderRadius.circular(15),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: primaryPurple.withOpacity(0.15)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 30, color: primaryPurple),
            const SizedBox(height: 8),
            Text(
              'Add $title',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
