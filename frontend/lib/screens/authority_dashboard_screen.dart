import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/authority_service.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

const Color authorityNavy = Color(0xFF17243A);
const Color authorityTeal = Color(0xFF159A91);
const Color authorityBg = Color(0xFFF4F7FB);

class AuthorityDashboardScreen extends StatefulWidget {
  const AuthorityDashboardScreen({super.key});

  @override
  State<AuthorityDashboardScreen> createState() =>
      _AuthorityDashboardScreenState();
}

class _AuthorityDashboardScreenState extends State<AuthorityDashboardScreen> {
  int selectedTab = 0;
  bool loading = true;
  String? error;

  Map<String, dynamic> statistics = {};
  List<dynamic> tourists = [];
  List<dynamic> incidents = [];
  List<dynamic> zones = [];
  List<dynamic> digitalIDs = [];
  List<dynamic> riskAlerts = [];
  List<dynamic> riskHeatmap = [];
  final Map<int, String> processingDigitalIDs = {};

  final AuthService authService = AuthService();

  @override
  void initState() {
    super.initState();
    loadAll();
  }

  Future<void> loadAll() async {
    if (mounted) {
      setState(() {
        loading = true;
        error = null;
      });
    }

    try {
      final results = await Future.wait([
        AuthorityService.getDashboard(),
        AuthorityService.getTourists(),
        AuthorityService.getIncidents(),
        AuthorityService.getZones(),
        AuthorityService.getDigitalIDs(),
        AuthorityService.getRiskAlerts(),
      ]);

      // Heatmap failure should not block the entire dashboard.
      List<dynamic> loadedRiskHeatmap = [];

      try {
        final heatmapResponse = await AuthorityService.getRiskHeatmap();

        if (heatmapResponse['data'] is List) {
          loadedRiskHeatmap = List.from(heatmapResponse['data']);
        }
      } catch (e) {
        debugPrint('Risk heatmap loading failed: $e');
      }

      if (!mounted) return;

      setState(() {
        statistics = Map<String, dynamic>.from(results[0]['statistics'] ?? {});

        tourists = List.from(results[1]['tourists'] ?? []);
        incidents = List.from(results[2]['incidents'] ?? []);
        zones = List.from(results[3]['zones'] ?? []);
        digitalIDs = List.from(results[4]['digitalIDs'] ?? []);

        riskAlerts = List.from(
          results[5]['riskAlerts'] ?? results[5]['alerts'] ?? [],
        );

        riskHeatmap = loadedRiskHeatmap;

        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        error = e.toString();
      });
    }
  }

  int number(String key) => int.tryParse('${statistics[key] ?? 0}') ?? 0;

