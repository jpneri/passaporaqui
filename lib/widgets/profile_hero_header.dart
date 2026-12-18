import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:carris_passageiro/api/xp_service.dart';
import 'package:carris_passageiro/services/preferences_service.dart';

/// Painel de ajuste manual do topo do perfil.
///
/// Cada grupo tem apenas 2 propriedades:
/// - `offset`: move o grupo no eixo X/Y
/// - `scale`: aumenta/reduz tamanho geral, larguras e espessuras relacionadas
///
/// Ajuste esses valores manualmente para refinar o layout.
class _HeaderGroupAdjust {
  final Offset offset;
  final double scale;

  const _HeaderGroupAdjust({
    this.offset = Offset.zero,
    this.scale = 1,
  });
}

class _ProfileHeroManualAdjustments {
  static const statsPill = _HeaderGroupAdjust(
    offset: Offset(0, 0),
    scale: 1,
  );

  static const avatar = _HeaderGroupAdjust(
    offset: Offset(0, -10),
    scale: 0.84,
  );

  static const title = _HeaderGroupAdjust(
    offset: Offset(0, -36),
    scale: 1.08,
  );

  static const progress = _HeaderGroupAdjust(
    offset: Offset(0, -18),
    scale: 0.96,
  );

  static const xpLabels = _HeaderGroupAdjust(
    offset: Offset(0, -10),
    scale: 0.94,
  );
}

class ProfileHeroHeader extends StatefulWidget {
  final PreferencesService preferencesService;
  final String backgroundAsset;
  final String? frameAsset;
  final VoidCallback onAvatarTap;
  final VoidCallback onTitleTap;
  final int refreshToken;
  /// Incrementado quando o separador Perfil fica visível; força novo GET /xp/nivel com log em debug.
  final int profileRefreshSession;
  /// Quando preenchidos (ex.: GET /xp/tickets), o cartão de bilhete mostra ativos/limite em vez de % XP.
  final int? bilhetesAtivos;
  final int? bilhetesLimite;

  const ProfileHeroHeader({
    Key? key,
    required this.preferencesService,
    required this.onAvatarTap,
    required this.onTitleTap,
    this.refreshToken = 0,
    this.profileRefreshSession = 0,
    this.bilhetesAtivos,
    this.bilhetesLimite,
    this.backgroundAsset = 'assets/images/bg-menu.png',
    this.frameAsset,
  }) : super(key: key);

  @override
  State<ProfileHeroHeader> createState() => _ProfileHeroHeaderState();
}

class _ProfileHeroHeaderState extends State<ProfileHeroHeader> {
  String _name = 'Utilizador';
  String _title = 'Caçador de Recompensas';
  int _saldoXp = 500;
  int _proximoMarcoXp = 2000;

  @override
  void initState() {
    super.initState();
    _loadHeaderData(debugLog: widget.profileRefreshSession > 0);
  }

  @override
  void reassemble() {
    super.reassemble();
    _loadHeaderData();
  }

  @override
  void didUpdateWidget(covariant ProfileHeroHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    final sessionChanged =
        oldWidget.profileRefreshSession != widget.profileRefreshSession;
    final titleRefreshChanged = oldWidget.refreshToken != widget.refreshToken;
    if (sessionChanged || titleRefreshChanged) {
      _loadHeaderData(debugLog: sessionChanged);
    }
  }

  Future<void> _loadHeaderData({bool debugLog = false}) async {
    await widget.preferencesService.init();
    final xpService = XpService(widget.preferencesService);
    final name = await widget.preferencesService.getUserNameOrFromJwt();
    final savedLevel = await widget.preferencesService.getUserLevelLabelOrFromJwt();
    final nivelConfig = await xpService.getNivelConfig(debugLog: debugLog);

    final resolvedTitle = () {
      if (savedLevel != null && savedLevel.trim().isNotEmpty) {
        return savedLevel.trim();
      }
      final xpTitle = nivelConfig?.titulo.trim();
      if (xpTitle != null && xpTitle.isNotEmpty) return xpTitle;
      return 'Caçador de Recompensas';
    }();

    if (!mounted) return;
    setState(() {
      _name = (name != null && name.trim().isNotEmpty) ? name.trim() : 'Utilizador';
      _title = resolvedTitle;
      _saldoXp = nivelConfig?.saldo ?? _saldoXp;
      _proximoMarcoXp = nivelConfig?.proximoMarco ?? _proximoMarcoXp;
    });
  }

