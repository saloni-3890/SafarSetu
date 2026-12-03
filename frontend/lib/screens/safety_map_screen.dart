import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

import '../services/safety_report_service.dart';

const Color mapPurple = Color(0xFF7965C1);
const Color mapTeal = Color(0xFF36A99D);
const Color mapNavy = Color(0xFF25243A);
const Color mapBackground = Color(0xFFF9F8FD);

class SafetyMapScreen extends StatefulWidget {
  const SafetyMapScreen({super.key});

  @override
  State<SafetyMapScreen> createState() => _SafetyMapScreenState();
}

class _SafetyMapScreenState extends State<SafetyMapScreen> {
  String selectedFilter = 'All';

  final MapController mapController = MapController();
  final ScrollController pageScrollController = ScrollController();

  final GlobalKey mapSectionKey = GlobalKey();

  static const LatLng defaultLocation = LatLng(28.6692, 77.4538);

  LatLng? currentLocation;
  LatLng? selectedReportLocation;

  bool isGettingLocation = false;
  bool isLoadingReports = false;
  bool isSubmittingReport = false;

  String? locationError;

  List<dynamic> safetyReports = [];
  // NEARBY OPENSTREETMAP SAFE ZONES
  List<dynamic> safeZones = [];

  bool isLoadingSafeZones = false;

  String? safeZoneError;

  @override
  void initState() {
    super.initState();

    getCurrentLocation();
    _loadSafetyReports();
    _loadSafeZones(defaultLocation);
  }

