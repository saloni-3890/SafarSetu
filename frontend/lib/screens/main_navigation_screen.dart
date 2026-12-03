import 'package:flutter/material.dart';

import 'home_screen.dart';
import 'emergency_contacts_screen.dart';
import 'safety_map_screen.dart';
import '../services/sos_service.dart';

const Color navPurple = Color(0xFF7965C1);
const Color navBackground = Color(0xFFF9F8FD);
const Color navText = Color(0xFF25243A);
const Color sosRed = Color(0xFFE74D65);

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int selectedIndex = 0;

  final SosService sosService = SosService();

  bool sosLoading = false;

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
                ? 'SOS activated! Emergency contacts notified.'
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
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Emergency SOS'),
          content: const Text(
            'Are you sure you want to activate emergency SOS?',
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
              child: const Text('ACTIVATE'),
            ),
          ],
        );
      },
    );
  }

  void onTabSelected(int index) {
    setState(() => selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomeScreen(),
      const SafetyMapScreen(),
      const SizedBox.shrink(),
      const EmergencyContactsScreen(),
      const ProfilePlaceholder(),
    ];

    return Scaffold(
      backgroundColor: navBackground,

      body: IndexedStack(index: selectedIndex, children: pages),

      bottomNavigationBar: BottomAppBar(
        color: Colors.white,
        elevation: 12,
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
        child: SizedBox(
          height: 65,
          child: Row(
            children: [
              _navItem(index: 0, icon: Icons.home_rounded, label: 'Home'),
              _navItem(index: 1, icon: Icons.map_rounded, label: 'Safety Map'),

              Expanded(
                child: InkWell(
                  onTap: showSOSDialog,
                  borderRadius: BorderRadius.circular(14),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 39,
                        width: 43,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE9ED),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Center(
                          child: sosLoading
                              ? const SizedBox(
                                  height: 19,
                                  width: 19,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: sosRed,
                                  ),
                                )
                              : const Icon(
                                  Icons.sos_rounded,
                                  color: sosRed,
                                  size: 27,
                                ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'SOS',
                        style: TextStyle(
                          color: sosRed,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              _navItem(
                index: 3,
                icon: Icons.people_alt_rounded,
                label: 'Trusted',
              ),
              _navItem(index: 4, icon: Icons.person_rounded, label: 'Profile'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final isSelected = selectedIndex == index;

    return Expanded(
      child: InkWell(
        onTap: () => onTabSelected(index),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 23,
              color: isSelected ? navPurple : Colors.grey.shade500,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? navPurple : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Temporary screen until Profile is implemented.

class ProfilePlaceholder extends StatelessWidget {
  const ProfilePlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: navBackground,
      appBar: AppBar(
        title: const Text(
          'My Profile',
          style: TextStyle(color: navText, fontWeight: FontWeight.bold),
        ),
        backgroundColor: navBackground,
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 42,
              backgroundColor: Color(0xFFF1EDFC),
              child: Icon(Icons.person_outline, size: 48, color: navPurple),
            ),
            SizedBox(height: 15),
            Text(
              'Your Profile',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: navText,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Account and privacy settings\nwill appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
