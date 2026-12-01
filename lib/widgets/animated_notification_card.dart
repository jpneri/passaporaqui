import 'package:flutter/material.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:flutter_svg/flutter_svg.dart';

double _rw(BuildContext context, double value) =>
    value * (MediaQuery.of(context).size.width / 390);
double _rh(BuildContext context, double value) =>
    value * (MediaQuery.of(context).size.height / 844);

/// Variantes: green = Concluiu uma tarefa, yellow = Novo recurso, ticket = Cada voto consome X Tickets.
enum NotificationCardVariant { green, yellow, ticket }

/// Card de notificação. [onDismiss] chamado ao clicar no X.
/// Se [manageOwnVisibility] for false, o card não se esconde — o pai controla (ex.: overlay com animação).
class AnimatedNotificationCard extends StatefulWidget {
  final String text;
  final bool isGreen;
  final NotificationCardVariant? variant;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onDismiss;
  /// Se false, apenas chama onDismiss — não altera a própria visibilidade.
  final bool manageOwnVisibility;

  const AnimatedNotificationCard({
    Key? key,
    required this.text,
    this.isGreen = false,
    this.variant,
    this.margin,
    this.padding,
    this.onDismiss,
    this.manageOwnVisibility = true,
  }) : super(key: key);

  @override
  State<AnimatedNotificationCard> createState() =>
      _AnimatedNotificationCardState();
}

class _AnimatedNotificationCardState extends State<AnimatedNotificationCard> {
  bool _visible = true;