  Future<void> logout() async {
    await authService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: authorityBg,
      appBar: AppBar(
        backgroundColor: authorityNavy,
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SafarSetu Authority',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              'Tourist Safety Command Center',
              style: TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: loadAll,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
          IconButton(
            onPressed: logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? _errorView()
          : Column(
              children: [
                _tabBar(),
                Expanded(child: _tabContent()),
              ],
            ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            const Text('Unable to load Authority Dashboard'),
            const SizedBox(height: 8),
            Text(error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: loadAll, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }

  Widget _tabBar() {
    const labels = [
      'Overview',
      'Live Map',
      'Incidents',
      'Geo-Fence',
      'Digital ID',
    ];

    return Container(
      color: Colors.white,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(labels.length, (index) {
            final selected = selectedTab == index;
            return InkWell(
              onTap: () => setState(() => selectedTab = index),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 15,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: selected ? authorityTeal : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: Text(
                  labels[index],
                  style: TextStyle(
                    color: selected ? authorityTeal : Colors.black54,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _tabContent() {
    switch (selectedTab) {
      case 0:
        return _overview();
      case 1:
        return _liveMap();
      case 2:
        return _incidents();
      case 3:
        return _zones();
      case 4:
        return _digitalIDs();
      default:
        return _overview();
    }
  }

  Widget _overview() {
    return RefreshIndicator(
      onRefresh: loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Safety Overview',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: authorityNavy,
            ),
          ),
          const SizedBox(height: 5),
          const Text('Current platform statistics'),
          const SizedBox(height: 18),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.55,
            children: [
              _statCard(
                'Total Tourists',
                number('totalTourists'),
                Icons.people,
                Colors.blue,
              ),
              _statCard(
                'Active SOS',
                number('activeSOS'),
                Icons.sos,
                Colors.red,
              ),
              _statCard(
                'Total Incidents',
                number('totalIncidents'),
                Icons.report,
                Colors.orange,
              ),
              _statCard(
                'Pending Incidents',
                number('pendingIncidents'),
                Icons.pending_actions,
                Colors.deepOrange,
              ),
              _statCard(
                'Active Zones',
                number('totalZones'),
                Icons.location_on,
                Colors.green,
              ),
              _statCard(
                'Verified IDs',
                number('verifiedIDs'),
                Icons.verified_user,
                authorityTeal,
              ),
            ],
          ),
          const SizedBox(height: 22),
          _sectionTitle('AI Tourist Risk Monitoring'),

          _infoTile(
            'High / Critical Risk Alerts',
            riskAlerts.where((alert) {
              final status = '${alert['status'] ?? 'ACTIVE'}';
              return status == 'ACTIVE';
            }).length,
            Icons.warning_amber_rounded,
          ),

          _infoTile(
            'Tourists with Risk Assessment',
            tourists.where((tourist) {
              return tourist['riskAssessment'] != null;
            }).length,
            Icons.health_and_safety,
          ),
          _infoTile(
            'Risk Heatmap Locations',
            riskHeatmap.length,
            Icons.local_fire_department,
          ),
          const SizedBox(height: 18),
          _sectionTitle('Latest Tourist Risk'),

          if (tourists.isEmpty)
            _empty('No tourist data available')
          else
            ...tourists.take(10).map(_touristRiskCard),

          const SizedBox(height: 18),
          _sectionTitle('Risk Alerts'),

          if (riskAlerts.isEmpty)
            _empty('No high-risk alerts available')
          else
            ...riskAlerts.map(_riskAlertCard),

          const SizedBox(height: 22),

          _sectionTitle('Recent Incidents'),
          if (incidents.isEmpty)
            _empty('No incidents reported yet')
          else
            ...incidents.take(5).map(_incidentCard),
          const SizedBox(height: 22),
          _sectionTitle('Monitoring Summary'),
          _infoTile(
            'Tourists with location updates',
            tourists.length,
            Icons.my_location,
          ),
          _infoTile(
            'Pending ID verification',
            number('pendingIDs'),
            Icons.badge_outlined,
          ),
          _infoTile('Active safety zones', zones.length, Icons.shield_outlined),
        ],
      ),
    );
  }

  Widget _statCard(String title, int value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 25),
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: authorityNavy,
            ),
          ),
          Text(
            title,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _touristRiskCard(dynamic tourist) {
    final user = tourist['user'] ?? {};
    final risk = tourist['riskAssessment'] ?? {};

    final name = user['name']?.toString() ?? 'Tourist';
    final score = int.tryParse('${risk['riskScore'] ?? ''}');
    final level = '${risk['riskLevel'] ?? 'NOT AVAILABLE'}';

    final Color riskColor = switch (level) {
      'NORMAL' => Colors.green,
      'CAUTION' => Colors.orange,
      'HIGH_RISK' => Colors.deepOrange,
      'CRITICAL' => Colors.red,
      _ => Colors.grey,
    };

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: riskColor.withOpacity(.12),
          child: Icon(Icons.person, color: riskColor),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
          'Risk Level: $level',
          style: TextStyle(color: riskColor, fontWeight: FontWeight.w600),
        ),
        trailing: Text(
          score == null ? '--/100' : '$score/100',
          style: TextStyle(
            color: riskColor,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _riskAlertCard(dynamic alert) {
    final user = alert['user'] ?? {};
    final assessment = alert['riskAssessment'] ?? {};

    final id = int.tryParse('${alert['id']}');
    final status = '${alert['status'] ?? 'ACTIVE'}';
    final level =
        '${alert['riskLevel'] ?? assessment['riskLevel'] ?? 'HIGH_RISK'}';
    final score = alert['riskScore'] ?? assessment['riskScore'] ?? '--';
    final name = user['name']?.toString() ?? 'Unknown Tourist';

    final Color riskColor = level == 'CRITICAL'
        ? Colors.red
        : Colors.deepOrange;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: riskColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$level ALERT',
                    style: TextStyle(
                      color: riskColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '$score/100',
                  style: TextStyle(
                    color: riskColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(
              alert['message']?.toString() ?? 'Tourist safety risk detected.',
            ),
            const SizedBox(height: 6),
            Text(
              'Status: $status',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),

            if (status != 'RESOLVED' && id != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (status == 'ACTIVE')
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _updateRiskAlert(id, 'ACKNOWLEDGED'),
                        child: const Text('Acknowledge'),
                      ),
                    ),
                  if (status == 'ACTIVE') const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _updateRiskAlert(id, 'RESOLVED'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: authorityTeal,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Resolve'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _updateRiskAlert(int id, String status) async {
    try {
      await AuthorityService.updateRiskAlertStatus(id, status);

      await loadAll();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'ACKNOWLEDGED'
                ? 'Risk alert acknowledged successfully.'
                : 'Risk alert resolved successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }

  Widget _liveMap() {
    final validTourists = tourists.where((item) {
      final location = item['location'] ?? item;
      return location['latitude'] != null && location['longitude'] != null;
    }).toList();

    final first = validTourists.isNotEmpty
        ? validTourists.first['location'] ?? validTourists.first
        : null;

    final center = first == null
        ? const LatLng(28.6692, 77.4538)
        : LatLng(
            double.tryParse('${first['latitude']}') ?? 28.6692,
            double.tryParse('${first['longitude']}') ?? 77.4538,
          );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Tourist Live Location',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                '${validTourists.length} locations',
                style: const TextStyle(color: authorityTeal),
              ),
            ],
          ),
        ),
        Expanded(
          child: FlutterMap(
            options: MapOptions(initialCenter: center, initialZoom: 12),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.frontend',
              ),

              CircleLayer(
                circles: riskHeatmap
                    .where((point) {
                      if (point is! Map) return false;

                      final lat = num.tryParse('${point['latitude'] ?? ''}');
                      final lng = num.tryParse('${point['longitude'] ?? ''}');

                      return lat != null &&
                          lng != null &&
                          lat >= -90 &&
                          lat <= 90 &&
                          lng >= -180 &&
                          lng <= 180;
                    })
                    .map((point) {
                      final latitude = num.parse(
                        '${point['latitude']}',
                      ).toDouble();

                      final longitude = num.parse(
                        '${point['longitude']}',
                      ).toDouble();

                      final score =
                          (num.tryParse('${point['riskScore'] ?? 0}') ?? 0)
                              .toDouble();

                      final color = score >= 75
                          ? Colors.red
                          : score >= 50
                          ? Colors.deepOrange
                          : Colors.orange;

                      return CircleMarker(
                        point: LatLng(latitude, longitude),
                        radius: 12 + (score / 5),
                        useRadiusInMeter: false,
                        color: color.withOpacity(0.20),
                        borderColor: color.withOpacity(0.65),
                        borderStrokeWidth: 1.5,
                      );
                    })
                    .toList(),
              ),

              MarkerLayer(
                markers: validTourists.map((item) {
                  final location = item['location'] ?? item;
                  final user = location['user'] ?? item['user'] ?? {};
                  final risk = item['riskAssessment'] ?? {};

                  final level = '${risk['riskLevel'] ?? 'NORMAL'}';

                  final markerColor = switch (level) {
                    'NORMAL' => Colors.green,
                    'CAUTION' => Colors.orange,
                    'HIGH_RISK' => Colors.deepOrange,
                    'CRITICAL' => Colors.red,
                    _ => Colors.blue,
                  };

                  return Marker(
                    point: LatLng(
                      double.parse('${location['latitude']}'),
                      double.parse('${location['longitude']}'),
                    ),
                    width: 45,
                    height: 55,
                    child: Tooltip(
                      message:
                          '${user['name'] ?? 'Tourist'}\n'
                          'Risk: $level\n'
                          'Score: ${risk['riskScore'] ?? '--'}/100',
                      child: Icon(
                        Icons.person_pin_circle,
                        color: markerColor,
                        size: 40,
                      ),
                    ),
                  );
                }).toList(),
              ),
              MarkerLayer(
                markers: zones.map((zone) {
                  return Marker(
                    point: LatLng(
                      double.parse('${zone['latitude']}'),
                      double.parse('${zone['longitude']}'),
                    ),
                    width: 35,
                    height: 35,
                    child: Icon(
                      Icons.warning_rounded,
                      color: zone['type'] == 'SAFE'
                          ? Colors.green
                          : zone['type'] == 'RESTRICTED'
                          ? Colors.red
                          : Colors.orange,
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        if (validTourists.isEmpty)
          const Padding(
            padding: EdgeInsets.all(10),
            child: Text(
              'No tourist GPS updates received yet. '
              'Locations will appear after tourists share their location.',
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }

  Widget _incidents() {
    return RefreshIndicator(
      onRefresh: loadAll,
      child: incidents.isEmpty
          ? ListView(children: [_empty('No incidents available')])
          : ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: incidents.length,
              itemBuilder: (_, index) => _incidentCard(incidents[index]),
            ),
    );
  }

  Widget _incidentCard(dynamic incident) {
    final user = incident['user'] ?? {};
    final status = '${incident['status'] ?? 'SUBMITTED'}';

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${incident['category'] ?? 'Incident'}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            Text(
              '${incident['description'] ?? ''}',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Text('Tourist: ${user['name'] ?? 'Unknown'}'),
            Text('Severity: ${incident['severity'] ?? 'Medium'}'),
            Text(
              'Status: $status',
              style: const TextStyle(
                color: authorityTeal,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value:
                  [
                    'SUBMITTED',
                    'VERIFIED',
                    'RESPONDER_ASSIGNED',
                    'RESPONDER_REACHED',
                    'RESOLVED',
                  ].contains(status)
                  ? status
                  : 'SUBMITTED',
              decoration: const InputDecoration(
                labelText: 'Update incident status',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(value: 'SUBMITTED', child: Text('Reported')),
                DropdownMenuItem(value: 'VERIFIED', child: Text('Verified')),
                DropdownMenuItem(
                  value: 'RESPONDER_ASSIGNED',
                  child: Text('Responder Assigned'),
                ),
                DropdownMenuItem(
                  value: 'RESPONDER_REACHED',
                  child: Text('Responder Reached'),
                ),
                DropdownMenuItem(value: 'RESOLVED', child: Text('Resolved')),
              ],
              onChanged: (value) async {
                if (value == null) return;
                try {
                  await AuthorityService.updateIncidentStatus(
                    int.parse('${incident['id']}'),
                    value,
                  );
                  await loadAll();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Incident updated')),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _zones() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _showAddZoneDialog,
            icon: const Icon(Icons.add_location_alt),
            label: const Text('Add Safety Zone'),
            style: ElevatedButton.styleFrom(
              backgroundColor: authorityTeal,
              foregroundColor: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (zones.isEmpty)
          _empty('No safety zones created')
        else
          ...zones.map(
            (zone) => Card(
              color: Colors.white,
              child: ListTile(
                leading: Icon(
                  Icons.location_on,
                  color: zone['type'] == 'SAFE'
                      ? Colors.green
                      : zone['type'] == 'RESTRICTED'
                      ? Colors.red
                      : Colors.orange,
                ),
                title: Text('${zone['name']}'),
                subtitle: Text(
                  '${zone['type']} • Radius: ${zone['radius']} m\n'
                  '${zone['description'] ?? ''}',
                ),
                isThreeLine: true,
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _showAddZoneDialog() async {
    final nameController = TextEditingController();
    final latController = TextEditingController();
    final lngController = TextEditingController();
    final radiusController = TextEditingController(text: '300');
    final descriptionController = TextEditingController();
    String type = 'SAFE';

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Create Safety Zone'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Zone name'),
                ),
                DropdownButtonFormField<String>(
                  value: type,
                  decoration: const InputDecoration(labelText: 'Zone type'),
                  items: const [
                    DropdownMenuItem(value: 'SAFE', child: Text('Safe')),
                    DropdownMenuItem(
                      value: 'RESTRICTED',
                      child: Text('Restricted'),
                    ),
                    DropdownMenuItem(
                      value: 'HIGH_RISK',
                      child: Text('High Risk'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setDialogState(() => type = value);
                  },
                ),
                TextField(
                  controller: latController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Latitude'),
                ),
                TextField(
                  controller: lngController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Longitude'),
                ),
                TextField(
                  controller: radiusController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Radius (m)'),
                ),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final lat = double.tryParse(latController.text);
                final lng = double.tryParse(lngController.text);
                final radius = double.tryParse(radiusController.text);

                if (nameController.text.trim().isEmpty ||
                    lat == null ||
                    lng == null ||
                    radius == null ||
                    lat < -90 ||
                    lat > 90 ||
                    lng < -180 ||
                    lng > 180 ||
                    radius <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Enter valid zone details')),
                  );
                  return;
                }

                try {
                  await AuthorityService.createZone(
                    name: nameController.text.trim(),
                    type: type,
                    latitude: lat,
                    longitude: lng,
                    radius: radius,
                    description: descriptionController.text.trim(),
                  );
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                  await loadAll();
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                }
              },
              child: const Text('Save Zone'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
    latController.dispose();
    lngController.dispose();
    radiusController.dispose();
    descriptionController.dispose();
  }

  Widget _digitalIDs() {
    return RefreshIndicator(
      onRefresh: loadAll,
      child: digitalIDs.isEmpty
          ? ListView(children: [_empty('No Digital ID requests available')])
          : ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: digitalIDs.length,
              itemBuilder: (_, index) {
                final item = digitalIDs[index];
                final user = item['user'] ?? {};
                final status = '${item['status'] ?? 'PENDING'}';

                return Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${user['name'] ?? 'Tourist'}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text('ID: ${item['idNumber']}'),
                        Text('Email: ${user['email'] ?? '-'}'),
                        Text('Status: $status'),
                        const SizedBox(height: 6),
                        SelectableText(
                          'Verification hash: ${item['verificationHash']}',
                          style: const TextStyle(fontSize: 11),
                        ),
                        if (status == 'PENDING') ...[
                          const SizedBox(height: 10),
                          Builder(
                            builder: (context) {
                              final id = int.tryParse('${item['id']}');
                              final isProcessing =
                                  id != null &&
                                  processingDigitalIDs.containsKey(id);
                              final processingStatus = id == null
                                  ? null
                                  : processingDigitalIDs[id];

                              return Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: id == null || isProcessing
                                          ? null
                                          : () => _verifyID(id, 'VERIFIED'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: authorityTeal,
                                        foregroundColor: Colors.white,
                                      ),
                                      child: processingStatus == 'VERIFIED'
                                          ? const SizedBox(
                                              height: 18,
                                              width: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Text('Verify'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: id == null || isProcessing
                                          ? null
                                          : () => _verifyID(id, 'REJECTED'),
                                      child: processingStatus == 'REJECTED'
                                          ? const SizedBox(
                                              height: 18,
                                              width: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Text('Reject'),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _verifyID(int id, String status) async {
    if (processingDigitalIDs.containsKey(id)) return;

    setState(() => processingDigitalIDs[id] = status);

    try {
      final response = await AuthorityService.verifyDigitalID(id, status);

      if (!mounted) return;

      setState(() {
        final index = digitalIDs.indexWhere(
          (item) => int.tryParse('${item['id']}') == id,
        );
        if (index != -1) {
          digitalIDs[index]['status'] = status;
          if (response['digitalID'] is Map) {
            digitalIDs[index] = Map<String, dynamic>.from(
              response['digitalID'],
            );
          }
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response['message']?.toString() ??
                (status == 'VERIFIED'
                    ? 'Digital ID verified successfully on blockchain.'
                    : 'Digital ID rejected successfully.'),
          ),
          backgroundColor: authorityTeal,
        ),
      );

      // Refresh the list without treating a refresh failure as a failed verification.
      try {
        final result = await AuthorityService.getDigitalIDs();
        if (mounted) {
          setState(() {
            digitalIDs = List.from(result['digitalIDs'] ?? digitalIDs);
          });
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Status updated. Pull down to refresh the list.'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => processingDigitalIDs.remove(id));
      }
    }
  }

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: authorityNavy,
      ),
    ),
  );

  Widget _infoTile(String title, int value, IconData icon) => Card(
    color: Colors.white,
    child: ListTile(
      leading: Icon(icon, color: authorityTeal),
      title: Text(title),
      trailing: Text(
        '$value',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    ),
  );

  Widget _empty(String text) => Padding(
    padding: const EdgeInsets.all(30),
    child: Center(
      child: Text(text, style: const TextStyle(color: Colors.black54)),
    ),
  );
}
