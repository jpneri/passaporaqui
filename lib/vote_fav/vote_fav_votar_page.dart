import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/api/xp_referencia_tipo.dart';
import 'package:carris_passageiro/api/xp_service.dart';
import 'package:carris_passageiro/api/xp_ticket.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/services/tickets_balance_notifier.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:carris_passageiro/widgets/animated_notification_card.dart';
import 'package:carris_passageiro/vote_fav/vote_fav_xp_page.dart';

double _rw(BuildContext context, double value) =>
    value * (MediaQuery.of(context).size.width / 390);
double _rh(BuildContext context, double value) =>
    value * (MediaQuery.of(context).size.height / 844);

class _NoScrollBehavior extends ScrollBehavior {
  @override
  Widget buildOverscrollIndicator(
      BuildContext context, Widget child, ScrollableDetails details) {
    return child;
  }

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const NeverScrollableScrollPhysics();
}

class VoteFavVotarPage extends StatefulWidget {
  final int etapa;
  final List<List<Map<String, dynamic>>> grupos;
  final List<Map<String, dynamic>> selecionados;
  final PreferencesService preferencesService;

  const VoteFavVotarPage({
    Key? key,
    required this.etapa,
    required this.grupos,
    required this.selecionados,
    required this.preferencesService,
  }) : super(key: key);

  @override
  State<VoteFavVotarPage> createState() => _VoteFavVotarPageState();
}

class _VoteFavVotarPageState extends State<VoteFavVotarPage> {
  int? _selectedIndex;
  bool _isFavoritando = false;

  List<Map<String, dynamic>> get _estabelecimentos {
    if (widget.grupos.isEmpty || widget.etapa < 1 || widget.etapa > widget.grupos.length) {
      return [];
    }
    return widget.grupos[widget.etapa - 1];
  }

  Widget _buildImagem(BuildContext context, Map<String, dynamic> est) {
    final foto = est['foto']?.toString() ?? '';
    final Widget placeholder = Container(
      color: Colors.grey[300],
      child: Icon(Icons.store, color: Colors.grey[600], size: 32),
    );
    if (foto.isNotEmpty && foto.startsWith('http')) {
      return Image.network(
        foto,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }
    if (foto.isNotEmpty && foto.startsWith('assets/')) {
      return Image.asset(foto, width: double.infinity, fit: BoxFit.cover);
    }
    return placeholder;
  }

  Future<void> _proximo() async {
    if (_selectedIndex == null || _isFavoritando) return;
    final escolhido = Map<String, dynamic>.from(_estabelecimentos[_selectedIndex!]);
    final novosSelecionados = [...widget.selecionados, escolhido];

    if (widget.etapa < 3) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => VoteFavVotarPage(
            etapa: widget.etapa + 1,
            grupos: widget.grupos,
            selecionados: novosSelecionados,
            preferencesService: widget.preferencesService,
          ),
        ),
      );
    } else {
      setState(() => _isFavoritando = true);
      try {
        await _favoritarSelecionados(novosSelecionados);
      } finally {
        if (mounted) setState(() => _isFavoritando = false);
      }
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => _VoteFavSucessoPage(
            selecionados: novosSelecionados,
            preferencesService: widget.preferencesService,
          ),
        ),
      );
    }
  }

  Future<void> _favoritarSelecionados(List<Map<String, dynamic>> selecionados) async {
    final service = EstabelecimentosService(widget.preferencesService);
    for (final est in selecionados) {
      final id = EstabelecimentosService.extrairEstabelecimentoId(est);
      if (id != null) {
        final res = await service.favoritar(
            estabelecimentoId: id, acao: 'favoritar');
        if (kDebugMode) {
          debugPrint(
              '[VoteFav] Favoritar id=$id (${est['titulo'] ?? est['nome']}): ${res != null ? "OK" : "FALHOU"}');
        }
      } else if (kDebugMode) {
        debugPrint(
            '[VoteFav] Estabelecimento sem id: ${est['titulo'] ?? est['nome']} | keys: ${est.keys.toList()}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rw = _rw(context, 1);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: _rw(context, 16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: _rh(context, 24)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'ESCOLHA APENAS UM',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w400,
                      fontSize: 12 * rw,
                      color: Colors.black,
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${widget.etapa}',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w800,
                          fontSize: 32 * rw,
                          color: Colors.black,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(
                            bottom: _rh(context, 4), left: _rw(context, 2)),
                        child: Text(
                          '/3',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w500,
                            fontSize: 18 * rw,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              SizedBox(height: _rh(context, 8)),
              SizedBox(height: _rh(context, 12)),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GridView.builder(
                            itemCount: _estabelecimentos.length,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: EdgeInsets.only(
                                bottom: _rh(context, 4), top: 0),
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: _rh(context, 6),
                              crossAxisSpacing: _rw(context, 12),
                              childAspectRatio: 0.87,
                            ),
                      itemBuilder: (context, index) {
                        final est = _estabelecimentos[index];
                        final selecionado = _selectedIndex == index;
                        final titulo = est['titulo'] ?? est['nome'] ?? '';
                        final endereco = est['endereco'] ?? '';
                        return Padding(
                          padding: EdgeInsets.all(_rw(context, 6)),
                          child: GestureDetector(
                            onTap: () {
                              TapFeedback.tap();
                              setState(() {
                                _selectedIndex = index;
                              });
                            },
                            child: Container(
                              decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(_rw(context, 8)),
                              border: selecionado
                                  ? Border.all(
                                      color: const Color(0xFFFFD600), width: 3)
                                  : Border.all(
                                      color: const Color(0xFFE0E0E0), width: 1),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.only(
                                    topLeft: Radius.circular(_rw(context, 8)),
                                    topRight: Radius.circular(_rw(context, 8)),
                                  ),
                                  child: AspectRatio(
                                    aspectRatio: 1.5,
                                    child: _buildImagem(context, est),
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: _rw(context, 8),
                                      vertical: _rh(context, 6)),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        titulo,
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontWeight: FontWeight.w500,
                                          fontSize: 14.5 * rw,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        endereco,
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontWeight: FontWeight.w400,
                                          fontSize: 11 * rw,
                                          color: const Color.fromARGB(255, 0, 0, 0),
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        );
                      },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: _rh(context, 16)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: _rw(context, 60)),
                child: SizedBox(
                  height: _rh(context, 48),
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _selectedIndex != null && !_isFavoritando
                      ? () {
                          TapFeedback.tap();
                          _proximo();
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _selectedIndex != null && !_isFavoritando
                        ? const Color(0xFFFFD600)
                        : Colors.transparent,
                    disabledBackgroundColor: Colors.transparent,
                    disabledForegroundColor: const Color(0xFF6A7278),
                    foregroundColor: _selectedIndex != null && !_isFavoritando
                        ? Colors.black
                        : const Color(0xFF6A7278),
                    side: _selectedIndex != null && !_isFavoritando
                        ? BorderSide.none
                        : const BorderSide(color: Color(0xFF6A7278)),
                    elevation: _selectedIndex != null && !_isFavoritando ? null : 0,
                    shadowColor: _selectedIndex != null && !_isFavoritando ? null : Colors.transparent,
                    padding: EdgeInsets.symmetric(vertical: _rh(context, 16)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(_rw(context, 16)),
                    ),
                    textStyle: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500,
                      fontSize: 13 * rw,
                    ),
                  ),
                  child: _isFavoritando
                      ? SizedBox(
                          width: _rw(context, 24),
                          height: _rw(context, 24),
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('próximo'),
                            if (_selectedIndex != null) ...[
                              SizedBox(width: _rw(context, 8)),
                              Icon(Icons.chevron_right_rounded, size: _rw(context, 20)),
                            ],
                          ],
                        ),
                ),
              ),
            ),
            SizedBox(height: _rh(context, 10)),
            ],
          ),
        ),
      ),
    );
  }
}