  // LOAD SAFETY REPORTS FROM BACKEND
  Future<void> _loadSafetyReports() async {
    if (!mounted) return;

    setState(() {
      isLoadingReports = true;
    });

    try {
      final result = await SafetyReportService.getReports();

      if (!mounted) return;

      final reports = result['reports'];

      setState(() {
        safetyReports = reports is List ? reports : [];
      });
    } catch (e) {
      debugPrint('Safety reports error: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to load safety reports: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoadingReports = false;
        });
      }
    }
  }

  // LOAD NEARBY SAFE ZONES FROM OPENSTREETMAP
  Future<void> _loadSafeZones(LatLng location) async {
    if (!mounted) return;

    setState(() {
      isLoadingSafeZones = true;
      safeZoneError = null;
    });

    try {
      final result = await SafetyReportService.getNearbySafeZones(
        latitude: location.latitude,
        longitude: location.longitude,
        radius: 3000,
      );

      if (!mounted) return;

      final zones = result['safeZones'];

      setState(() {
        safeZones = zones is List ? zones : [];
      });
    } catch (e) {
      debugPrint('Safe Zones error: $e');

      if (mounted) {
        setState(() {
          safeZoneError = 'Unable to load nearby emergency facilities.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoadingSafeZones = false;
        });
      }
    }
  }

  // GET CURRENT GPS LOCATION
  Future<void> getCurrentLocation() async {
    if (isGettingLocation || !mounted) return;

    setState(() {
      isGettingLocation = true;
      locationError = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception('Please enable your device location.');
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Location permission was not granted.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      final location = LatLng(position.latitude, position.longitude);

      setState(() {
        currentLocation = location;
      });

      mapController.move(location, 15);

      _loadSafeZones(location);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        locationError = e.toString().replaceFirst('Exception: ', '');
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(locationError!)));
    } finally {
      if (mounted) {
        setState(() {
          isGettingLocation = false;
        });
      }
    }
  }

  // OPEN REPORT DIALOG AND SUBMIT REPORT
  Future<void> _showReportDialog() async {
    if (isSubmittingReport) return;

    if (currentLocation == null) {
      await getCurrentLocation();

      if (!mounted || currentLocation == null) {
        return;
      }
    }

    final reportData = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) {
        return const _SafetyReportDialog();
      },
    );

    if (!mounted || reportData == null) return;

    setState(() {
      isSubmittingReport = true;
    });

    try {
      await SafetyReportService.createReport(
        latitude: currentLocation!.latitude,
        longitude: currentLocation!.longitude,
        description: reportData['description']!,
        category: reportData['category']!,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unsafe area reported successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      await _loadSafetyReports();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to submit report: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSubmittingReport = false;
        });
      }
    }
  }

  // BUILD REPORT MARKERS
  List<Marker> _buildReportMarkers(List<dynamic> reports) {
    final markers = <Marker>[];

    for (final report in reports) {
      if (report is! Map) continue;

      final latitude = double.tryParse(report['latitude']?.toString() ?? '');

      final longitude = double.tryParse(report['longitude']?.toString() ?? '');

      if (latitude == null || longitude == null) continue;

      if (latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        continue;
      }

      final reportLocation = LatLng(latitude, longitude);

      final isSelected =
          selectedReportLocation != null &&
          selectedReportLocation!.latitude == latitude &&
          selectedReportLocation!.longitude == longitude;

      markers.add(
        Marker(
          point: reportLocation,
          width: 52,
          height: 52,
          child: GestureDetector(
            onTap: () => _showCommunityReportDetails(report),
            child: Icon(
              isSelected ? Icons.location_on : Icons.warning_rounded,
              color: isSelected ? mapPurple : Colors.red,
              size: isSelected ? 48 : 35,
            ),
          ),
        ),
      );
    }

    return markers;
  }

  // BUILD SAFE ZONE MARKERS
  List<Marker> _buildSafeZoneMarkers(List<dynamic> zones) {
    final markers = <Marker>[];

    for (final zone in zones) {
      if (zone is! Map) continue;

      final latitude = double.tryParse(zone['latitude']?.toString() ?? '');

      final longitude = double.tryParse(zone['longitude']?.toString() ?? '');

      if (latitude == null || longitude == null) continue;

      final category = zone['category']?.toString();

      IconData icon;
      Color color;

      switch (category) {
        case 'police':
          icon = Icons.local_police_rounded;
          color = Colors.blue;
          break;

        case 'hospital':
          icon = Icons.local_hospital_rounded;
          color = Colors.red;
          break;

        case 'fire_station':
          icon = Icons.fire_truck_rounded;
          color = Colors.deepOrange;
          break;

        default:
          continue;
      }

      markers.add(
        Marker(
          point: LatLng(latitude, longitude),
          width: 48,
          height: 48,
          child: GestureDetector(
            onTap: () => _showSafeZoneDetails(zone),
            child: Icon(icon, color: color, size: 36),
          ),
        ),
      );
    }

    return markers;
  }

  // SHOW SAFE ZONE DETAILS
  void _showSafeZoneDetails(dynamic zone) {
    final name = zone['name']?.toString() ?? 'Emergency Facility';

    final category = zone['categoryLabel']?.toString() ?? 'Emergency Facility';

    final address = zone['address']?.toString() ?? 'Address unavailable';

    final phone = zone['phone']?.toString();

    final distance = zone['distanceMeters'];

    final distanceText = distance != null
        ? '${distance.toString()} meters away'
        : 'Distance unavailable';

    IconData icon;
    Color color;

    switch (zone['category']?.toString()) {
      case 'police':
        icon = Icons.local_police_rounded;
        color = Colors.blue;
        break;
      case 'hospital':
        icon = Icons.local_hospital_rounded;
        color = Colors.red;
        break;
      case 'fire_station':
        icon = Icons.fire_truck_rounded;
        color = Colors.deepOrange;
        break;
      default:
        icon = Icons.location_on;
        color = mapPurple;
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 10),
              Expanded(child: Text(name)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                category,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: mapNavy,
                ),
              ),
              const SizedBox(height: 12),
              Text('Address: $address'),
              const SizedBox(height: 8),
              Text('Distance: $distanceText'),
              if (phone != null && phone.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Phone: $phone'),
              ],
              const SizedBox(height: 12),
              const Text(
                'Source: OpenStreetMap. This listing is not independently verified.',
                style: TextStyle(fontSize: 11, color: Colors.black54),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close', style: TextStyle(color: mapPurple)),
            ),
          ],
        );
      },
    );
  }

  // FILTER REPORTS
  // FILTER REPORTS
  List<dynamic> get filteredReports {
    if (selectedFilter == 'Safe Zones') {
      return [];
    }

    return safetyReports;
  }

  // FILTER SAFE ZONES
  List<dynamic> get filteredSafeZones {
    if (selectedFilter == 'Danger Zones') {
      return [];
    }

    return safeZones;
  }

  // OPEN REPORT DETAILS
  void _showCommunityReportDetails(dynamic report) {
    final category = report['category']?.toString() ?? 'Unsafe Area';

    final description =
        report['description']?.toString() ?? 'No description available.';

    final latitude = double.tryParse(report['latitude']?.toString() ?? '');

    final longitude = double.tryParse(report['longitude']?.toString() ?? '');

    final createdAt =
        report['createdAt']?.toString() ?? report['created_at']?.toString();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Row(
            children: [
              const Icon(Icons.warning_rounded, color: Colors.red),
              const SizedBox(width: 8),
              Expanded(child: Text(category)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Report Description',
                  style: TextStyle(fontWeight: FontWeight.bold, color: mapNavy),
                ),
                const SizedBox(height: 8),
                Text(description),

                const SizedBox(height: 15),

                const Text(
                  'Location',
                  style: TextStyle(fontWeight: FontWeight.bold, color: mapNavy),
                ),
                const SizedBox(height: 5),
                Text(
                  latitude != null && longitude != null
                      ? '${latitude.toStringAsFixed(5)}, '
                            '${longitude.toStringAsFixed(5)}'
                      : 'Location unavailable',
                ),

                const SizedBox(height: 15),

                const Text(
                  'Status',
                  style: TextStyle(fontWeight: FontWeight.bold, color: mapNavy),
                ),
                const SizedBox(height: 5),
                Text(report['status']?.toString() ?? 'PENDING'),

                if (createdAt != null) ...[
                  const SizedBox(height: 15),
                  const Text(
                    'Reported At',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: mapNavy,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(createdAt),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Close', style: TextStyle(color: mapPurple)),
            ),

            if (latitude != null && longitude != null)
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(dialogContext);

                  if (!mounted) return;

                  final location = LatLng(latitude, longitude);

                  setState(() {
                    selectedFilter = 'All';
                    selectedReportLocation = location;
                  });

                  WidgetsBinding.instance.addPostFrameCallback((_) async {
                    if (!mounted) return;

                    final mapContext = mapSectionKey.currentContext;

                    if (mapContext != null) {
                      await Scrollable.ensureVisible(
                        mapContext,
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeInOut,
                        alignment: 0.1,
                      );
                    }

                    if (!mounted) return;

                    mapController.move(location, 17);
                  });
                },
                icon: const Icon(Icons.map),
                label: const Text('View on Map'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: mapPurple,
                  foregroundColor: Colors.white,
                ),
              ),
          ],
        );
      },
    );
  }

  // COMMUNITY REPORT CARD
  Widget _communityReportCard(dynamic report) {
    final category = report['category']?.toString() ?? 'Unsafe Area';

    final description =
        report['description']?.toString() ?? 'No description available.';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: Color(0xFFECE9F5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => _showCommunityReportDetails(report),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFFFE9ED),
                child: Icon(Icons.warning_rounded, color: Color(0xFFE74D65)),
              ),

              const SizedBox(width: 13),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: mapNavy,
                        fontSize: 14,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),

                    const SizedBox(height: 7),

                    const Text(
                      'Tap to view details',
                      style: TextStyle(
                        fontSize: 11,
                        color: mapPurple,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(Icons.arrow_forward_ios, size: 16, color: mapPurple),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reports = filteredReports;
    final zones = filteredSafeZones;
    return Scaffold(
      backgroundColor: mapBackground,

      appBar: AppBar(
        backgroundColor: mapBackground,
        elevation: 0,
        title: const Text(
          'Safety Map',
          style: TextStyle(color: mapNavy, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: isGettingLocation ? null : getCurrentLocation,
            icon: isGettingLocation
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: mapPurple,
                    ),
                  )
                : const Icon(Icons.my_location, color: mapPurple),
          ),
        ],
      ),

      body: SingleChildScrollView(
        controller: pageScrollController,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Explore Your Surroundings',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: mapNavy,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Find safer places and stay aware of reported areas.',
              style: TextStyle(color: Colors.black54, fontSize: 13),
            ),

            const SizedBox(height: 20),

            // OPENSTREETMAP
            Container(
              key: mapSectionKey,
              height: 270,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFE9EAF0),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFE1DEEB)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: mapController,
                      options: MapOptions(
                        initialCenter: defaultLocation,
                        initialZoom: 13,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.frontend',
                        ),

                        MarkerLayer(
                          markers: [
                            if (currentLocation != null)
                              Marker(
                                point: currentLocation!,
                                width: 45,
                                height: 45,
                                child: const Icon(
                                  Icons.location_on,
                                  color: Colors.blue,
                                  size: 40,
                                ),
                              ),

                            ..._buildSafeZoneMarkers(zones),
                            ..._buildReportMarkers(reports),
                          ],
                        ),

                        const RichAttributionWidget(
                          attributions: [
                            TextSourceAttribution(
                              '© OpenStreetMap contributors',
                            ),
                          ],
                        ),
                      ],
                    ),

                    // CURRENT LOCATION BUTTON
                    Positioned(
                      right: 12,
                      bottom: 35,
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        elevation: 3,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: getCurrentLocation,
                          child: const Padding(
                            padding: EdgeInsets.all(11),
                            child: Icon(Icons.my_location, color: mapPurple),
                          ),
                        ),
                      ),
                    ),

                    if (isGettingLocation)
                      const Positioned(
                        top: 10,
                        left: 10,
                        child: Card(
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: Text(
                              'Getting your location...',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                        ),
                      ),

                    if (isLoadingReports)
                      const Positioned(
                        top: 10,
                        right: 10,
                        child: Card(
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: mapPurple,
                              ),
                            ),
                          ),
                        ),
                      ),

                    if (isLoadingSafeZones)
                      const Positioned(
                        top: 55,
                        right: 10,
                        child: Card(
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: mapTeal,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Loading safe zones...',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            if (locationError != null) ...[
              const SizedBox(height: 8),
              Text(
                locationError!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ],
            if (safeZoneError != null) ...[
              const SizedBox(height: 8),
              Text(
                safeZoneError!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ],

            const SizedBox(height: 24),

            // MAP FILTERS
            const Text(
              'Map Filters',
              style: TextStyle(
                color: mapNavy,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: [
                _filterChip('All'),
                _filterChip('Safe Zones'),
                _filterChip('Danger Zones'),
              ],
            ),

            const SizedBox(height: 12),

            Text(
              selectedFilter == 'Safe Zones'
                  ? '${zones.length} nearby emergency facilities displayed on map.'
                  : selectedFilter == 'Danger Zones'
                  ? '${reports.length} community report(s) displayed on map.'
                  : '${zones.length} emergency facilities and ${reports.length} community report(s) displayed on map.',
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
            const SizedBox(height: 25),

            // SAFETY INFORMATION
            const Text(
              'Safety Information',
              style: TextStyle(
                color: mapNavy,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 13),

            _infoCard(
              Icons.local_police_rounded,
              'Safe Zones',
              'Police stations, hospitals and verified safe places.',
              mapTeal,
              const Color(0xFFE3F5F2),
            ),

            const SizedBox(height: 12),

            _infoCard(
              Icons.warning_rounded,
              'Danger Zones',
              'Areas reported as unsafe by community members.',
              const Color(0xFFE74D65),
              const Color(0xFFFFE9ED),
            ),

            const SizedBox(height: 12),

            _infoCard(
              Icons.people_alt_rounded,
              'Community Reports',
              'Safety reports shared by users in their surroundings.',
              mapPurple,
              const Color(0xFFF1EDFC),
            ),

            const SizedBox(height: 20),

            // COMMUNITY REPORTS LIST
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Community Reports',
                  style: TextStyle(
                    color: mapNavy,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                Text(
                  '${safetyReports.length} Reports',
                  style: const TextStyle(
                    color: mapPurple,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            if (isLoadingReports)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(color: mapPurple),
                ),
              )
            else if (safetyReports.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Text(
                  'No community reports available yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
              )
            else
              ...safetyReports.map((report) => _communityReportCard(report)),

            const SizedBox(height: 25),

            // REPORT UNSAFE LOCATION BUTTON
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: isSubmittingReport ? null : _showReportDialog,
                icon: isSubmittingReport
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.add_location_alt_rounded),
                label: Text(
                  isSubmittingReport
                      ? 'Submitting Report...'
                      : 'Report Unsafe Location',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: mapPurple,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: mapPurple.withValues(alpha: 0.6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // FILTER CHIP
  Widget _filterChip(String label) {
    final selected = selectedFilter == label;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (value) {
        if (!value || selected) return;

        setState(() {
          selectedFilter = label;
        });
      },
      selectedColor: mapPurple,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : mapNavy,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
      side: BorderSide(color: selected ? mapPurple : const Color(0xFFE6E2F0)),
    );
  }

  // SAFETY INFORMATION CARD
  Widget _infoCard(
    IconData icon,
    String title,
    String description,
    Color iconColor,
    Color background,
  ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFECE9F5)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: background,
            child: Icon(icon, color: iconColor, size: 23),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: mapNavy,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  description,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    pageScrollController.dispose();
    super.dispose();
  }
}

// SEPARATE REPORT DIALOG
// Controller is owned and disposed by this widget.

class _SafetyReportDialog extends StatefulWidget {
  const _SafetyReportDialog();

  @override
  State<_SafetyReportDialog> createState() => _SafetyReportDialogState();
}

class _SafetyReportDialogState extends State<_SafetyReportDialog> {
  final TextEditingController descriptionController = TextEditingController();

  String selectedCategory = 'Unsafe Area';

  String? validationError;

  @override
  void dispose() {
    descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    final description = descriptionController.text.trim();

    if (description.isEmpty) {
      setState(() {
        validationError = 'Please enter a description.';
      });
      return;
    }

    Navigator.of(
      context,
    ).pop({'description': description, 'category': selectedCategory});
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text(
        'Report Unsafe Location',
        style: TextStyle(color: mapNavy, fontWeight: FontWeight.bold),
      ),

      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your current GPS location will be attached to this report.',
              style: TextStyle(fontSize: 12),
            ),

            const SizedBox(height: 15),

            DropdownButtonFormField<String>(
              initialValue: selectedCategory,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Unsafe Area',
                  child: Text('Unsafe Area'),
                ),
                DropdownMenuItem(
                  value: 'Poor Lighting',
                  child: Text('Poor Lighting'),
                ),
                DropdownMenuItem(
                  value: 'Harassment',
                  child: Text('Harassment'),
                ),
                DropdownMenuItem(
                  value: 'Suspicious Activity',
                  child: Text('Suspicious Activity'),
                ),
                DropdownMenuItem(value: 'Other', child: Text('Other')),
              ],
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  selectedCategory = value;
                });
              },
            ),

            const SizedBox(height: 15),

            TextField(
              controller: descriptionController,
              maxLines: 4,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Describe the unsafe situation',
                hintText: 'Write what happened or why this area is unsafe...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              onChanged: (_) {
                if (validationError != null) {
                  setState(() {
                    validationError = null;
                  });
                }
              },
            ),

            if (validationError != null) ...[
              const SizedBox(height: 5),
              Text(
                validationError!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ],
          ],
        ),
      ),

      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
        ),

        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: mapPurple,
            foregroundColor: Colors.white,
          ),
          child: const Text('Submit Report'),
        ),
      ],
    );
  }
}
