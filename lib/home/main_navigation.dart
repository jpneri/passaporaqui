import 'package:flutter/material.dart';
import 'package:carris_passageiro/services/location_service.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/login/login_page.dart';
import 'package:carris_passageiro/theme/colors.dart';
import 'package:carris_passageiro/home/pages/home_page.dart';
import 'package:carris_passageiro/home/pages/trips_page.dart';
import 'package:carris_passageiro/home/pages/profile_page.dart';

class MainNavigation extends StatefulWidget {
  final PreferencesService preferencesService;

  const MainNavigation({
    super.key,
    required this.preferencesService,
  });

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;
  int _profileRefreshSession = 0;
  int _lastCommittedTab = -1;
  late final LocationService _locationService;

  List<Widget> get _pages => [
    HomePage(preferencesService: widget.preferencesService),
    const TripsPage(),
    ProfilePage(
      preferencesService: widget.preferencesService,
      profileRefreshSession: _profileRefreshSession,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _locationService = LocationService(widget.preferencesService);
    _locationService.updateUserLocationIfAllowed();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    _locationService.updateUserLocationIfAllowed();
  }

  Future<void> _logout() async {
    await widget.preferencesService.clearSession();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => LoginPage(
          preferencesService: widget.preferencesService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const profileTabIndex = 2;
    final safeIdx = _selectedIndex.clamp(0, _pages.length - 1);
    if (safeIdx != _lastCommittedTab) {
      final cameFromElsewhere = _lastCommittedTab != profileTabIndex;
      final nowOnProfile = safeIdx == profileTabIndex;
      _lastCommittedTab = safeIdx;
      if (nowOnProfile && cameFromElsewhere) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() => _profileRefreshSession++);
          }
        });
      }
    }

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
    );
  }
}