class _VoteFavSucessoPage extends StatefulWidget {
  final List<Map<String, dynamic>> selecionados;
  final PreferencesService preferencesService;

  const _VoteFavSucessoPage({
    Key? key,
    required this.selecionados,
    required this.preferencesService,
  }) : super(key: key);

  @override
  State<_VoteFavSucessoPage> createState() => _VoteFavSucessoPageState();
}

class _VoteFavSucessoPageState extends State<_VoteFavSucessoPage> {
  bool _concluindo = false;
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

  Future<void> _onConcluirVotacao(BuildContext context) async {
    if (_concluindo) return;
    setState(() => _concluindo = true);
    TapFeedback.tap();

    final xp = XpService(widget.preferencesService);
    final consumo = await xp.verificarEConsumirBilhetes(
      kXpTicketsCustoVotarEstabelecimentos,
    );

    if (!mounted) return;

    if (!consumo.ok) {
      setState(() => _concluindo = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(consumo.mensagem ?? 'Operação cancelada.')),
      );
      return;
    }

    TicketsBalanceNotifier.instance.notifyTicketsConsumed();

    try {
      final service = EstabelecimentosService(widget.preferencesService);
      for (final est in widget.selecionados) {
        final id =
            est['estabelecimento_id'] ?? est['id'] ?? est['estabelecimentoId'];
        if (id != null) {
          final idInt = id is int ? id : int.tryParse(id.toString());
          if (idInt != null) {
            await service.favoritar(estabelecimentoId: idInt);
          }
        }
      }

      await xp.adicionar(
        pontos: 50,
        referenciaTipoId: XpReferenciaTipo.votarEstabelecimentos,
      );

      if (!mounted || !context.mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => VoteFavXpPage(
            preferencesService: widget.preferencesService,
            selecionados: widget.selecionados,
          ),
        ),
      );
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[VoteFav] Concluir após consumir bilhetes: $e\n$st');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Erro ao finalizar. Os bilhetes podem já ter sido consumidos — sincronize o perfil ou contacte o suporte.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _concluindo = false);
    }
  }

  /// Cartão no mesmo estilo da tela "que gosto excelente" após indicar (colaborador).
  Widget _buildEstabelecimentoCard(
      BuildContext context, Map<String, dynamic> est) {
    final nome = (est['titulo'] ?? est['nome'] ?? '').toString();
    final endereco = (est['endereco'] ?? est['morada'] ?? '')
        .toString()
        .replaceAll('\\n', '\n');
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(_rw(context, 14)),
      margin: EdgeInsets.only(bottom: _rh(context, 10)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(_rw(context, 8)),
        border: Border.all(color: Colors.black, width: 0.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nome,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w500,
                    fontSize: _rw(context, 16),
                    color: Colors.black,
                  ),
                ),
                Text(
                  endereco,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                    fontSize: _rw(context, 11),
                    color: const Color(0xFF444444),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: _rw(context, 8)),
          Icon(
            Icons.thumb_up_outlined,
            color: const Color(0xFF444444),
            size: _rw(context, 18),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rw = _rw(context, 1);
    return Scaffold(
      backgroundColor: const Color(0xFFEADAB9),
      body: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // Imagem de fundo no topo (bem para cima, cortada no topo)
          Positioned(
            top: -MediaQuery.of(context).size.height * 0.075,
            left: 0,
            right: 0,
            child: Container(
              height: MediaQuery.of(context).size.height * 0.5,
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                'assets/images/vote_limpo.png',
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),
          ),
          // Elementos sobrepostos na imagem

          Positioned(
            top: _rh(context, 200),
            left: _rw(context, 32),
            child: Icon(Icons.star,
                color: const Color(0xFFFFD600), size: _rw(context, 28)),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                  top: _rh(context, 40), left: 0, right: 0, bottom: 0),
              child: ScrollConfiguration(
                behavior: _NoScrollBehavior(),
                child: NotificationCardOverlay(
                  dismissTag: 'vote_fav_votar_sucesso',
                  text: 'Concluiu uma tarefa da semana!',
                  isGreen: true,
                  margin: EdgeInsets.symmetric(
                      horizontal: _rw(context, 25),
                      vertical: _rh(context, 20)),
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ScrollConfiguration(
                        behavior: ScrollConfiguration.of(context).copyWith(
                          physics: const BouncingScrollPhysics(),
                        ),
                        child: SingleChildScrollView(
                          child: NotificationListener<ScrollNotification>(
                          onNotification: (_) => true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(height: MediaQuery.of(context).size.height * 0.15),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: _rw(context, 25)),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                          SizedBox(height: _rh(context, 13)),
                          Text(
                            'que gosto',
                            style: TextStyle(
                              color: Colors.black,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w500,
                              fontSize: 32 * rw,
                            ),
                          ),
                          const SizedBox(height: 0),
                          Text(
                            'excelente!',
                            style: TextStyle(
                              color: Colors.black,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w700,
                              fontSize: 32 * rw,
                            ),
                          ),
                          SizedBox(height: _rh(context, 8)),
                          Text(
                            'Duis aute irure dolor in reprehenderit in\nvoluptate velit esse cillum dolore eu.',
                            style: TextStyle(
                              color: Colors.black,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w400,
                              fontSize: 13 * rw,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: _rh(context, 18)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: _rw(context, 16)),
                      child: Column(
                        children: widget.selecionados
                            .map((est) => _buildEstabelecimentoCard(context, est))
                            .toList(),
                      ),
                    ),
                    SizedBox(height: _rh(context, 24)),
                            ],
                          ),
                        ),
                        ),
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: _rw(context, 70), vertical: _rh(context, 16)),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (deveMostrarAvisoConsumoTickets(_bilhetesAtivos)) ...[
                          Text(
                            'Consome $kXpTicketsCustoVotarEstabelecimentos bilhetes ativos',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11 * rw,
                              color: const Color(0xFF555555),
                            ),
                          ),
                          SizedBox(height: _rh(context, 10)),
                        ],
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                          onPressed: _concluindo ? null : () => _onConcluirVotacao(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFD600),
                            foregroundColor: Colors.black,
                            elevation: 0,
                            padding: EdgeInsets.symmetric(
                                horizontal: _rw(context, 24),
                                vertical: _rh(context, 10)),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(_rw(context, 16)),
                            ),
                            textStyle: TextStyle(
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
                              fontSize: 13 * rw,
                            ),
                          ),
                          child: _concluindo
                              ? SizedBox(
                                  height: _rh(context, 22),
                                  child: const Center(
                                    child: SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text('concluir'),
                                    SizedBox(width: _rw(context, 8)),
                                    Padding(
                                      padding:
                                          EdgeInsets.only(top: _rh(context, 4)),
                                      child: Icon(
                                        Icons.chevron_right_rounded,
                                        size: _rw(context, 25),
                                      ),
                                    ),
                                  ],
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
            ),
          ),
        ],
      ),
    );
  }
}