  String get _initials {
    final parts = _name
        .split(RegExp(r'\s+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  double get _progress {
    if (_proximoMarcoXp <= 0) return 0;
    return (_saldoXp / _proximoMarcoXp).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1024 / 768,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;
          const statsAdjust = _ProfileHeroManualAdjustments.statsPill;
          const avatarAdjust = _ProfileHeroManualAdjustments.avatar;
          const titleAdjust = _ProfileHeroManualAdjustments.title;
          const progressAdjust = _ProfileHeroManualAdjustments.progress;
          const xpLabelsAdjust = _ProfileHeroManualAdjustments.xpLabels;

          final leftCardWidth =
              ((width * 0.100).clamp(60.0, 80.0) * statsAdjust.scale)
                  .clamp(56.0, 104.0);
          final leftCardHeight =
              ((height * 0.39).clamp(118.0, 182.0) * statsAdjust.scale)
                  .clamp(102.0, 220.0);
          final avatarSize =
              ((width * 0.23).clamp(92.0, 118.0) * avatarAdjust.scale)
                  .clamp(84.0, 160.0);
          final frameSize = avatarSize * 1.85;
          final editButtonSize =
              ((width * 0.060).clamp(32.0, 40.0) * avatarAdjust.scale)
                  .clamp(28.0, 46.0);
          final crownBadgeSize =
              ((width * 0.15).clamp(60.0, 84.0) * progressAdjust.scale)
                  .clamp(56.0, 96.0);
          final titleWidth =
              (width * 0.72 * titleAdjust.scale).clamp(180.0, width * 0.9);
          final progressBarHeight =
              ((height * 0.042).clamp(14.0, 22.0) * progressAdjust.scale)
                  .clamp(12.0, 28.0);
          final horizontalPadding = (width * 0.04).clamp(12.0, 24.0);
          final titleTop = height * 0.665 + titleAdjust.offset.dy;
          final progressTop = height * 0.735 + progressAdjust.offset.dy;
          final progressUsableWidth =
              ((width - horizontalPadding * 2) * progressAdjust.scale)
                  .clamp(width * 0.76, width - horizontalPadding * 2);
          final progressBadgeInset = crownBadgeSize * 0.01;
          final progressBlockWidth =
              (progressUsableWidth - progressBadgeInset).clamp(
            width * 0.72,
            width - horizontalPadding * 2,
          );
          final progressTrackWidth =
              (progressBlockWidth - crownBadgeSize * 0.46).clamp(
            width * 0.58,
            progressBlockWidth,
          );
          final progressLeft =
              horizontalPadding +
              ((width - horizontalPadding * 2) - progressBlockWidth) / 2 +
              progressAdjust.offset.dx;
          final titleHorizontalInset =
              ((width * 0.14) - titleAdjust.offset.dx).clamp(8.0, width * 0.22);
          final xpLabelsWidth =
              ((progressTrackWidth + crownBadgeSize * 0.08) *
                      xpLabelsAdjust.scale)
                  .clamp(width * 0.52, progressBlockWidth);
          final xpLabelsLeft =
              progressLeft +
              ((progressTrackWidth - xpLabelsWidth) / 2) +
              xpLabelsAdjust.offset.dx;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Image.asset(
                  widget.backgroundAsset,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
              ),
              Positioned(
                left: width * 0.07 + statsAdjust.offset.dx,
                top: height * 0.20 + statsAdjust.offset.dy,
                child: _ProfileStatPill(
                  width: leftCardWidth,
                  height: leftCardHeight,
                  progressPercent: (_progress * 100).round(),
                  saldoXp: _saldoXp,
                  bilhetesAtivos: widget.bilhetesAtivos,
                  bilhetesLimite: widget.bilhetesLimite,
                ),
              ),
              Positioned(
                top: height * 0.10 + avatarAdjust.offset.dy,
                left: 0,
                right: 0,
                child: Center(
                  child: Transform.translate(
                    offset: Offset(avatarAdjust.offset.dx, 0),
                    child: SizedBox(
                      width: frameSize + editButtonSize * 0.7,
                      height: frameSize + editButtonSize * 0.5,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          if (widget.frameAsset != null && widget.frameAsset!.isNotEmpty)
                            Image.asset(
                              widget.frameAsset!,
                              width: frameSize,
                              height: frameSize,
                              fit: BoxFit.contain,
                            ),
                          GestureDetector(
                            onTap: widget.onAvatarTap,
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              width: avatarSize,
                              height: avatarSize,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFFE66086),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 4 * avatarAdjust.scale.clamp(0.8, 1.4),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.14),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _initials,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: avatarSize * 0.30,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            top: frameSize * 0.17,
                            child: _CircularEditButton(
                              size: editButtonSize,
                              onTap: widget.onAvatarTap,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: progressLeft,
                width: progressBlockWidth,
                top: progressTop,
                child: SizedBox(
                  height: crownBadgeSize,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 0,
                        width: progressTrackWidth,
                        top: (crownBadgeSize - progressBarHeight) / 2,
                        child: Container(
                          height: progressBarHeight,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.98),
                            borderRadius:
                                BorderRadius.circular(progressBarHeight / 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: LayoutBuilder(
                            builder: (context, barConstraints) {
                              final clampedProgress =
                                  _progress.clamp(0.0, 1.0).toDouble();
                              final fillWidth = (clampedProgress <= 0 ? 0.04 : clampedProgress) *
                                  barConstraints.maxWidth;
                              return Stack(
                                children: [
                                  Positioned(
                                    left: 0,
                                    top: 0,
                                    bottom: 0,
                                    child: Container(
                                      width: fillWidth.clamp(
                                        progressBarHeight,
                                        barConstraints.maxWidth,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFD400),
                                        borderRadius: BorderRadius.circular(
                                          progressBarHeight / 2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                      Positioned(
                        right: progressBadgeInset,
                        top: 0,
                        child: Container(
                          width: crownBadgeSize,
                          height: crownBadgeSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(
                              color: const Color(0xFFFFD400),
                              width: 2.8,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.06),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            FontAwesomeIcons.crown,
                            size: crownBadgeSize * 0.40,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: xpLabelsLeft,
                width: xpLabelsWidth,
                bottom: height * 0.075 + xpLabelsAdjust.offset.dy,
                child: Row(
                  children: [
                    Text(
                      '$_saldoXp XP',
                      style: TextStyle(
                        color: const Color(0xFF343434),
                        fontSize:
                            ((width * 0.043).clamp(15.0, 21.0) * xpLabelsAdjust.scale)
                                .clamp(13.0, 24.0),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$_proximoMarcoXp XP',
                      style: TextStyle(
                        color: const Color(0xFF343434),
                        fontSize:
                            ((width * 0.043).clamp(15.0, 21.0) * xpLabelsAdjust.scale)
                                .clamp(13.0, 24.0),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: titleTop,
                left: titleHorizontalInset,
                right: titleHorizontalInset,
                child: GestureDetector(
                  onTap: widget.onTitleTap,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: titleWidth),
                          child: Text(
                            _title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: const Color(0xFF343434),
                              fontSize:
                                  ((width * 0.038).clamp(10.0, 19.0) * titleAdjust.scale)
                                      .clamp(12.0, 24.0),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _CircularEditButton(
                          size: (editButtonSize * titleAdjust.scale).clamp(28.0, 46.0),
                          onTap: widget.onTitleTap,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CircularEditButton extends StatelessWidget {
  final double size;
  final VoidCallback onTap;

  const _CircularEditButton({
    required this.size,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const minTap = 48.0;
    final extra = size < minTap ? (minTap - size) / 2 : 0.0;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.all(extra),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFD93A63),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.10),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.edit_outlined,
            size: size * 0.48,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _ProfileStatPill extends StatelessWidget {
  final double width;
  final double height;
  final int progressPercent;
  final int saldoXp;
  final int? bilhetesAtivos;
  final int? bilhetesLimite;

  const _ProfileStatPill({
    required this.width,
    required this.height,
    required this.progressPercent,
    required this.saldoXp,
    this.bilhetesAtivos,
    this.bilhetesLimite,
  });

  String get _topStatLabel {
    final a = bilhetesAtivos;
    final lim = bilhetesLimite;
    if (a != null && lim != null && lim > 0) {
      final aa = a.clamp(0, lim);
      return '$aa/$lim';
    }
    return '${progressPercent.clamp(0, 100)}/100';
  }

  @override
  Widget build(BuildContext context) {
    final iconSize = width * 0.28;
    final labelSize = (width * 0.19).clamp(9.0, 12.0);

    return Container(
      width: width,
      height: height,
      padding: EdgeInsets.symmetric(vertical: height * 0.08),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.96),
        borderRadius: BorderRadius.circular(width / 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            children: [
              Icon(
                Icons.confirmation_number_outlined,
                size: iconSize,
                color: Colors.black,
              ),
              SizedBox(height: height * 0.045),
              Text(
                _topStatLabel,
                style: TextStyle(
                  fontSize: labelSize,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
              ),
            ],
          ),
          Column(
            children: [
              Icon(
                FontAwesomeIcons.crown,
                size: iconSize * 0.82,
                color: Colors.black,
              ),
              SizedBox(height: height * 0.045),
              Text(
                '$saldoXp XP',
                style: TextStyle(
                  fontSize: labelSize,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