  void _onDismiss() {
    if (mounted) {
      if (widget.manageOwnVisibility) {
        setState(() => _visible = false);
      }
      widget.onDismiss?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.variant ??
        (widget.isGreen ? NotificationCardVariant.green : NotificationCardVariant.yellow);
    final bgColor = v == NotificationCardVariant.green
        ? const Color(0xFFE8FAF0)
        : v == NotificationCardVariant.ticket
            ? const Color(0xFFFFF9C4)
            : const Color(0xFFFEFCE8);
    final textColor = v == NotificationCardVariant.green
        ? const Color(0xFF17C964)
        : v == NotificationCardVariant.ticket
            ? const Color(0xFFB88600)
            : const Color(0xFFC4841D);
    final isTicket = v == NotificationCardVariant.ticket;
    final closeIconPath = v == NotificationCardVariant.green
        ? 'assets/icons/clse_x_green.svg'
        : 'assets/icons/close_x.svg';

    final margin = widget.margin ??
        EdgeInsets.only(
          left: _rw(context, 24),
          right: _rw(context, 24),
          top: _rh(context, 40),
          bottom: 8,
        );
    return _visible
        ? Padding(
            padding: margin,
            child: SizedBox(
              height: 48,
              width: double.infinity,
              child: Container(
                padding: widget.padding != null
                    ? EdgeInsets.only(
                        left: widget.padding!.resolve(TextDirection.ltr).left,
                        right: widget.padding!.resolve(TextDirection.ltr).right,
                        top: 6,
                        bottom: 6,
                      )
                    : const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(_rw(context, 8)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (isTicket)
                    Image.asset(
                      'assets/images/ticket.png',
                      width: 24,
                      height: 24,
                      fit: BoxFit.contain,
                    )
                  else
                    SizedBox(
                      height: 20,
                      width: 20,
                      child: SvgPicture.asset(
                        v == NotificationCardVariant.green
                            ? 'assets/icons/warning_green.svg'
                            : 'assets/icons/warning_aviso.svg',
                        fit: BoxFit.contain,
                      ),
                    ),
                  SizedBox(width: _rw(context, 8)),
                  Expanded(
                    child: Text(
                      widget.text,
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w500,
                        fontSize: v == NotificationCardVariant.green || isTicket ? 12 : 11,
                        fontFamily: 'Inter',
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      TapFeedback.tap();
                      _onDismiss();
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: EdgeInsets.only(left: _rw(context, 8)),
                      child: SizedBox(
                        height: 20,
                        width: 24,
                        child: isTicket
                            ? Icon(Icons.close, size: _rw(context, 20), color: textColor)
                            : SvgPicture.asset(
                                closeIconPath,
                                fit: BoxFit.contain,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ),
          )
        : const SizedBox.shrink();
  }
}

/// Envolve [child] e mostra o card de notificação. O card fica no fluxo do layout
/// e empurra o conteúdo para baixo. O fundo da página deve ficar fora do overlay
/// (ex.: Stack com Positioned.fill(background) e o overlay com o conteúdo).
///
/// O dismiss (X) remove o card **apenas dessa página**; outras páginas mantêm
/// o card visível. Use [dismissTag] único por rota para garantir independência.
class NotificationCardOverlay extends StatefulWidget {
  final Widget child;
  final String text;
  final bool isGreen;
  final NotificationCardVariant? variant;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onDismiss;
  final double? slotHeight;
  /// Chave que identifica essa instância; passos diferentes devem ter valores diferentes.
  final Object? dismissTag;

  const NotificationCardOverlay({
    Key? key,
    required this.child,
    required this.text,
    this.isGreen = false,
    this.variant,
    this.margin,
    this.padding,
    this.onDismiss,
    this.slotHeight,
    this.dismissTag,
  }) : super(key: key);

  @override
  State<NotificationCardOverlay> createState() => _NotificationCardOverlayState();
}

class _NotificationCardOverlayState extends State<NotificationCardOverlay>
    with SingleTickerProviderStateMixin {
  bool _visible = true;
  AnimationController? _slideController;
  Animation<Offset>? _slideAnimation;
  Animation<double>? _fadeAnimation;

  static const _minTopResponsive = 40.0;
  static const _animationDuration = Duration(milliseconds: 500);

  void _initAnimationIfNeeded() {
    if (_slideController != null) return;
    _slideController = AnimationController(
      vsync: this,
      duration: _animationDuration,
    );
    // Curva suave para entrada e saída
    const curve = Curves.easeInOutCubic;
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController!,
      curve: curve,
    ));
    _fadeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(
      parent: _slideController!,
      curve: curve,
    ));
    _slideController!.forward();
  }

  @override
  void initState() {
    super.initState();
    _initAnimationIfNeeded();
  }

  @override
  void dispose() {
    _slideController?.dispose();
    super.dispose();
  }

  void _onDismiss() {
    final c = _slideController;
    if (c == null) return;
    c.addStatusListener(_onExitStatus);
    c.reverse(); // animação de saída: card sobe
  }

  void _onExitStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) {
      _slideController?.removeStatusListener(_onExitStatus);
      if (mounted) {
        setState(() => _visible = false);
        widget.onDismiss?.call();
      }
    }
  }

  EdgeInsets _effectiveMargin(BuildContext context) {
    final r = (widget.margin ?? EdgeInsets.zero).resolve(TextDirection.ltr);
    final minTop = _rh(context, _minTopResponsive);
    return EdgeInsets.only(
      left: r.left > 0 ? r.left : _rw(context, 24),
      right: r.right > 0 ? r.right : _rw(context, 24),
      top: r.top >= minTop ? r.top : minTop,
      bottom: r.bottom > 0 ? r.bottom : 8,
    );
  }

  double _slotHeight(BuildContext context) {
    if (widget.slotHeight != null) return widget.slotHeight!;
    final margin = _effectiveMargin(context);
    final r = margin.resolve(TextDirection.ltr);
    return r.top + r.bottom + 48;
  }

  @override
  Widget build(BuildContext context) {
    _initAnimationIfNeeded();
    final effectiveMargin = _effectiveMargin(context);
    final slotHeight = _slotHeight(context);
    final slideAnim = _slideAnimation;
    final fadeAnim = _fadeAnimation;
    return SafeArea(
      top: true,
      bottom: false,
      left: false,
      right: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Slot fixo: conteúdo não se move ao remover o card
          SizedBox(
            height: slotHeight,
            child: ClipRect(
              clipBehavior: Clip.hardEdge,
              child: Align(
                alignment: Alignment.topCenter,
                child: _visible
                    ? (slideAnim != null && fadeAnim != null
                        ? FadeTransition(
                            opacity: fadeAnim,
                            child: SlideTransition(
                              position: slideAnim,
                              child: AnimatedNotificationCard(
                                text: widget.text,
                                isGreen: widget.isGreen,
                                variant: widget.variant,
                                margin: effectiveMargin,
                                padding: widget.padding,
                                onDismiss: _onDismiss,
                                manageOwnVisibility: false,
                              ),
                            ),
                          )
                        : AnimatedNotificationCard(
                            text: widget.text,
                            isGreen: widget.isGreen,
                            variant: widget.variant,
                            margin: effectiveMargin,
                            padding: widget.padding,
                            onDismiss: _onDismiss,
                            manageOwnVisibility: false,
                          ))
                    : const SizedBox.shrink(),
              ),
            ),
          ),
          Expanded(child: widget.child),
        ],
      ),
    );
  }
}
