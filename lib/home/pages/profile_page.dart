import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/services/tickets_balance_notifier.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:carris_passageiro/api/reservas_service.dart';
import 'package:carris_passageiro/home/pages/reserva_confirmada_page.dart';
import 'package:carris_passageiro/home/pages/votar_estabelecimentos_page.dart';
import 'package:carris_passageiro/home/pages/checkin/widgets/checkin_bottom_sheet.dart';
import 'package:carris_passageiro/home/pages/conta_gerente_page.dart';
import 'package:carris_passageiro/home/pages/gerente_ativo_detalhe_page.dart';
import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/api/xp_referencia_tipo.dart';
import 'package:carris_passageiro/api/xp_service.dart';
import 'package:carris_passageiro/api/xp_ticket.dart';
import 'package:carris_passageiro/widgets/animated_notification_card.dart';
import 'package:carris_passageiro/widgets/indicacao_form_content.dart';
import 'package:carris_passageiro/widgets/profile_hero_header.dart';
import 'package:carris_passageiro/colaborador/colaborador_indicacao_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.preferencesService,
    this.onTabChange,
    this.onLogout,
    /// Incrementado pelo ecrã pai quando o utilizador entra no Perfil (ex.: HomePage).
    this.profileRefreshSession = 0,
  });

  final PreferencesService preferencesService;
  final void Function(int)? onTabChange;
  final VoidCallback? onLogout;
  final int profileRefreshSession;

  /// Pode ser chamado de outros módulos (ex.: checkin) para abrir o sheet
  /// "Registar Estabelecimentos" / "Indique um dos seus estabelecimentos..."
  static void showRegistarEstabelecimentoSheet(
    BuildContext context, {
    required PreferencesService preferencesService,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          _RegistarEstabelecimentoBottomSheet(
              preferencesService: preferencesService),
    );
  }

  /// Abre o sheet "As Minhas Reservas" (mesma lista do perfil). Pode ser
  /// chamado a partir do bottom sheet de sucesso de reserva.
  static void showReservasSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _ReservasBottomSheet(),
    );
  }

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _showAviso = false;
  List<Map<String, String>>? _votados;
  bool _mostraSugestoes = false;
  bool _mostraNovoEstabelecimento = false;
  int _quadroSelecionado = 0;
  int _titleRefreshToken = 0;
  /// Último `credito_diario` devolvido pelo servidor no GET /xp/tickets (só exibição no hero).
  XpCreditoDiario? _creditoTickets;

  static const List<String> _quadros = [
    'assets/images/fr-jap.png',
    'assets/images/fr-mac.png',
    'assets/images/fr-jap.png',
  ];

  final List<Conquista> conquistas = const [
    Conquista(
      nome: 'Itadakimasu',
      imagem: 'assets/images/japan2.png',
      descricao: 'Avalie 20 ou mais restaurantes orientais',
      data: '6/nov/2024',
      pessoas: 1200,
    ),
    Conquista(
      nome: 'Mangia Bene!',
      imagem: 'assets/images/italian2.png',
      descricao: 'Avalie 20 ou mais restaurantes orientais',
      data: '6/abr/2024',
      pessoas: 560,
    ),
    Conquista(
      nome: 'Que Rico!',
      imagem: 'assets/images/mex2.png',
      descricao: 'Avalie 20 ou mais restaurantes mexicanos',
      data: '—',
      pessoas: 0,
    ),
    Conquista(
      nome: 'Que Rico!',
      imagem: 'assets/images/mex2.png',
      descricao: 'Avalie 20 ou mais restaurantes mexicanos',
      data: '—',
      pessoas: 0,
    ),
  ];

  @override
  void initState() {
    super.initState();
    TicketsBalanceNotifier.instance.addListener(_onTicketsBalanceChanged);
    _loadQuadroSelecionado();
    if (widget.profileRefreshSession > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncTicketsCreditoForHeader();
      });
    }
  }

  void _onTicketsBalanceChanged() {
    if (mounted) _syncTicketsCreditoForHeader();
  }

  @override
  void dispose() {
    TicketsBalanceNotifier.instance.removeListener(_onTicketsBalanceChanged);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.profileRefreshSession != oldWidget.profileRefreshSession &&
        widget.profileRefreshSession > 0) {
      _syncTicketsCreditoForHeader();
    }
  }

  /// Chama GET /xp/tickets (o servidor aplica crédito se couber); atualiza o cartão com o JSON.
  Future<void> _syncTicketsCreditoForHeader() async {
    await widget.preferencesService.init();
    final out = await XpService(widget.preferencesService)
        .getTickets(debugLog: kDebugMode);
    if (!mounted) return;
    setState(() {
      if (out.success) {
        _creditoTickets = out.creditoDiario;
      }
      if (out.userNotFound || out.unauthorized) {
        _creditoTickets = null;
      }
    });
  }

  Future<void> _loadQuadroSelecionado() async {
    final index = await PreferencesService.getQuadroSelecionado();
    if (!mounted) return;
    final clamped = index.clamp(0, _quadros.length - 1);
    setState(() => _quadroSelecionado = clamped);
  }

  void _showPerfilBottomSheet(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _PerfilBottomSheet(
        conquistas: conquistas,
        onQuadroChanged: (novoIndex) {
          if (mounted) setState(() => _quadroSelecionado = novoIndex);
        },
      ),
    );
    // Atualizar ao fechar o sheet (caso tenha mudado no sheet)
    if (mounted) _loadQuadroSelecionado();
  }

  void _mostrarAvisoComBottomSheet(List<Map<String, String>> votados) async {
    setState(() {
      _showAviso = true;
      _votados = votados;
    });
    // Espera um pequeno delay para garantir o aviso visível antes do bottom sheet
    await Future.delayed(const Duration(milliseconds: 400));
    if (mounted) {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => VotacaoSucessoBottomSheet(
            estabelecimentos: votados,
            preferencesService: widget.preferencesService),
      );
    }
    // Esconde o aviso depois de 4 segundos após fechar o bottom sheet
    await Future.delayed(const Duration(seconds: 4));
    if (mounted) {
      setState(() {
        _showAviso = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Column(
          children: [
            ProfileHeroHeader(
              preferencesService: widget.preferencesService,
              refreshToken: _titleRefreshToken,
              profileRefreshSession: widget.profileRefreshSession,
              bilhetesAtivos: _creditoTickets?.ativosAtuais,
              bilhetesLimite: _creditoTickets?.limiteAtivos,
              frameAsset: _quadros[_quadroSelecionado],
              onAvatarTap: () => _showPerfilBottomSheet(context),
              onTitleTap: () async {
                final selectedTitle = await showModalBottomSheet<String>(
                  context: context,
                  backgroundColor: Colors.transparent,
                  builder: (context) => _TitulosBottomSheet(
                    preferencesService: widget.preferencesService,
                  ),
                );
                if (!mounted || selectedTitle == null || selectedTitle.isEmpty) {
                  return;
                }
                setState(() => _titleRefreshToken++);
              },
            ),
            Expanded(
              child: _ProfileContent(
                preferencesService: widget.preferencesService,
                onTabChange: widget.onTabChange,
                onLogout: widget.onLogout,
                onVotacaoConcluida: _mostrarAvisoComBottomSheet,
              ),
            ),
          ],
        ),
        if (_showAviso)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: MediaQuery.of(context).size.width / 390 * 25,
                    vertical: MediaQuery.of(context).size.height / 844 * 12),
                child: AnimatedNotificationCard(
                  text: 'Concluiu uma tarefa da semana!',
                  isGreen: true,
                  margin: EdgeInsets.zero,
                  padding: EdgeInsets.symmetric(
                      horizontal: MediaQuery.of(context).size.width / 390 * 20,
                      vertical: MediaQuery.of(context).size.height / 844 * 12),
                  onDismiss: () => setState(() => _showAviso = false),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ProfileContent extends StatelessWidget {
  const _ProfileContent({
    Key? key,
    required this.preferencesService,
    this.onTabChange,
    this.onLogout,
    this.onVotacaoConcluida,
  }) : super(key: key);

  final PreferencesService preferencesService;
  final void Function(int)? onTabChange;
  final VoidCallback? onLogout;
  final void Function(List<Map<String, String>> votados)? onVotacaoConcluida;

  final List<Conquista> conquistas = const [
    Conquista(
      nome: 'Itadakimasu',
      imagem: 'assets/images/japan2.png',
      descricao: 'Avalie 20 ou mais restaurantes orientais',
      data: '6/nov/2024',
      pessoas: 1200,
    ),
    Conquista(
      nome: 'Mangia Bene!',
      imagem: 'assets/images/italian2.png',
      descricao: 'Avalie 20 ou mais restaurantes orientais',
      data: '6/abr/2024',
      pessoas: 560,
    ),
    Conquista(
      nome: 'Que Rico!',
      imagem: 'assets/images/mex2.png',
      descricao: 'Avalie 20 ou mais restaurantes mexicanos',
      data: '—',
      pessoas: 0,
    ),
    Conquista(
      nome: 'Que Rico!',
      imagem: 'assets/images/mex2.png',
      descricao: 'Avalie 20 ou mais restaurantes mexicanos',
      data: '—',
      pessoas: 0,
    ),
  ];

  void _showConquistaDetail(BuildContext context, Conquista conquista) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _ConquistaDetailSheet(conquista: conquista),
    );
  }

  void _showReservasSheet(BuildContext context) {
    ProfilePage.showReservasSheet(context);
  }

  void _showCartoesFidelidadeSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _CartoesFidelidadeBottomSheet(),
    );
  }

  void _showSuporteSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const SuporteBottomSheet(),
    );
  }

  void _showIndicarAmigosSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const IndicarAmigosBottomSheet(),
    );
  }

  void _showSubirNivelSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _SubirNivelBottomSheet(
        preferencesService: preferencesService,
        parentContext: context,
      ),
    );
  }

  void _showRegistarEstabelecimentoSheet(BuildContext context) {
    ProfilePage.showRegistarEstabelecimentoSheet(context,
        preferencesService: preferencesService);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color.fromARGB(255, 255, 255, 255),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 24),
            const Text('Conquistas',
                style: TextStyle(fontWeight: FontWeight.w400, fontSize: 16)),
            const SizedBox(height: 12),
            SizedBox(
              height: 100,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: conquistas.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, i) => GestureDetector(
                  onTap: () => _showConquistaDetail(context, conquistas[i]),
                  child: _ConquistaImage(conquistas[i].imagem),
                ),
              ),
            ),
            const SizedBox(height: 24),
            _MenuItem(
                'As Minhas Reservas', 'assets/icons/as_minhas_reservas.png',
                onTap: () => _showReservasSheet(context)),
            _MenuItem('Meus Cartões Fidelidade', 'assets/icons/fidelidade.png',
                onTap: () => _showCartoesFidelidadeSheet(context)),
            _MenuItem(
                'Como subir de nível?', 'assets/icons/como_subir_de_nivel.png',
                onTap: () => _showSubirNivelSheet(context)),
            const SizedBox(height: 4),
            const Divider(height: 24, thickness: 0.7, color: Color(0xFFE0E0E0)),
            const Text('COLABORAR',
                style: TextStyle(
                    fontWeight: FontWeight.w300,
                    fontSize: 12,
                    color: Color(0xFF000000),
                    letterSpacing: 1.1)),
            const SizedBox(height: 10),
            _MenuItem('Registar Estabelecimentos',
                'assets/icons/registrar_estabelecimentos.png',
                onTap: () => _showRegistarEstabelecimentoSheet(context)),
            _MenuItem('Votar em Estabelecimentos',
                'assets/icons/votar_em_estabelecimentos.png', onTap: () async {
              final votados =
                  await Navigator.of(context).push<List<Map<String, String>>>(
                MaterialPageRoute(
                  builder: (_) => VotarEstabelecimentosPage(
                    preferencesService: preferencesService,
                  ),
                ),
              );
              if (votados != null &&
                  votados.isNotEmpty &&
                  onVotacaoConcluida != null) {
                onVotacaoConcluida!(votados);
              }
            }),
            _MenuItem('Indicar Amigos', 'assets/icons/indicar_amigos.png',
                onTap: () => _showIndicarAmigosSheet(context)),
            const SizedBox(height: 18),
            const Divider(height: 24, thickness: 0.7, color: Color(0xFFE0E0E0)),
            const Text('CONTAS',
                style: TextStyle(
                    fontWeight: FontWeight.w300,
                    fontSize: 12,
                    color: Color(0xFF000000),
                    letterSpacing: 1.1)),
            const SizedBox(height: 10),
            _MenuItem('A Minha Conta de Gerente',
                'assets/icons/minha_conta_gerente.png', onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ContaGerentePage(),
                ),
              );
            }),
            _MenuItem(
                'Conta Gerente Ativa', 'assets/icons/minha_conta_gerente.png',
                onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const GerenteAtivoDetalhePage(),
                ),
              );
            }),
            const SizedBox(height: 18),
            const Divider(height: 24, thickness: 0.7, color: Color(0xFFE0E0E0)),
            const Text('PREFERÊNCIAS',
                style: TextStyle(
                    fontWeight: FontWeight.w300,
                    fontSize: 12,
                    color: Color(0xFF000000),
                    letterSpacing: 1.1)),
            const SizedBox(height: 10),
            _MenuItem('Notificações', 'assets/icons/notificacoes.png',
                onTap: () {}),
            _MenuItem('Acessibilidade', 'assets/icons/acessibilidade.png',
                onTap: () {}),
            const SizedBox(height: 20),
            _MenuItem('Política de Privacidade',
                'assets/icons/politica_de_privacidade.png',
                onTap: () {}),
            _MenuItem('Suporte', 'assets/icons/suporte.png',
                onTap: () => _showSuporteSheet(context)),
            _MenuItem('Sair', 'assets/icons/sair.png',
                onTap: () => _showLogoutConfirmation(context),
                color: Colors.red),
            const SizedBox(height: 150),
          ],
        ),
      ),
    );
  }

  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(
            'Sair',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
          ),
          content: const Text(
            'Deseja mesmo sair?',
            style: TextStyle(
              fontSize: 16,
              color: Color(0xFF444444),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Cancelar',
                style: TextStyle(
                  color: Color(0xFF888888),
                  fontSize: 16,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                if (onLogout != null) {
                  onLogout!();
                }
              },
              child: const Text(
                'Sair',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class Conquista {
  final String nome;
  final String imagem;
  final String descricao;
  final String data;
  final int pessoas;
  const Conquista({
    required this.nome,
    required this.imagem,
    required this.descricao,
    required this.data,
    required this.pessoas,
  });
}

class _ConquistaDetailSheet extends StatelessWidget {
  final Conquista conquista;
  const _ConquistaDetailSheet({required this.conquista, Key? key})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.transparent,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
        padding: const EdgeInsets.only(left: 0, right: 0, top: 0, bottom: 80),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0E0E0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  conquista.nome,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 22,
                    color: Colors.black,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    conquista.imagem,
                    width: 140,
                    height: 160,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  conquista.descricao,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: 15,
                    color: Color(0xFF444444),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Divider(
                  height: 24, thickness: 0.7, color: Color(0xFFE0E0E0)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      conquista.data != '—'
                          ? 'Conquistado em ${conquista.data}'
                          : '',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: Colors.black,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    if (conquista.pessoas > 0)
                      Text(
                        '${conquista.pessoas} pessoas já conquistaram',
                        style: const TextStyle(
                          fontWeight: FontWeight.w400,
                          fontSize: 13,
                          color: Color(0xFF888888),
                        ),
                        textAlign: TextAlign.center,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final String title;
  final String asset;
  final VoidCallback onTap;
  final Color? color;
  const _MenuItem(this.title, this.asset,
      {required this.onTap, this.color, Key? key})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
      leading: SizedBox(
        width: 20,
        height: 20,
        child: Image.asset(
          asset,
          width: 20,
          height: 20,
          color: color,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w400,
          fontSize: 15,
          color: color ?? const Color(0xFF222222),
          letterSpacing: 0.1,
        ),
      ),
      trailing: title == 'Sair' || title == 'Suporte'
          ? null
          : const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.black),
      onTap: onTap,
      minLeadingWidth: 28,
      horizontalTitleGap: 8,
      dense: true,
      visualDensity: const VisualDensity(vertical: -4),
    );
  }
}

class _ConquistaImage extends StatelessWidget {
  final String asset;
  const _ConquistaImage(this.asset, {Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.asset(
        asset,
        width: 90,
        height: 100,
        fit: BoxFit.contain,
      ),
    );
  }
}

class _ReservasBottomSheet extends StatefulWidget {
  const _ReservasBottomSheet({Key? key}) : super(key: key);

  @override
  State<_ReservasBottomSheet> createState() => _ReservasBottomSheetState();
}

class _ReservasBottomSheetState extends State<_ReservasBottomSheet> {
  int _selectedTab = 0; // 0: aguardando, 1: confirmado, 2: cancelado, 3: concluído
  final List<String> _tabs = [
    'aguardando',
    'confirmado',
    'cancelado',
    'concluído',
  ];

  List<Map<String, dynamic>>? _reservas; // null = a carregar
  String? _error;

  static const List<String> _monthNames = [
    'Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun',
    'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez',
  ];

  @override
  void initState() {
    super.initState();
    _loadReservas();
  }

  /// Converte status da API para índice do tab (0 aguardando, 1 confirmado, 2 cancelado, 3 concluído).
  static int _statusToTabIndex(String? status) {
    switch (status?.toLowerCase()) {
      case 'aguardando': return 0;
      case 'confirmado': return 1;
      case 'cancelado': return 2;
      case 'concluído': return 3;
      default: return 0;
    }
  }

  /// Normaliza um item da API para o formato do card (inclui latitude/longitude para a página de detalhes).
  static Map<String, dynamic> _normalizarReserva(Map<String, dynamic> r) {
    final est = r['estabelecimento'];
    final estMap = est is Map<String, dynamic> ? est : <String, dynamic>{};
    final dataStr = r['data_reserva']?.toString() ?? '';
    final horaStr = r['hora_reserva']?.toString() ?? '';
    final dataFormatada = _formatDataHora(dataStr, horaStr);
    final status = r['status']?.toString() ?? 'aguardando';
    final statusTab = _statusToTabIndex(status);
    final lat = estMap['latitude'];
    final lng = estMap['longitude'];
    return {
      'id': r['id'],
      'status': status,
      'statusTab': statusTab,
      'data_reserva': dataStr,
      'hora_reserva': horaStr,
      'img': estMap['foto']?.toString() ?? '',
      'nome': estMap['nome']?.toString() ?? '—',
      'numero': '#${r['id'] ?? ''}',
      'data': dataFormatada,
      'pessoa': estMap['telefone']?.toString() ?? estMap['endereco']?.toString() ?? '—',
      'endereco': estMap['endereco']?.toString(),
      'telefone': estMap['telefone']?.toString(),
      'latitude': lat is num ? lat.toDouble() : (double.tryParse(lat?.toString() ?? '') ?? null),
      'longitude': lng is num ? lng.toDouble() : (double.tryParse(lng?.toString() ?? '') ?? null),
    };
  }

  static String _formatDataHora(String dataReserva, String horaReserva) {
    if (dataReserva.isEmpty) return '—';
    final parts = dataReserva.split('-');
    if (parts.length < 3) return dataReserva;
    final y = parts[0];
    final m = int.tryParse(parts[1]) ?? 0;
    final d = parts[2];
    final monthName = m >= 1 && m <= 12 ? _monthNames[m - 1] : '';
    String hora = horaReserva;
    if (hora.length >= 5) hora = hora.substring(0, 5);
    return '$d $monthName $y, $hora';
  }

  Future<void> _loadReservas() async {
    setState(() {
      _reservas = null;
      _error = null;
    });
    final prefs = PreferencesService();
    final service = ReservasService(prefs);
    final list = await service.listarReservas();
    if (!mounted) return;
    if (list == null) {
      setState(() => _error = 'Não foi possível carregar as reservas. Tente novamente.');
      return;
    }
    setState(() {
      _reservas = list.map(_normalizarReserva).toList();
    });
  }

  Widget _buildSkeleton(ScrollController scrollController) {
    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: 5,
      itemBuilder: (_, __) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 16,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 14,
                    width: 120,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 13,
                    width: 80,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reservasFiltradas = _reservas == null
        ? <Map<String, dynamic>>[]
        : _reservas!.where((r) => (r['statusTab'] as int?) == _selectedTab).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0E0E0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  'As Minhas Reservas',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 20,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Abas de filtro
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _tabs.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemBuilder: (context, i) => GestureDetector(
                    onTap: () => setState(() => _selectedTab = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 8),
                      decoration: BoxDecoration(
                        color: _selectedTab == i
                            ? const Color(0xFFFFE066)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: _selectedTab == i
                              ? const Color(0xFFFFE066)
                              : const Color(0xFFCCCCCC),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        _tabs[i],
                        style: TextStyle(
                          color: _selectedTab == i
                              ? Colors.black
                              : const Color(0xFF888888),
                          fontWeight: FontWeight.w500,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _reservas == null && _error == null
                    ? _buildSkeleton(scrollController)
                    : _error != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.error_outline, size: 48, color: Colors.grey[400]),
                                  const SizedBox(height: 16),
                                  Text(
                                    _error!,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : reservasFiltradas.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Image.asset(
                                      'assets/icons/ndporaqui.png',
                                      width: 120,
                                      height: 120,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => Icon(
                                        Icons.inbox_outlined,
                                        size: 80,
                                        color: Colors.grey[400],
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Não há nada aqui',
                                      style: TextStyle(
                                        color: Colors.grey[400],
                                        fontSize: 16,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.separated(
                                controller: scrollController,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                itemCount: reservasFiltradas.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 12),
                                itemBuilder: (context, i) {
                                  final r = reservasFiltradas[i];
                                  final statusTab = r['statusTab'] as int? ?? 0;
                                  return GestureDetector(
                                    onTap: statusTab == 1
                                        ? () async {
                                            final result = await Navigator.of(context).push<bool>(
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    ReservaConfirmadaPage(reserva: r),
                                              ),
                                            );
                                            if (result == true && mounted) _loadReservas();
                                          }
                                        : null,
                                    child: _ReservaCard(
                                      img: r['img'] as String? ?? '',
                                      nome: r['nome'] as String? ?? '—',
                                      numero: r['numero'] as String? ?? '—',
                                      data: r['data'] as String? ?? '—',
                                      pessoa: r['pessoa'] as String? ?? '—',
                                      isAguardando: statusTab == 0,
                                      isCancelado: statusTab == 2,
                                      isConcluido: statusTab == 3,
                                      onAvaliar: statusTab == 3
                                          ? () {
                                              Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (_) => AvaliacaoPage(
                                                    reserva: {
                                                      'nome': r['nome'],
                                                      'data': r['data'],
                                                      'pessoa': r['pessoa'],
                                                    },
                                                  ),
                                                ),
                                              );
                                            }
                                          : null,
                                    ),
                                  );
                                },
                              ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ReservaCard extends StatelessWidget {
  final String img;
  final String nome;
  final String numero;
  final String data;
  final String pessoa;
  final bool isAguardando; // aguardando: sem ícone de olho e sem clique
  final bool isCancelado;
  final bool isConcluido;
  final VoidCallback? onAvaliar;
  const _ReservaCard({
    required this.img,
    required this.nome,
    required this.numero,
    required this.data,
    required this.pessoa,
    this.isAguardando = false,
    this.isCancelado = false,
    this.isConcluido = false,
    this.onAvaliar,
    Key? key,
  }) : super(key: key);

  static const _statusIconSize = 18.0;

  String _statusIconAsset() {
    if (isAguardando) return 'assets/icons/reservas/aguardando.svg';
    if (isCancelado) return 'assets/icons/reservas/cancelado.svg';
    if (isConcluido) return 'assets/icons/reservas/concluido.svg';
    return 'assets/icons/reservas/confirmado.svg';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFB0B0B0), width: 1),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Mostrar imagem apenas se não for cancelado
              if (!isCancelado) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: img.startsWith('http://') || img.startsWith('https://')
                      ? Image.network(
                          img,
                          width: 54,
                          height: 54,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 54,
                            height: 54,
                            color: Colors.grey[300],
                            child: Icon(Icons.store, color: Colors.grey[500]),
                          ),
                        )
                      : Image.asset(
                          img.isNotEmpty ? img : 'assets/images/comercio.png',
                          width: 54,
                          height: 54,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 54,
                            height: 54,
                            color: Colors.grey[300],
                            child: Icon(Icons.store, color: Colors.grey[500]),
                          ),
                        ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '$numero • $nome',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: Colors.black,
                          ),
                        ),
                        const Spacer(),
                        SvgPicture.asset(
                          _statusIconAsset(),
                          width: _statusIconSize,
                          height: _statusIconSize,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      data,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF444444),
                      ),
                    ),
                    Text(
                      pessoa,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF888888),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Botão "avaliar" apenas para registros concluídos
          if (isConcluido) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onAvaliar,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFB0B0B0), width: 1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  backgroundColor: Colors.white,
                ),
                child: const Text(
                  'avaliar',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// --- Meus Cartões Fidelidade ---
enum _FidelidadeFiltro { aberto, expirado, concluido }

extension on _FidelidadeFiltro {
  String get value => switch (this) {
        _FidelidadeFiltro.aberto => 'aberto',
        _FidelidadeFiltro.expirado => 'expirado',
        _FidelidadeFiltro.concluido => 'concluido',
      };
}

class _CartoesFidelidadeBottomSheet extends StatefulWidget {
  const _CartoesFidelidadeBottomSheet({Key? key}) : super(key: key);

  @override
  State<_CartoesFidelidadeBottomSheet> createState() =>
      _CartoesFidelidadeBottomSheetState();
}

class _CartoesFidelidadeBottomSheetState
    extends State<_CartoesFidelidadeBottomSheet> {
  _FidelidadeFiltro _filtro = _FidelidadeFiltro.aberto;

  static const List<Map<String, dynamic>> _cartoes = [
    {
      'status': 'expirado',
      'progresso': '4 de 6',
      'nome': 'Pizzaria Lisboa',
      'endereco':
          'Bairro Do Avillez - Rua Nova Da Trindade, 18. 1200-303 Lisboa',
      'recompensa': '1 Burguer / 1 Burger Simples',
      'dataStatus': 'Expirou Em 22/04/2025',
      'img': 'assets/images/vote_est_1.png',
    },
    {
      'status': 'concluido',
      'progresso': '8 de 8',
      'nome': 'Naruto do Vale',
      'endereco':
          'Bairro Do Avillez - Rua Nova Da Trindade, 18. 1200-303 Lisboa',
      'recompensa': '1 Menu De Almoço / 1 Sobremesa + Café',
      'dataStatus': 'Concluiu Em 22/04/2025',
      'img': 'assets/images/vote_est_1.png',
    },
    // Cartão "aberto" opcional — sem itens em "aberto" para mostrar estado "Não há nada aqui" ao abrir
    // {
    //   'status': 'aberto',
    //   'progresso': '2 de 5',
    //   'nome': 'Café do Bairro',
    //   'endereco': 'Rua das Flores, 22. 1200-200 Lisboa',
    //   'recompensa': '1 Café + Pastel',
    //   'dataStatus': 'Válido até 30/06/2025',
    //   'img': 'assets/images/vote_est_2.png',
    // },
  ];

  List<Map<String, dynamic>> get _cartoesFiltrados =>
      _cartoes.where((c) => (c['status'] as String) == _filtro.value).toList();

  @override
  Widget build(BuildContext context) {
    final filtrados = _cartoesFiltrados;
    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD9D9D9),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Meus Cartões Fidelidade',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 20,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _FiltroPill(
                      label: 'aberto',
                      selected: _filtro == _FidelidadeFiltro.aberto,
                      onTap: () =>
                          setState(() => _filtro = _FidelidadeFiltro.aberto),
                    ),
                    const SizedBox(width: 8),
                    _FiltroPill(
                      label: 'expirado',
                      selected: _filtro == _FidelidadeFiltro.expirado,
                      onTap: () =>
                          setState(() => _filtro = _FidelidadeFiltro.expirado),
                    ),
                    const SizedBox(width: 8),
                    _FiltroPill(
                      label: 'concluído',
                      selected: _filtro == _FidelidadeFiltro.concluido,
                      onTap: () =>
                          setState(() => _filtro = _FidelidadeFiltro.concluido),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: filtrados.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset(
                              'assets/icons/ndporaqui.png',
                              width: 120,
                              height: 120,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.inbox_outlined,
                                size: 80,
                                color: Colors.grey[400],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Não há nada aqui',
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 8),
                        itemCount: filtrados.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, i) {
                          final c = filtrados[i];
                          final statusStr = c['status'] as String;
                          final statusEnum = statusStr == 'expirado'
                              ? _FidelidadeFiltro.expirado
                              : (statusStr == 'concluido'
                                  ? _FidelidadeFiltro.concluido
                                  : _FidelidadeFiltro.aberto);
                          return _CartaoFidelidadeCard(
                            img: c['img'] as String,
                            progresso: c['progresso'] as String,
                            nome: c['nome'] as String,
                            endereco: c['endereco'] as String,
                            recompensa: c['recompensa'] as String,
                            statusLabel: statusStr == 'expirado'
                                ? 'Expirado'
                                : (statusStr == 'concluido'
                                    ? 'Concluído'
                                    : 'Aberto'),
                            dataStatus: c['dataStatus'] as String,
                            status: statusEnum,
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FiltroPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FiltroPill({
    required this.label,
    required this.selected,
    required this.onTap,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFDE00) : const Color(0xFFF2F2F7),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? const Color(0xFFFFDE00) : const Color(0xFFD9D9D9),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.black : const Color(0xFF4C4C4C),
            fontWeight: FontWeight.w500,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}

class _CartaoFidelidadeCard extends StatelessWidget {
  final String img;
  final String progresso;
  final String nome;
  final String endereco;
  final String recompensa;
  final String statusLabel;
  final String dataStatus;
  final _FidelidadeFiltro status;

  const _CartaoFidelidadeCard({
    required this.img,
    required this.progresso,
    required this.nome,
    required this.endereco,
    required this.recompensa,
    required this.statusLabel,
    required this.dataStatus,
    required this.status,
    Key? key,
  }) : super(key: key);

  String get _statusIcon {
    switch (status) {
      case _FidelidadeFiltro.expirado:
        return 'assets/icons/timex.png';
      case _FidelidadeFiltro.concluido:
        return 'assets/icons/duplocheck.png';
      case _FidelidadeFiltro.aberto:
        return 'assets/icons/check.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                img,
                width: 72,
                height: 72,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$progresso • $nome',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: Color(0xFF4C4C4C),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    endereco,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF888888),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    recompensa,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF888888),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$statusLabel • $dataStatus',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF888888),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 28,
              height: 28,
              child: Image.asset(
                _statusIcon,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.info_outline,
                  size: 24,
                  color: Colors.grey[600],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SuporteBottomSheet extends StatefulWidget {
  const SuporteBottomSheet({Key? key}) : super(key: key);

  @override
  State<SuporteBottomSheet> createState() => _SuporteBottomSheetState();
}

class _SuporteBottomSheetState extends State<SuporteBottomSheet> {
  String departamento = 'Técnico';
  final _assuntoController = TextEditingController();
  final _mensagemController = TextEditingController();
  bool aceite = true;

  @override
  void dispose() {
    _assuntoController.dispose();
    _mensagemController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          ),
          padding: const EdgeInsets.all(24),
          child: ListView(
            controller: scrollController,
            children: [
              Center(
                child: SizedBox(
                  width: 60,
                  height: 5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0xFFE0E0E0),
                      borderRadius: BorderRadius.all(Radius.circular(4)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Suporte',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 20)),
              const SizedBox(height: 8),
              const Text(
                  'Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu.',
                  style: TextStyle(color: Color(0xFF444444), fontSize: 15)),
              const SizedBox(height: 16),
              const Divider(
                  height: 24, thickness: 0.7, color: Color(0xFFE0E0E0)),
              // Formulário
              const SizedBox(height: 8),
              const Text('Departamento',
                  style: TextStyle(fontSize: 13, color: Color(0xFF888888))),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                value: departamento,
                items: const [
                  DropdownMenuItem(value: 'Técnico', child: Text('Técnico')),
                  DropdownMenuItem(
                      value: 'Comercial', child: Text('Comercial')),
                  DropdownMenuItem(
                      value: 'Financeiro', child: Text('Financeiro')),
                ],
                onChanged: (v) => setState(() => departamento = v ?? 'Técnico'),
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Assunto *',
                  style: TextStyle(fontSize: 13, color: Color(0xFF888888))),
              const SizedBox(height: 4),
              TextFormField(
                controller: _assuntoController,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Mensagem *',
                  style: TextStyle(fontSize: 13, color: Color(0xFF888888))),
              const SizedBox(height: 4),
              TextFormField(
                controller: _mensagemController,
                maxLines: 5,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: aceite,
                    onChanged: (v) => setState(() => aceite = v ?? false),
                    activeColor: const Color(0xFFFFD600),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: RichText(
                      text: const TextSpan(
                        style:
                            TextStyle(color: Color(0xFF444444), fontSize: 13),
                        children: [
                          TextSpan(
                              text:
                                  'Lorem ipsum dolor sit amet, consectetur adipiscing elit. '),
                          TextSpan(
                            text: 'Gravida eget ultricies',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.underline),
                          ),
                          TextSpan(text: ' pharetra scelerisque duis cursus.'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD600),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    elevation: 0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Text(
                        'enviar',
                        style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          letterSpacing: 0.2,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward, color: Colors.black),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

class IndicarAmigosBottomSheet extends StatelessWidget {
  const IndicarAmigosBottomSheet({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    const codigo = 'FUY075';
    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.7,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          ),
          padding: const EdgeInsets.all(24),
          child: ListView(
            controller: scrollController,
            children: [
              Center(
                child: SizedBox(
                  width: 60,
                  height: 5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0xFFE0E0E0),
                      borderRadius: BorderRadius.all(Radius.circular(4)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Indicar Amigos',
                  style: TextStyle(fontWeight: FontWeight.w400, fontSize: 17)),
              const SizedBox(height: 12),
              const Divider(
                  height: 24, thickness: 0.7, color: Color(0xFFE0E0E0)),
              const Text('indique o passa por\naqui a um amigo',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 22, height: 1.1)),
              const SizedBox(height: 8),
              const Text(
                  'Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu.',
                  style: TextStyle(color: Color(0xFF444444), fontSize: 15)),
              const SizedBox(height: 16),
              const Divider(
                  height: 24, thickness: 0.7, color: Color(0xFFE0E0E0)),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  codigo,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 40,
                    letterSpacing: 2,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: SizedBox(
                  width: 220,
                  child: ElevatedButton(
                    onPressed: () {
                      Clipboard.setData(const ClipboardData(text: codigo));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Código copiado!')),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD600),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      elevation: 0,
                    ),
                    child: const Text(
                      'copiar código',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PerfilBottomSheet extends StatefulWidget {
  final List<Conquista> conquistas;
  final void Function(int)? onQuadroChanged;
  const _PerfilBottomSheet({
    Key? key,
    required this.conquistas,
    this.onQuadroChanged,
  }) : super(key: key);

  @override
  State<_PerfilBottomSheet> createState() => _PerfilBottomSheetState();
}

class _PerfilBottomSheetState extends State<_PerfilBottomSheet> {
  int quadroSelecionado = 0;
  final List<String> quadros = [
    'assets/images/fr-jap.png',
    'assets/images/fr-mac.png',
    'assets/images/fr-jap.png', // Exemplo de mais um quadro
  ];

  @override
  void initState() {
    super.initState();
    _loadQuadroSelecionado();
  }

  Future<void> _loadQuadroSelecionado() async {
    final index = await PreferencesService.getQuadroSelecionado();
    if (!mounted) return;
    final clamped = index.clamp(0, quadros.length - 1);
    setState(() => quadroSelecionado = clamped);
  }

  Future<void> _guardarQuadroSelecionado(int index) async {
    await PreferencesService.setQuadroSelecionado(index);
    if (mounted) {
      setState(() => quadroSelecionado = index);
      widget.onQuadroChanged?.call(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final double molduraSize = screenWidth * 0.44;
    final double avatarRadius = molduraSize * 0.22;

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.7,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.max,
            children: [
              // HEADER FIXO
              Padding(
                padding: const EdgeInsets.only(
                    top: 16, left: 24, right: 24, bottom: 0),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0E0E0),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'O Meu Quadro',
                        style: TextStyle(
                          fontSize: 20,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    // Divider e espaçamento extra
                    const Divider(
                      height: 24,
                      thickness: 0.7,
                      color: Color(0xFFE0E0E0),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
              // CONTEÚDO ROLÁVEL
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.only(
                      left: 24, right: 24, bottom: 16, top: 0),
                  children: [
                    const SizedBox(height: 4),
                    Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(100),
                            ),
                          ),
                          CircleAvatar(
                            radius: avatarRadius,
                            backgroundImage: const AssetImage('assets/images/profile_person1.jpg'),
                          ),
                          Image.asset(
                            quadros[quadroSelecionado],
                            width: molduraSize,
                            height: molduraSize,
                          ),
                          Positioned(
                            top: 16,
                            right: 10,
                            child: Container(
                              decoration: const BoxDecoration(
                                color: Color(0xFFFFEB3B),
                                shape: BoxShape.circle,
                              ),
                              padding: const EdgeInsets.all(4),
                              child: const Icon(Icons.check,
                                  size: 20, color: Colors.black),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(
                      height: 12,
                      thickness: 0.7,
                      color: Color(0xFFE0E0E0),
                    ),
                    const Text(
                      'Quadros',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF333333),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Lista horizontal de quadros
                    SizedBox(
                      height: screenWidth * 0.42,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.zero,
                        itemCount: quadros.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 20),
                        itemBuilder: (context, i) {
                          final selecionado = quadroSelecionado == i;
                          return GestureDetector(
                            onTap: () {
                              _guardarQuadroSelecionado(i);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: selecionado
                                    ? Border.all(
                                        color: Color(0xFFFFD600), width: 3)
                                    : null,
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: selecionado
                                    ? [
                                        BoxShadow(
                                          color: Color(0xFFFFD600)
                                              .withOpacity(0.2),
                                          blurRadius: 8,
                                          offset: Offset(0, 2),
                                        ),
                                      ]
                                    : [],
                              ),
                              child: Image.asset(
                                quadros[i],
                                width: screenWidth * 0.34,
                                height: screenWidth * 0.34,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Divider(
                      height: 12,
                      thickness: 0.7,
                      color: Color(0xFFE0E0E0),
                    ),
                    const SizedBox(height: 4),
                    const SizedBox(height: 5),
                    // Card de conquista
                    if (widget.conquistas.isNotEmpty)
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 0),
                        itemCount: widget.conquistas.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, i) {
                          final conquista = widget.conquistas[i];
                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: Color(0xFF6A7278), width: 1),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.asset(
                                        conquista.imagem,
                                        width: 64,
                                        height: 64,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Conquista ${conquista.nome}!',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 16,
                                              color: Colors.black,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${conquista.descricao} (20/20)',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w400,
                                              fontSize: 14,
                                              color: Color(0xFF1F252C),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton(
                                    onPressed: null,
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(
                                          color: Color(0xFF6A7278), width: 1),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      textStyle: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                        fontSize: 16,
                                      ),
                                    ),
                                    child: const Text('já concluiu',
                                        style: TextStyle(color: Colors.black)),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TitulosBottomSheet extends StatefulWidget {
  const _TitulosBottomSheet({
    Key? key,
    required this.preferencesService,
  }) : super(key: key);

  final PreferencesService preferencesService;

  @override
  State<_TitulosBottomSheet> createState() => _TitulosBottomSheetState();
}

class _TitulosBottomSheetState extends State<_TitulosBottomSheet> {
  int selectedIndex = 2;

  final List<Map<String, Object>> titulos = const [
    {'nome': 'Sabe o que quer', 'locked': true},
    {'nome': 'Gourmet Aventureiro', 'locked': false},
    {'nome': 'Caçador de Recompensas', 'locked': false},
    {'nome': 'Crítico Gastronômico', 'locked': true},
    {'nome': 'Guardião dos Sabores', 'locked': true},
    {'nome': 'Degustador Iniciante', 'locked': true},
    {'nome': 'Connoisseur Urbano', 'locked': true},
  ];

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadSelectedTitle();
  }

  Future<void> _loadSelectedTitle() async {
    await widget.preferencesService.init();
    final savedTitle = await widget.preferencesService.getUserLevelLabelOrFromJwt();
    if (!mounted || savedTitle == null || savedTitle.trim().isEmpty) return;

    final normalized = savedTitle.trim().toLowerCase();
    final index = titulos.indexWhere(
      (item) => (item['nome'] as String).trim().toLowerCase() == normalized,
    );
    if (index == -1) return;

    setState(() {
      selectedIndex = index;
    });
  }

  bool _isLocked(int index) => titulos[index]['locked'] as bool;

  String _statusFor(int index) {
    if (_isLocked(index)) return 'locked';
    if (index == selectedIndex) return 'selected';
    return 'available';
  }

  Future<void> _selectTitle(int index) async {
    if (_isLocked(index) || _saving) return;

    final title = titulos[index]['nome'] as String;
    setState(() {
      _saving = true;
      selectedIndex = index;
    });

    await widget.preferencesService.setUserLevelLabel(title);
    if (!mounted) return;
    Navigator.of(context).pop(title);
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 1,
      maxChildSize: 1,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              mainAxisSize: MainAxisSize.max,
              children: [
                Padding(
                  padding: const EdgeInsets.only(
                    top: 16,
                    left: 0,
                    right: 0,
                    bottom: 0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: SizedBox(
                          width: 40,
                          height: 5,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0E0E0),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'O Meu Título',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F8F8),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                titulos[selectedIndex]['nome'] as String,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            Container(
                              decoration: const BoxDecoration(
                                color: Color(0xFFFFEB3B),
                                shape: BoxShape.circle,
                              ),
                              padding: const EdgeInsets.all(4),
                              child: const Icon(
                                Icons.check,
                                size: 20,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Center(
                        child: Text(
                          'Toque num título desbloqueado para aplicar.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF888888),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Divider(
                        height: 24,
                        thickness: 0.7,
                        color: Color(0xFFE0E0E0),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.only(left: 0, right: 0, bottom: 32),
                    children: [
                      ...titulos.asMap().entries.map((entry) {
                        final i = entry.key;
                        final titulo = entry.value['nome'] as String;
                        final status = _statusFor(i);

                        Widget trailing;
                        if (status == 'selected') {
                          trailing = Container(
                            decoration: const BoxDecoration(
                              color: Color(0xFFFFEB3B),
                              shape: BoxShape.circle,
                            ),
                            padding: const EdgeInsets.all(4),
                            child: const Icon(
                              Icons.check,
                              size: 20,
                              color: Colors.black,
                            ),
                          );
                        } else if (status == 'locked') {
                          trailing = Container(
                            width: 24,
                            height: 24,
                            decoration: const BoxDecoration(
                              color: Color(0xFFE0E0E0),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.lock,
                              color: Colors.black,
                              size: 14,
                            ),
                          );
                        } else {
                          trailing = Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: const Color(0xFFCCCCCC),
                                width: 2,
                              ),
                              shape: BoxShape.circle,
                            ),
                          );
                        }

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: status == 'selected'
                                ? const Color(0xFFF8F8F8)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: status == 'selected'
                                  ? const Color(0xFFFFEB3B)
                                  : const Color(0xFFE0E0E0),
                              width: 1,
                            ),
                          ),
                          child: ListTile(
                            title: Text(
                              titulo,
                              style: TextStyle(
                                fontWeight: FontWeight.w400,
                                fontSize: 15,
                                color: status == 'locked'
                                    ? const Color(0xFF888888)
                                    : (status == 'selected'
                                        ? Colors.black
                                        : const Color(0xFF222222)),
                              ),
                            ),
                            trailing: trailing,
                            enabled: status != 'locked' && !_saving,
                            onTap: status != 'locked'
                                ? () => _selectTitle(i)
                                : null,
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 0,
                            ),
                            minLeadingWidth: 0,
                            horizontalTitleGap: 8,
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SubirNivelBottomSheet extends StatefulWidget {
  const _SubirNivelBottomSheet({
    Key? key,
    required this.preferencesService,
    required this.parentContext,
  }) : super(key: key);

  final PreferencesService preferencesService;
  final BuildContext parentContext;

  @override
  State<_SubirNivelBottomSheet> createState() => _SubirNivelBottomSheetState();
}

class _SubirNivelBottomSheetState extends State<_SubirNivelBottomSheet> {
  List<PercursoElemento> _elementos = [];
  List<int> _concluidosIds = [];
  bool _loadingConcluidos = true;

  @override
  void initState() {
    super.initState();
    _carregarConcluidos();
  }

  Future<void> _carregarConcluidos() async {
    await widget.preferencesService.init();
    final xp = XpService(widget.preferencesService);
    final elementos = await xp.getPercursoSemanalElementos();
    final concluidosIds = await xp.getConcluidosEstaSemana();
    if (!mounted) return;
    setState(() {
      _elementos = elementos.isNotEmpty ? elementos : XpReferenciaTipo.percursoSemanalDefault;
      _concluidosIds = concluidosIds;
      _loadingConcluidos = false;
    });
  }

  void _abrirDepoisDeFechar(VoidCallback action) {
    Navigator.of(context).pop();
    WidgetsBinding.instance.addPostFrameCallback((_) => action());
  }

  void _handleSeloTap(PercursoElemento element) {
    _abrirDepoisDeFechar(() {
      switch (element.id) {
        case XpReferenciaTipo.registrarEstabelecimentos:
          Navigator.of(widget.parentContext).push(
            MaterialPageRoute(
              builder: (_) => const ColaboradorIndicacaoPage(),
            ),
          );
          break;
        case XpReferenciaTipo.votarEstabelecimentos:
          Navigator.of(widget.parentContext).push(
            MaterialPageRoute(
              builder: (_) => VotarEstabelecimentosPage(
                preferencesService: widget.preferencesService,
              ),
            ),
          );
          break;
        case XpReferenciaTipo.avaliarEstabelecimento:
          ScaffoldMessenger.of(widget.parentContext).showSnackBar(
            const SnackBar(
              content: Text('Funcionalidade de avaliações em breve.'),
              duration: Duration(seconds: 3),
            ),
          );
          break;
        case XpReferenciaTipo.checkinEstabelecimento:
          showModalBottomSheet(
            context: widget.parentContext,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => CheckinBottomSheet(
              preferencesService: widget.preferencesService,
            ),
          );
          break;
        default:
          break;
      }
    });
  }

  double get progress => _elementos.isEmpty
      ? 0.0
      : _concluidosIds.length / _elementos.length;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.7,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.max,
            children: [
              // HEADER FIXO
              Padding(
                padding: const EdgeInsets.only(
                    top: 16, left: 16, right: 16, bottom: 0),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Color(0xFFE0E0E0),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'o seu percurso ',
                            style: TextStyle(
                                fontWeight: FontWeight.w400, fontSize: 22),
                          ),
                          TextSpan(
                            text: 'semanal',
                            style: TextStyle(
                                fontWeight: FontWeight.w300, fontSize: 22),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Acumule experiência para subir de nível\ne conquistar os melhores descontos!',
                      style: TextStyle(fontSize: 15, color: Color(0xFF444444)),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    _PercursoProgressBar(
                      progress: progress,
                      totalPontos: _elementos.isEmpty
                          ? 250
                          : _elementos.fold<int>(0, (s, e) => s + e.pontos),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
              // CONTEÚDO ROLÁVEL (elementos dinâmicos do percurso semanal)
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding:
                      const EdgeInsets.only(left: 16, right: 16, bottom: 32),
                  children: [
                    for (int i = 0; i < _elementos.length; i++) ...[
                      GestureDetector(
                        onTap: _loadingConcluidos
                            ? null
                            : () => _handleSeloTap(_elementos[i]),
                        child: _SeloWidget(
                          img: _elementos[i].assetImg,
                          label: _elementos[i].label,
                          xp: _elementos[i].xpLabel,
                          concluido: _concluidosIds.contains(_elementos[i].id),
                        ),
                      ),
                      if (i < _elementos.length - 1)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: SizedBox(
                            height: 32,
                            child: Center(
                              child: SizedBox(
                                width: 2,
                                height: 32,
                                child: CustomPaint(
                                  painter: _DottedLinePainter(),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PercursoProgressBar extends StatelessWidget {
  final double progress; // 0.0 a 1.0
  /// Total de XP do percurso (soma dos pontos dos elementos); usado para marcos dinâmicos.
  final int totalPontos;

  const _PercursoProgressBar({
    required this.progress,
    this.totalPontos = 250,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final step = totalPontos >= 250 ? 50 : (totalPontos / 5).round().clamp(10, 999);
    final labels = <String>[];
    for (var x = step; x <= totalPontos; x += step) {
      labels.add('$x XP');
    }
    if (labels.isEmpty) labels.add('$totalPontos XP');

    return Column(
      children: [
        Stack(
          children: [
            Container(
              height: 12,
              decoration: BoxDecoration(
                color: const Color(0xFFF2F2F2),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            FractionallySizedBox(
              widthFactor: progress,
              child: Container(
                height: 12,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEB3B),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final label in labels)
              Text(label,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF888888))),
          ],
        ),
      ],
    );
  }
}

class _SeloWidget extends StatelessWidget {
  final String img;
  final String label;
  final String xp;
  final bool concluido;
  const _SeloWidget(
      {required this.img,
      required this.label,
      required this.xp,
      this.concluido = false,
      Key? key})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: const Color(0xFFF8F8F8),
              ),
              padding: const EdgeInsets.all(8),
              child: Image.asset(img, width: 90, height: 90, fit: BoxFit.cover),
            ),
            if (concluido)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(2),
                  child: Image.asset(
                    'assets/icons/check.png',
                    width: 22,
                    height: 22,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
              fontWeight: FontWeight.w400, fontSize: 16, height: 1.1),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          xp,
          style: const TextStyle(fontSize: 14, color: Color(0xFF888888)),
        ),
      ],
    );
  }
}

class _DottedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const dashWidth = 2.0;
    const dashSpace = 4.0;
    double startY = 0;
    final paint = Paint()
      ..color = const Color(0xFF888888)
      ..strokeWidth = 2;
    while (startY < size.height) {
      canvas.drawLine(Offset(size.width / 2, startY),
          Offset(size.width / 2, startY + dashWidth), paint);
      startY += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RegistarEstabelecimentoBottomSheet extends StatefulWidget {
  const _RegistarEstabelecimentoBottomSheet({
    Key? key,
    required this.preferencesService,
  }) : super(key: key);
  final PreferencesService preferencesService;

  @override
  State<_RegistarEstabelecimentoBottomSheet> createState() =>
      _RegistarEstabelecimentoBottomSheetState();
}

class _RegistarEstabelecimentoBottomSheetState
    extends State<_RegistarEstabelecimentoBottomSheet> {
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  int? _bilhetesAtivos;

  @override
  void initState() {
    super.initState();
    _loadBilhetesAtivos();
  }

  Future<void> _loadBilhetesAtivos() async {
    await widget.preferencesService.init();
    final ativos = await XpService(widget.preferencesService).getAtivosAtuais();
    if (!mounted) return;
    setState(() => _bilhetesAtivos = ativos);
  }

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: MediaQuery.of(context).viewInsets,
      child: DraggableScrollableSheet(
        controller: _sheetController,
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.95 -
                  keyboardHeight,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: SingleChildScrollView(
              controller: scrollController,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Colaborar',
                      style:
                          TextStyle(fontWeight: FontWeight.w500, fontSize: 20)),
                  const SizedBox(height: 12),
                  const Divider(
                      height: 24, thickness: 0.7, color: Color(0xFFE0E0E0)),
                  const SizedBox(height: 8),
                  const Text(
                    'indique um dos seus estabelecimentos favoritos',
                    style: TextStyle(
                        fontWeight: FontWeight.w500, fontSize: 28),
                  ),
                  const SizedBox(height: 16),
                  if (deveMostrarAvisoConsumoTickets(_bilhetesAtivos)) ...[
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF9C4),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding:
                          const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          Image.asset('assets/images/ticket.png',
                              width: 28, height: 28),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Cada indicação consome 10 Tickets',
                              style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 15,
                                  color: Color(0xFFB88600)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  IndicacaoFormContent(
                    etapa: 1,
                    hintMorada: 'Rua Nova da Trindade, 18, Lisboa',
                    scrollController: null,
                    preferencesService: widget.preferencesService,
                    onSugestoesChanged: (hasSugestoes) {
                      if (hasSugestoes) {
                        _sheetController.animateTo(
                          0.85,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOutCubic,
                        );
                      } else {
                        _sheetController.animateTo(
                          0.6,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOutCubic,
                        );
                      }
                    },
                    onCardsConfirmacaoChanged: (hasCards) {
                      if (hasCards) {
                        _sheetController.animateTo(
                          0.9,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                        );
                      } else {
                        _sheetController.animateTo(
                          0.6,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOutCubic,
                        );
                      }
                    },
                    onNovidadeChanged: (hasNovidade) {
                      if (hasNovidade) {
                        _sheetController.animateTo(
                          0.9,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                        );
                      } else {
                        _sheetController.animateTo(
                          0.6,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOutCubic,
                        );
                      }
                    },
                    onSuccess: (estabelecimento) {
                      Navigator.of(context).pop();
                      final nome =
                          estabelecimento['nome']?.toString() ?? '';
                      final morada =
                          estabelecimento['morada']?.toString() ?? '';
                      final img = estabelecimento['foto_principal']
                              ?.toString() ??
                          '';
                      Future.delayed(const Duration(milliseconds: 200), () {
                        if (context.mounted) {
                          final id = EstabelecimentosService.extrairEstabelecimentoId(
                              estabelecimento);
                          final map = <String, String>{
                            'img': img,
                            'nome': nome,
                            'endereco': morada,
                          };
                          if (id != null) map['id'] = id.toString();
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (ctx) => VotacaoSucessoBottomSheet(
                              estabelecimentos: [map],
                              preferencesService: widget.preferencesService,
                            ),
                          );
                        }
                      });
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SugestaoEstabelecimentoCard extends StatelessWidget {
  final Map<String, dynamic> est;
  final VoidCallback? onNaoEhEste;
  final void Function(Map<String, dynamic>)? onConfirmar;
  final PreferencesService? preferencesService;

  const _SugestaoEstabelecimentoCard(this.est,
      {Key? key, this.onNaoEhEste, this.onConfirmar, this.preferencesService})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      margin: const EdgeInsets.only(right: 16, bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFB0B0B0), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  est['img'],
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      est['nome'],
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                    Text(
                      est['endereco'],
                      style: const TextStyle(
                        fontWeight: FontWeight.w400,
                        fontSize: 13,
                        color: Color(0xFF444444),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                est['nota'].toString(),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(width: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (i) {
                  final filled = i < (est['nota'] as double).round();
                  return Icon(
                    filled ? Icons.star : Icons.star_border,
                    color: const Color(0xFFFFD600),
                    size: 18,
                  );
                }),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  '${est['reviews'].toString().replaceAllMapped(RegExp(r"(\\d{1,3})(?=(\\d{3})+(?!\\d))"), (m) => "\u0000            ")} Reviews',
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF888888)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    Navigator.of(context).pop();
                    await Future.delayed(const Duration(milliseconds: 200));
                    if (onConfirmar != null) {
                      onConfirmar!(est);
                    } else {
                      final id = EstabelecimentosService.extrairEstabelecimentoId(est);
                      final map = <String, String>{
                        'img': est['img']?.toString() ?? '',
                        'nome': est['nome']?.toString() ?? '',
                        'endereco': est['endereco']?.toString() ?? '',
                      };
                      if (id != null) map['id'] = id.toString();
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (context) => VotacaoSucessoBottomSheet(
                          estabelecimentos: [map],
                          preferencesService: preferencesService,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    side:
                        const BorderSide(color: Color(0xFF222222), width: 1.2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: const Text('confirmar',
                      style: TextStyle(color: Colors.black)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onNaoEhEste,
                  style: OutlinedButton.styleFrom(
                    side:
                        const BorderSide(color: Color(0xFFB0B0B0), width: 1.2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: const Text('não é este',
                      style: TextStyle(color: Color(0xFF444444))),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Bottom sheet de sucesso de votação (migrado de votar_estabelecimentos_page.dart)
class VotacaoSucessoBottomSheet extends StatelessWidget {
  final List<Map<String, String>> estabelecimentos;
  final PreferencesService? preferencesService;

  const VotacaoSucessoBottomSheet({
    required this.estabelecimentos,
    this.preferencesService,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.4,
      maxChildSize: 0.8,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: SingleChildScrollView(
            controller: scrollController,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    margin: EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0E0E0),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const Text('Votação',
                    style:
                        TextStyle(fontWeight: FontWeight.w500, fontSize: 20)),
                const SizedBox(height: 16),
                const Divider(
                    height: 24, thickness: 0.7, color: Color(0xFFE0E0E0)),
                const SizedBox(height: 8),
                const Center(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'que gosto\n',
                          style: TextStyle(
                              fontWeight: FontWeight.w400,
                              fontSize: 38,
                              color: Colors.black),
                        ),
                        TextSpan(
                          text: 'excelente!',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 38,
                              color: Colors.black),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 8),
                const Center(
                  child: Text(
                    'Duis aute irure dolor in reprehenderit in\nvoluptate velit esse cillum dolore eu.',
                    style: TextStyle(fontSize: 15, color: Color(0xFF444444)),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 18),
                ...estabelecimentos
                    .map((est) => EstabelecimentoVotadoCard(
                          est: est,
                          preferencesService: preferencesService,
                        ))
                    .toList(),
              ],
            ),
          ),
        );
      },
    );
  }
}

class EstabelecimentoVotadoCard extends StatefulWidget {
  final Map<String, String> est;
  final PreferencesService? preferencesService;

  const EstabelecimentoVotadoCard({
    required this.est,
    this.preferencesService,
    Key? key,
  }) : super(key: key);

  @override
  State<EstabelecimentoVotadoCard> createState() =>
      _EstabelecimentoVotadoCardState();
}

class _EstabelecimentoVotadoCardState extends State<EstabelecimentoVotadoCard> {
  bool curtido = false;

  int? get _estabelecimentoId {
    final idStr = widget.est['id'];
    if (idStr == null) return null;
    return int.tryParse(idStr.toString());
  }

  Future<void> _onJoinhaTap() async {
    final id = _estabelecimentoId;
    final prefs = widget.preferencesService;
    if (id == null || prefs == null) {
      setState(() => curtido = !curtido);
      return;
    }
    final service = EstabelecimentosService(prefs);
    final acao = curtido ? 'remover' : 'favoritar';
    final res = await service.favoritar(estabelecimentoId: id, acao: acao);
    if (!mounted) return;
    if (res != null) {
      setState(() => curtido = !curtido);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            curtido
                ? 'Erro ao remover dos favoritos.'
                : 'Erro ao adicionar aos favoritos.',
          ),
          backgroundColor: Colors.red[700],
        ),
      );
    }
  }

  static bool _isNetworkUrl(String path) {
    final p = path.trim().toLowerCase();
    return p.startsWith('http://') || p.startsWith('https://');
  }

  Widget _buildImagemEstabelecimento(BuildContext context, String img) {
    const placeholder = ColoredBox(
      color: Color(0xFFE0E0E0),
      child: Center(
        child: Icon(Icons.store, color: Colors.grey, size: 28),
      ),
    );
    if (_isNetworkUrl(img)) {
      return Image.network(
        img,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }
    if (img.startsWith('assets/')) {
      return Image.asset(
        img,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }
    return placeholder;
  }

  @override
  Widget build(BuildContext context) {
    final temImagem = (widget.est['img'] ?? '').isNotEmpty;
    final endereco = widget.est['endereco'] ?? 'Rua Do Poço Novo 180, 2750-079 Cascais, Portugal';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF222222), width: 1.5),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 54,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: temImagem
                    ? _buildImagemEstabelecimento(context, widget.est['img']!)
                    : _buildImagemEstabelecimento(context, ''),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.est['nome'] ?? '',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: Colors.black,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    endereco,
                    style: const TextStyle(
                      fontWeight: FontWeight.w400,
                      fontSize: 13,
                      color: Color(0xFF444444),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _onJoinhaTap,
              child: Icon(
                curtido ? Icons.thumb_up : Icons.thumb_up_outlined,
                color: curtido ? const Color(0xFFFFD600) : const Color(0xFF444444),
                size: 22,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Página de avaliação completa
class AvaliacaoPage extends StatefulWidget {
  final Map<String, String> reserva;
  const AvaliacaoPage({Key? key, required this.reserva}) : super(key: key);

  @override
  State<AvaliacaoPage> createState() => _AvaliacaoPageState();
}

class _AvaliacaoPageState extends State<AvaliacaoPage> {
  final TextEditingController _feedbackController = TextEditingController();
  bool _aceite = true;

  // Avaliações para cada categoria - exatamente como na imagem
  Map<String, double> _avaliacoes = {
    'Variedade': 1.0,
    'Limpeza': 2.0,
    'Preço': 3.0,
    'Localização': 4.0,
  };

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header - ajustado para ficar exato
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Row(
                      children: [
                        const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                        const SizedBox(width: 4),
                        const Text(
                          'Voltar',
                          style: TextStyle(
                            fontWeight: FontWeight.w400,
                            fontSize: 16,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        '${widget.reserva['nome']} • Avaliação',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 17,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 60), // Para centralizar o título
                ],
              ),
            ),

            // Conteúdo principal
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),

                    // Card do estabelecimento - ajustado para ficar exato
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.black, width: 1),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              'assets/images/vote_est_1.png',
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.reserva['nome'] ?? '',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 17,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  widget.reserva['data'] ?? '',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF444444),
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.reserva['pessoa'] ?? '',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF666666),
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Seção de avaliação - ajustado para ficar exato
                    const Text(
                      'Como avalia a sua experiência?',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 17,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Categorias de avaliação - ajustadas para ficar exatas
                    ..._avaliacoes.entries
                        .map((entry) => _CategoriaAvaliacao(
                              categoria: entry.key,
                              nota: entry.value,
                              onChanged: (novaNota) {
                                setState(() {
                                  _avaliacoes[entry.key] = novaNota;
                                });
                              },
                            ))
                        .toList(),

                    const SizedBox(height: 28),

                    // Área de feedback - ajustada para ficar exata
                    RichText(
                      text: const TextSpan(
                        children: [
                          TextSpan(
                            text: 'Compartilhe mais detalhes ',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                              color: Colors.black,
                            ),
                          ),
                          TextSpan(
                            text: '*',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: const Color(0xFFE0E0E0), width: 1),
                      ),
                      child: TextField(
                        controller: _feedbackController,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText:
                              'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Gravida eget ultricies pharetra scelerisque duis cursus.',
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.all(16),
                          hintStyle: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF888888),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Upload de imagens - ajustado para ficar exato
                    Row(
                      children: [
                        // Imagem 1
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: const Color(0xFFE0E0E0), width: 1),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              'assets/images/vote_est_2.png',
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Imagem 2
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: const Color(0xFFE0E0E0), width: 1),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              'assets/images/vote_est_3.png',
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Botão adicionar imagem - ajustado para ficar exato
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: const Color(0xFFCCCCCC),
                                width: 1,
                                style: BorderStyle.solid),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.add,
                              size: 28,
                              color: Color(0xFF666666),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Checkbox - ajustado para ficar exato
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: _aceite,
                          onChanged: (value) =>
                              setState(() => _aceite = value ?? false),
                          activeColor: const Color(0xFFFFD600),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: RichText(
                            text: const TextSpan(
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.black,
                                height: 1.4,
                              ),
                              children: [
                                TextSpan(
                                    text:
                                        'Lorem ipsum dolor sit amet, consectetur adipiscing elit. '),
                                TextSpan(
                                  text: 'Gravida eget ultricies',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                                TextSpan(
                                    text: ' pharetra scelerisque duis cursus.'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 40),

                    // Botão confirmar - agora dentro do scroll
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          // Ação de confirmar avaliação
                          Navigator.of(context).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD600),
                          foregroundColor: Colors.black,
                          elevation: 2,
                          shadowColor: Colors.black.withOpacity(0.1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'confirmar',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward, size: 20),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Widget para categoria de avaliação - ajustado para ficar exato
class _CategoriaAvaliacao extends StatelessWidget {
  final String categoria;
  final double nota;
  final Function(double) onChanged;

  const _CategoriaAvaliacao({
    required this.categoria,
    required this.nota,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          // Nome da categoria - ajustado para ficar exato
          SizedBox(
            width: 85,
            child: Text(
              categoria,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),

          // Estrelas - ajustadas para ficar exatas
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(5, (i) {
              return GestureDetector(
                onTap: () => onChanged(i + 1.0),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Icon(
                    i < nota.floor()
                        ? Icons.star
                        : (i >= nota.floor() && i < nota
                            ? Icons.star_half
                            : Icons.star_border),
                    color: const Color(0xFFFFD600),
                    size: 18,
                  ),
                ),
              );
            }),
          ),

          const SizedBox(width: 16),

          // Barra de progresso - ajustada para ficar exata
          Expanded(
            child: Stack(
              children: [
                Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F0F0),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: nota / 5.0,
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCCCCCC),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          // Nota numérica - ajustada para ficar exata
          SizedBox(
            width: 25,
            child: Text(
              nota.toStringAsFixed(1),
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF666666),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
