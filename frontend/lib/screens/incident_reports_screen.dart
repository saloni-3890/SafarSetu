import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../services/incident_report_service.dart';

class IncidentReportsScreen extends StatefulWidget {
  const IncidentReportsScreen({super.key});

  @override
  State<IncidentReportsScreen> createState() => _IncidentReportsScreenState();
}

class _IncidentReportsScreenState extends State<IncidentReportsScreen> {
  static const Color navy = Color(0xFF25243A);
  static const Color teal = Color(0xFF36A99D);
  static const Color background = Color(0xFFF6F8FA);

  final _formKey = GlobalKey<FormState>();

  final _incidentTypeController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _peopleController = TextEditingController();
  final _witnessController = TextEditingController();
  final _authorityController = TextEditingController();

  final List<String> categories = [
    'Harassment',
    'Stalking',
    'Suspicious Activity',
    'Physical Assault',
    'Verbal Abuse',
    'Theft',
    'Threat',
    'Unsafe Location',
    'Transport-related Incident',
    'Other',
  ];

  String? selectedCategory;
  String selectedSeverity = 'Medium';

  DateTime incidentDateTime = DateTime.now();

  double? latitude;
  double? longitude;

  bool immediateDanger = false;
  bool authorityInformed = false;

  bool isLoading = true;
  bool isSubmitting = false;
  bool isGettingLocation = false;

  String? loadError;

  List<Map<String, dynamic>> reports = [];

  @override
  void initState() {
    super.initState();
    loadReports();
  }

  @override
  void dispose() {
    _incidentTypeController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _peopleController.dispose();
    _witnessController.dispose();
    _authorityController.dispose();
    super.dispose();
  }

  Future<void> loadReports() async {
    setState(() {
      isLoading = true;
      loadError = null;
    });

    try {
      final result = await IncidentReportService.getReports();

      if (!mounted) return;

      setState(() {
        reports = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loadError = e.toString().replaceFirst('Exception: ', '');
        isLoading = false;
      });
    }
  }

  Future<void> captureLocation() async {
    setState(() => isGettingLocation = true);

    try {
      final enabled = await Geolocator.isLocationServiceEnabled();

      if (!enabled) {
        throw Exception('Please enable GPS/location services.');
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Location permission is required.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      setState(() {
        latitude = position.latitude;
        longitude = position.longitude;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('GPS location captured successfully.'),
          backgroundColor: teal,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isGettingLocation = false);
      }
    }
  }

  Future<void> chooseIncidentDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: incidentDateTime,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(incidentDateTime),
    );

    if (pickedTime == null || !mounted) return;

    setState(() {
      incidentDateTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  Future<void> submitReport() async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an incident category.')),
      );
      return;
    }

    setState(() => isSubmitting = true);

