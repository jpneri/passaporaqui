import 'package:flutter/material.dart';
import 'package:carris_passageiro/api/xp_service.dart';
import 'package:carris_passageiro/services/preferences_service.dart';

class TopProfileHeader extends StatefulWidget {
  final VoidCallback? onTap;
  final double height;
  final String backgroundAsset;
  final String fallbackName;
  final String fallbackLevelLabel;
  final PreferencesService? preferencesService;

  const TopProfileHeader({
    Key? key,
    this.onTap,
    this.height = 150,
    this.backgroundAsset = 'assets/images/bg-amarelo.png',
    this.fallbackName = 'Utilizador',
    this.fallbackLevelLabel = 'NIVEL 2',
    this.preferencesService,
  }) : super(key: key);

  @override
  State<TopProfileHeader> createState() => _TopProfileHeaderState();
}

class _TopProfileHeaderState extends State<TopProfileHeader> {
  String _name = '';
  String _levelLabel = '';
  bool _loaded = false;

  @override
  void reassemble() {
    super.reassemble();
    _loadUserData();
  }

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = widget.preferencesService ?? PreferencesService();
    if (widget.preferencesService == null) {
      await prefs.init();
    }

    final name = await prefs.getUserNameOrFromJwt();
    String? levelLabel = await prefs.getUserLevelLabelOrFromJwt();

    if (levelLabel == null || levelLabel.isEmpty) {
      final xp = XpService(prefs);
      final nivelConfig = await xp.getNivelConfig();
      final titulo = nivelConfig?.titulo.trim();
      if (titulo != null && titulo.isNotEmpty) {
        levelLabel = titulo;
        await prefs.setUserLevelLabel(levelLabel);
      }
    }

    if (!mounted) return;
    setState(() {
      _name = (name != null && name.trim().isNotEmpty)
          ? name.trim()
          : widget.fallbackName;
      _levelLabel = (levelLabel != null && levelLabel.trim().isNotEmpty)
          ? levelLabel.trim()
          : widget.fallbackLevelLabel;
      _loaded = true;
    });
  }

  String get _displayName =>
      _loaded && _name.trim().isNotEmpty ? _name.trim() : widget.fallbackName;

  String get _displayLevel => _loaded && _levelLabel.trim().isNotEmpty
      ? _levelLabel.trim()
      : widget.fallbackLevelLabel;

  String get _initials {
    final parts = _displayName
        .split(RegExp(r'\s+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final header = SizedBox(
      width: double.infinity,
      height: widget.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            widget.backgroundAsset,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final avatarSize =
                    (constraints.maxHeight * 0.42).clamp(46.0, 68.0);
                final horizontalPadding =
                    (constraints.maxWidth * 0.05).clamp(16.0, 24.0);
                final topPadding =
                    (constraints.maxHeight * 0.12).clamp(6.0, 16.0);

                return Padding(
                  padding: EdgeInsets.only(
                    left: horizontalPadding,
                    right: horizontalPadding,
                    top: topPadding,
                  ),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: avatarSize,
                          height: avatarSize,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFE66086),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _initials,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: avatarSize * 0.34,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.92),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _displayLevel.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF666666),
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );

    if (widget.onTap == null) {
      return header;
    }

    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: header,
    );
  }
}
