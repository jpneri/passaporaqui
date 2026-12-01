import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';  // ADICIONE ESTA IMPORT
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/login/login_page.dart';
import 'package:carris_passageiro/home/pages/profile_page.dart';
import 'package:carris_passageiro/home/pages/jogos/jogos_page.dart';
import 'package:carris_passageiro/home/pages/favoritos/favoritos_page.dart';
import 'package:carris_passageiro/home/pages/mapa/mapa_page.dart';
import 'package:carris_passageiro/home/pages/checkin/checkin_page.dart';
import 'package:carris_passageiro/home/pages/checkin/widgets/checkin_bottom_sheet.dart';
import 'package:permission_handler/permission_handler.dart';

class HomePage extends StatefulWidget {
  final PreferencesService preferencesService;
  final int? initialTabIndex;

  const HomePage({
    Key? key,
    required this.preferencesService,
    this.initialTabIndex,
  }) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedTab = 1;
  /// Quando o utilizador entra no separador Perfil (índice 4), incrementa para refrescar XP e logar APIs.
  int _profileRefreshSession = 0;
  int _lastCommittedTab = -1;

  @override
  void initState() {
    super.initState();
    if (widget.initialTabIndex != null) {
      _selectedTab = widget.initialTabIndex!.clamp(0, 4);
    }
    if (widget.initialTabIndex == 4) {
      _profileRefreshSession = 1;
      _lastCommittedTab = 4;
    }
  }

  void _showCheckinSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CheckinBottomSheet(
        preferencesService: widget.preferencesService,
      ),
    );
  }

  static const int _mapTabIndex = 2;

  List<Widget> get _pages => [
    JogosPage(onOpenProfile: _openProfile),
    FavoritosPage(
      onOpenProfile: _openProfile,
      isSelected: _selectedTab == 1,
      preferencesService: widget.preferencesService,
    ),
    MapaPage(
      onOpenProfile: _openProfile,
      preferencesService: widget.preferencesService,
      selectedTabIndex: _selectedTab,
      mapTabIndex: _mapTabIndex,
    ),
    CheckinPage(
      onOpenProfile: _openProfile,
      preferencesService: widget.preferencesService,
    ),
    ProfilePage(
      preferencesService: widget.preferencesService,
      profileRefreshSession: _profileRefreshSession,
      onTabChange: (index) {
        if (mounted) {
          setState(() {
            _selectedTab = index;
          });
        }
      },
      onLogout: () async {
        await widget.preferencesService.clearSession();
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => LoginPage(preferencesService: widget.preferencesService),
            ),
            (route) => false,
          );
        }
      },
    ),
  ];

  void _openProfile() {
    if (mounted) {
      setState(() {
        _selectedTab = 4;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {});
        }
      });
    }
  }

  void _onTabTapped(int index) async {
    if (index == 3) {
      _showCheckinSheet(context);
      return;
    }
    if (index == 2) {
      // Intercepta o clique na aba Mapa
      final status = await Permission.locationWhenInUse.status;
      if (!status.isGranted) {
        final result = await Permission.locationWhenInUse.request();
        if (result.isGranted) {
          if (mounted) {
            setState(() {
              _selectedTab = 2;
            });
          }
          return;
        } else {
          _showLocationPermissionDialog();
          return;
        }
      }
    }
    if (mounted) {
      setState(() {
        _selectedTab = index;
      });
    }
  }

  void _showLocationPermissionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Permissão necessária'),
          content: const Text(
              'Para usar esta função tem que permitir o uso do mapa.'),
          actions: [
            TextButton(
              onPressed: () async {
                final status = await Permission.locationWhenInUse.request();
                if (status.isGranted) {
                  Navigator.of(context).pop();
                  if (mounted) {
                    setState(() {
                      _selectedTab = 2;
                    });
                  }
                }
              },
              child: const Text('Ativar localização'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                if (mounted) {
                  setState(() {
                    _selectedTab = 1; // Favoritos
                  });
                }
              },
              child: const Text('Fechar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Garante que o índice nunca ultrapasse o número de páginas
    final int safeTab =
        _selectedTab >= _pages.length ? _pages.length - 1 : _selectedTab;

    if (safeTab != _lastCommittedTab) {
      final cameFromElsewhere = _lastCommittedTab != 4;
      final nowOnProfile = safeTab == 4;
      _lastCommittedTab = safeTab;
      if (nowOnProfile && cameFromElsewhere) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() => _profileRefreshSession++);
          }
        });
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFEFEFED),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: IndexedStack(
                  index: safeTab,
                  children: _pages,
                ),
              ),
            ],
          ),
          // Menu de abas fixo, ícone + texto
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _BottomNavBar(
              selectedIndex: _selectedTab,
              onTabSelected: _onTabTapped,
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onTabSelected;

  const _BottomNavBar({
    required this.selectedIndex,
    required this.onTabSelected,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF0F0F0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildTabItem(0, 'Jogos', 'assets/icons/menu_jogo.svg'),
              _buildTabItem(1, 'Favoritos', 'assets/icons/menu_favoritos.svg'),
              _buildTabItem(2, 'Mapa', 'assets/icons/menu_mapas.svg'),
              _buildTabItem(3, 'Checkin', 'assets/icons/menu_checkin.svg'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabItem(int index, String label, String iconPath) {
    final isSelected = selectedIndex == index;
    return GestureDetector(
      onTap: () => onTabSelected(index),
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1.2),
            decoration: isSelected
                ? BoxDecoration(
                    color: const Color(0xFFf6ecaa),
                    borderRadius: BorderRadius.circular(18),
                  )
                : null,
            child: SvgPicture.asset(  // ALTERADO DE Image.asset PARA SvgPicture.asset
              iconPath,
              width: 19,
              height: 19,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                fontFamily: 'Inter',
              ),
            ),
          ),
        ],
      ),
    );
  }
}