    try {
      await IncidentReportService.createReport(
        category: selectedCategory!,
        incidentType: _incidentTypeController.text.trim(),
        severity: selectedSeverity,
        incidentDateTime: incidentDateTime,
        locationDescription: _locationController.text.trim(),
        latitude: latitude,
        longitude: longitude,
        description: _descriptionController.text.trim(),
        peopleInvolved: _peopleController.text.trim(),
        witnessDetails: _witnessController.text.trim(),
        immediateDanger: immediateDanger,
        authorityInformed: authorityInformed,
        authorityDetails: _authorityController.text.trim(),
      );

      if (!mounted) return;

      _clearForm();

      await loadReports();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Incident report submitted successfully.'),
          backgroundColor: teal,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isSubmitting = false);
      }
    }
  }

  void _clearForm() {
    _incidentTypeController.clear();
    _locationController.clear();
    _descriptionController.clear();
    _peopleController.clear();
    _witnessController.clear();
    _authorityController.clear();

    setState(() {
      selectedCategory = null;
      selectedSeverity = 'Medium';
      incidentDateTime = DateTime.now();
      latitude = null;
      longitude = null;
      immediateDanger = false;
      authorityInformed = false;
    });
  }

  String formatDate(dynamic value) {
    if (value == null) return 'Date unavailable';

    final date = DateTime.tryParse(value.toString());
    if (date == null) return value.toString();

    final d = date.toLocal();

    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/'
        '${d.year}  '
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  }

  Color severityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'low':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'high':
        return Colors.deepOrange;
      case 'critical':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget sectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: navy,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.black54, fontSize: 12),
          ),
        ],
      ),
    );
  }

  InputDecoration fieldDecoration(
    String hint, {
    IconData? icon,
    int radius = 12,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon, color: teal),
      filled: true,
      fillColor: const Color(0xFFFAFBFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius.toDouble()),
        borderSide: const BorderSide(color: Color(0xFFE1E6EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius.toDouble()),
        borderSide: const BorderSide(color: Color(0xFFE1E6EB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius.toDouble()),
        borderSide: const BorderSide(color: teal, width: 1.5),
      ),
    );
  }

  Widget buildReportCard(Map<String, dynamic> report) {
    final severity = report['severity']?.toString() ?? 'Medium';
    final category = report['category']?.toString() ?? 'Incident';
    final status = report['status']?.toString() ?? 'SUBMITTED';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE9EDF1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  category,
                  style: const TextStyle(
                    color: navy,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: severityColor(severity).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  severity,
                  style: TextStyle(
                    color: severityColor(severity),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _reportInfo(
            Icons.calendar_today_outlined,
            formatDate(report['incidentDateTime']),
          ),
          const SizedBox(height: 7),
          _reportInfo(
            Icons.location_on_outlined,
            report['locationDescription']?.toString() ?? 'Not provided',
          ),
          const SizedBox(height: 10),
          Text(
            report['description']?.toString() ?? '',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.black87, height: 1.4),
          ),
          const Divider(height: 22),
          Row(
            children: [
              const Icon(Icons.circle, color: teal, size: 8),
              const SizedBox(width: 7),
              Text(
                status.replaceAll('_', ' '),
                style: const TextStyle(
                  color: teal,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Text(
                'ID: ${report['id'] ?? '-'}',
                style: const TextStyle(color: Colors.black45, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _reportInfo(IconData icon, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: teal, size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(color: Colors.black54, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE9EDF1)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            sectionTitle(
              'Incident Information',
              'Tell us what kind of incident occurred.',
            ),
            DropdownButtonFormField<String>(
              value: selectedCategory,
              isExpanded: true,
              decoration: fieldDecoration(
                'Select incident category',
                icon: Icons.category_outlined,
              ),
              items: categories.map((category) {
                return DropdownMenuItem(value: category, child: Text(category));
              }).toList(),
              onChanged: isSubmitting
                  ? null
                  : (value) => setState(() => selectedCategory = value),
              validator: (value) =>
                  value == null ? 'Please select a category.' : null,
            ),
            const SizedBox(height: 13),
            TextFormField(
              controller: _incidentTypeController,
              decoration: fieldDecoration(
                'e.g. Verbal harassment, following, theft...',
                icon: Icons.edit_note,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Severity Level',
              style: TextStyle(fontWeight: FontWeight.w600, color: navy),
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['Low', 'Medium', 'High', 'Critical'].map((level) {
                final selected = selectedSeverity == level;
                final color = severityColor(level);

                return ChoiceChip(
                  label: Text(level),
                  selected: selected,
                  selectedColor: color.withOpacity(0.15),
                  labelStyle: TextStyle(
                    color: selected ? color : Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: selected ? color : Colors.grey.shade300,
                  ),
                  onSelected: isSubmitting
                      ? null
                      : (_) => setState(() => selectedSeverity = level),
                );
              }).toList(),
            ),
            sectionTitle('Date & Time', 'When did the incident happen?'),
            InkWell(
              onTap: isSubmitting ? null : chooseIncidentDate,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFBFC),
                  border: Border.all(color: const Color(0xFFE1E6EB)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.event_outlined, color: teal),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        formatDate(incidentDateTime.toIso8601String()),
                        style: const TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const Icon(Icons.edit_calendar, color: Colors.grey),
                  ],
                ),
              ),
            ),
            sectionTitle(
              'Incident Location',
              'Enter the location and optionally capture GPS coordinates.',
            ),
            TextFormField(
              controller: _locationController,
              maxLines: 2,
              decoration: fieldDecoration(
                'Area, street, landmark, city...',
                icon: Icons.location_on_outlined,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter the incident location.';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: isGettingLocation || isSubmitting
                  ? null
                  : captureLocation,
              icon: isGettingLocation
                  ? const SizedBox(
                      height: 17,
                      width: 17,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location),
              label: Text(
                isGettingLocation
                    ? 'Getting location...'
                    : latitude == null
                    ? 'Capture Current GPS Location'
                    : 'GPS Location Captured',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: teal,
                side: const BorderSide(color: teal),
              ),
            ),
            if (latitude != null && longitude != null)
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: Text(
                  'Lat: $latitude   Long: $longitude',
                  style: const TextStyle(color: Colors.black54, fontSize: 11),
                ),
              ),
            sectionTitle(
              'Incident Description',
              'Describe the incident in as much detail as possible.',
            ),
            TextFormField(
              controller: _descriptionController,
              maxLines: 5,
              maxLength: 1500,
              decoration: fieldDecoration(
                'What happened? Where and how did it happen? '
                'Include any details that may help...',
              ),
              validator: (value) {
                if (value == null || value.trim().length < 10) {
                  return 'Please provide at least 10 characters.';
                }
                return null;
              },
            ),
            sectionTitle(
              'People & Witnesses',
              'Optional information that may help understand the incident.',
            ),
            TextFormField(
              controller: _peopleController,
              maxLines: 2,
              decoration: fieldDecoration(
                'People involved or their description...',
                icon: Icons.people_outline,
              ),
            ),
            const SizedBox(height: 13),
            TextFormField(
              controller: _witnessController,
              maxLines: 2,
              decoration: fieldDecoration(
                'Witness names or contact details, if available...',
                icon: Icons.visibility_outlined,
              ),
            ),
            sectionTitle(
              'Safety & Authority Information',
              'Tell us whether the situation is still unsafe.',
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: teal,
              title: const Text(
                'Am I in immediate danger?',
                style: TextStyle(
                  color: navy,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              subtitle: const Text(
                'This records your response; it does not automatically send SOS.',
                style: TextStyle(fontSize: 11),
              ),
              value: immediateDanger,
              onChanged: isSubmitting
                  ? null
                  : (value) => setState(() => immediateDanger = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: teal,
              title: const Text(
                'Police / authority informed?',
                style: TextStyle(
                  color: navy,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              value: authorityInformed,
              onChanged: isSubmitting
                  ? null
                  : (value) => setState(() => authorityInformed = value),
            ),
            if (authorityInformed) ...[
              const SizedBox(height: 8),
              TextFormField(
                controller: _authorityController,
                maxLines: 2,
                decoration: fieldDecoration(
                  'Police station, complaint number or other details...',
                  icon: Icons.local_police_outlined,
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isSubmitting ? null : submitReport,
                icon: isSubmitting
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.send_outlined),
                label: Text(
                  isSubmitting
                      ? 'Submitting Report...'
                      : 'Submit Incident Report',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Incident Reports',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: navy,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: isLoading ? null : loadReports,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh reports',
          ),
        ],
      ),
      body: RefreshIndicator(
        color: teal,
        onRefresh: loadReports,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [navy, Color(0xFF39445C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.assignment_turned_in_outlined,
                      color: Color(0xFF65D4C6),
                      size: 35,
                    ),
                    SizedBox(height: 13),
                    Text(
                      'Report an Incident',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 7),
                    Text(
                      'Document a safety incident with its details, '
                      'location and severity. Your submitted reports '
                      'will be available in your account.',
                      style: TextStyle(color: Colors.white70, height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Create New Report',
                style: TextStyle(
                  color: navy,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              buildFormCard(),
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'My Reports',
                    style: TextStyle(
                      color: navy,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${reports.length} Reports',
                    style: const TextStyle(color: Colors.black54),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(25),
                    child: CircularProgressIndicator(color: teal),
                  ),
                )
              else if (loadError != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.cloud_off_outlined,
                        color: Colors.grey,
                        size: 38,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        loadError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: loadReports,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try Again'),
                      ),
                    ],
                  ),
                )
              else if (reports.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.folder_open_outlined,
                        color: Colors.grey,
                        size: 42,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No incident reports yet',
                        style: TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Your submitted reports will appear here.',
                        style: TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                )
              else
                ...reports.map(buildReportCard),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF5F4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: teal),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Submitting an incident report does not send an SOS '
                        'or automatically contact the police. If you are in '
                        'immediate danger, use the separate SOS feature.',
                        style: TextStyle(
                          color: navy,
                          height: 1.45,
                          fontSize: 12,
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
    );
  }
}
