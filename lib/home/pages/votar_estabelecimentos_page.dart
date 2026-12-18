import 'package:flutter/material.dart';
import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/api/xp_service.dart';
import 'package:carris_passageiro/api/xp_ticket.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/services/tickets_balance_notifier.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:carris_passageiro/widgets/animated_notification_card.dart';

/// Retorna true se [path] for URL (http/https). Evita passar URL para Image.asset().
bool _isNetworkUrl(String path) {
  final p = path.trim().toLowerCase();
  return p.startsWith('http://') || p.startsWith('https://');
}

/// Extrai URL/path da imagem do estabelecimento (API pode usar vários formatos).
String _extrairFotoEstabelecimento(Map<String, dynamic> e) {
  final direct = e['foto_principal'] ??
      e['foto'] ??
      e['imagem'] ??
      e['foto_url'] ??
      e['img'];
  if (direct != null && direct.toString().trim().isNotEmpty) {
    return direct.toString().trim();
  }
  final imagensDestaque = e['imagensDestaque'];
  if (imagensDestaque is List && imagensDestaque.isNotEmpty) {
    final first = imagensDestaque.first;
    if (first != null && first.toString().trim().isNotEmpty) {
      return first.toString().trim();
    }
  }
  final fotos = e['fotos'];
  if (fotos is List && fotos.isNotEmpty) {
    final first = fotos.first;
    if (first is Map && first['img'] != null) {
      final img = first['img'].toString().trim();
      if (img.isNotEmpty) return img;
    }
  }
  return '';
}

class VotarEstabelecimentosPage extends StatefulWidget {
  const VotarEstabelecimentosPage({
    Key? key,
    required this.preferencesService,
  }) : super(key: key);

  final PreferencesService preferencesService;

  @override
  State<VotarEstabelecimentosPage> createState() =>
      _VotarEstabelecimentosPageState();
}

class _VotarEstabelecimentosPageState extends State<VotarEstabelecimentosPage> {
  List<Map<String, dynamic>> _estabelecimentos = [];
  final Set<int> _selecionados = {};
  bool _loading = true;
  bool _isFavoritando = false;
  String? _erro;
  int? _bilhetesAtivos;

  Future<void> _carregarEstabelecimentos() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _erro = null;
    });

    final service = EstabelecimentosService(widget.preferencesService);
    List<Map<String, dynamic>> lista = [];

    final grupos = await service.sugestoes();
    if (grupos.isNotEmpty && grupos.first.isNotEmpty) {
      final primeiroGrupo = grupos.first;
      lista = primeiroGrupo
          .map((e) => _normalizarItem(Map<String, dynamic>.from(e)))
          .toList();
      if (lista.length > 6) lista = lista.take(6).toList();
    }
    if (lista.isEmpty) {
      final buscar = await service.buscar(nome: '', limit: 6);
      for (final e in buscar) {
        lista.add(_normalizarItem(e));
      }
    }

    if (!mounted) return;
    setState(() {
      _estabelecimentos = lista;
      _loading = false;
      if (lista.isEmpty) _erro = 'Nenhum estabelecimento disponível.';
    });
  }

  static Map<String, dynamic> _normalizarItem(Map<String, dynamic> e) {
    final titulo = e['titulo'] ?? e['nome'] ?? '';
    final endereco = e['endereco'] ?? e['morada'] ?? '';
    final foto = _extrairFotoEstabelecimento(e);
    final id = EstabelecimentosService.extrairEstabelecimentoId(e);
    return {
      ...e,
      'titulo': titulo is String ? titulo : titulo.toString(),
      'endereco': endereco is String ? endereco : endereco.toString(),
      'foto': foto,
      if (id != null && id > 0) 'estabelecimento_id': id,
    };
  }

  @override
  void initState() {
    super.initState();
    _carregarEstabelecimentos();
    _loadBilhetesAtivos();
  }

  Future<void> _loadBilhetesAtivos() async {
    await widget.preferencesService.init();
    final ativos = await XpService(widget.preferencesService).getAtivosAtuais();
    if (!mounted) return;
    setState(() => _bilhetesAtivos = ativos);
  }

  void _toggleSelecionado(int index) {
    setState(() {
      if (_selecionados.contains(index)) {
        _selecionados.remove(index);
      } else {
        if (_selecionados.length < 3) {
          _selecionados.add(index);
        }
      }
    });
  }

  Widget _buildImagem(BuildContext context, Map<String, dynamic> est) {
    String foto = (est['foto'] ?? '').toString().trim();
    if (foto.isEmpty) foto = _extrairFotoEstabelecimento(est);
    final Widget placeholder = Container(
      color: Colors.grey[300],
      child: Icon(Icons.store, color: Colors.grey[600], size: 32),
    );
    if (foto.isEmpty) return placeholder;
    if (_isNetworkUrl(foto)) {
      return Image.network(
        foto,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }
    if (foto.startsWith('assets/')) {
      return Image.asset(
        foto,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }
    return placeholder;
  }

  Future<void> _recarregar() async {
    TapFeedback.tap();
    setState(() => _selecionados.clear());
    await _carregarEstabelecimentos();
  }

  Future<void> _concluir() async {
    if (_selecionados.isEmpty || _isFavoritando) return;
    TapFeedback.tap();

    final selecionados = _selecionados
        .map((i) => Map<String, dynamic>.from(_estabelecimentos[i]))
        .toList();

    setState(() => _isFavoritando = true);
    await widget.preferencesService.init();
    final consumo = await XpService(widget.preferencesService)
        .verificarEConsumirBilhetes(kXpTicketsCustoVotarEstabelecimentos);
    if (!mounted) return;
    if (!consumo.ok) {
      setState(() => _isFavoritando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(consumo.mensagem ?? 'Operação cancelada.')),
      );
      return;
    }
    TicketsBalanceNotifier.instance.notifyTicketsConsumed();

    final service = EstabelecimentosService(widget.preferencesService);
    for (final est in selecionados) {
      final id = EstabelecimentosService.extrairEstabelecimentoId(est);
      if (id != null) {
        final res = await service.favoritar(
            estabelecimentoId: id, acao: 'favoritar');
        if (res != null && res['aberto_agora'] != null) {
          est['aberto_agora'] = res['aberto_agora'] is bool
              ? res['aberto_agora'] as bool
              : res['aberto_agora'].toString() == 'true';
        }
      }
    }
    if (!mounted) return;
    setState(() => _isFavoritando = false);

    // Converter para formato esperado pelo perfil (nome, endereco, img, id para favoritar)
    final votadosParaPerfil = selecionados.map((est) {
      final nome = est['titulo'] ?? est['nome'] ?? '';
      final endereco = (est['endereco'] ?? '').toString();
      final img = (est['foto'] ?? est['img'] ?? '').toString();
      final id = EstabelecimentosService.extrairEstabelecimentoId(est);
      final map = <String, String>{
        'nome': nome is String ? nome : nome.toString(),
        'endereco': endereco,
        'img': img,
      };
      if (id != null) map['id'] = id.toString();
      return map;
    }).toList();

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _VotacaoSucessoBottomSheet(
        estabelecimentos: selecionados,
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pop(votadosParaPerfil);
  }

  Widget _wrapTicketAviso(Widget child) {
    if (!deveMostrarAvisoConsumoTickets(_bilhetesAtivos)) return child;
    return NotificationCardOverlay(
      dismissTag: 'votar_estabelecimentos',
      text: 'Cada voto consome 5 Tickets',
      variant: NotificationCardVariant.ticket,
      margin: const EdgeInsets.symmetric(vertical: 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leadingWidth: 100,
        leading: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black),
              onPressed: () {
                TapFeedback.tap();
                Navigator.of(context).pop();
              },
            ),
            const Text(
              'Voltar',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w400,
                fontSize: 16,
              ),
            ),
          ],
        ),
        title: const Text(
          'Votação',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: GestureDetector(
              onTap: () {
                TapFeedback.tap();
                // Placeholder para filtros futuros
              },
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE0E0E0), width: 1),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Text(
                        'filtrar',
                        style: TextStyle(
                          color: Color(0xFF444444),
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down,
                        color: Colors.black,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: _wrapTicketAviso(
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                const Text(
                  'ESCOLHA ATÉ 3 FAVORITOS:',
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: 13,
                    color: Colors.black,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFFFFD600),
                          ),
                        )
                      : _erro != null
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24.0),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      _erro!,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Color(0xFF444444),
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    TextButton.icon(
                                      onPressed: _recarregar,
                                      icon: const Icon(Icons.refresh),
                                      label: const Text('Tentar novamente'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : _estabelecimentos.isEmpty
                              ? Center(
                                  child: Text(
                                    'Nenhum estabelecimento disponível.',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 15,
                                    ),
                                  ),
                                )
                              : SingleChildScrollView(
                                  child: GridView.builder(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: _estabelecimentos.length,
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      mainAxisSpacing: 16,
                                      crossAxisSpacing: 12,
                                      childAspectRatio: 0.95,
                                    ),
                                    itemBuilder: (context, index) {
                                      final est = _estabelecimentos[index];
                                      final selecionado =
                                          _selecionados.contains(index);
                                      final titulo = est['titulo'] ??
                                          est['nome'] ??
                                          '';
                                      final endereco =
                                          (est['endereco'] ?? '').toString();
                                      return GestureDetector(
                                        onTap: () {
                                          TapFeedback.tap();
                                          _toggleSelecionado(index);
                                        },
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            border: selecionado
                                                ? Border.all(
                                                    color: const Color(
                                                        0xFFFFD600),
                                                    width: 2)
                                                : Border.all(
                                                    color: const Color(
                                                        0xFFE0E0E0),
                                                    width: 1),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black
                                                    .withOpacity(0.04),
                                                blurRadius: 4,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              ClipRRect(
                                                borderRadius:
                                                    const BorderRadius.only(
                                                  topLeft: Radius.circular(16),
                                                  topRight: Radius.circular(16),
                                                ),
                                                child: SizedBox(
                                                  width: double.infinity,
                                                  height: 80,
                                                  child: _buildImagem(
                                                      context, est),
                                                ),
                                              ),
                                              Padding(
                                                padding:
                                                    const EdgeInsets.all(8.0),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      titulo is String
                                                          ? titulo
                                                          : titulo.toString(),
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        fontSize: 15,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      endereco,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w400,
                                                        fontSize: 12,
                                                        color:
                                                            Color(0xFF444444),
                                                      ),
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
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
              ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _loading ? null : _recarregar,
                        icon: const Icon(Icons.refresh,
                            color: Color(0xFFB88600), size: 20),
                        label: const Text('recarregar'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFF9C4),
                          foregroundColor: const Color(0xFFB88600),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _selecionados.isNotEmpty && !_isFavoritando
                            ? () {
                                TapFeedback.tap();
                                _concluir();
                              }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _selecionados.isNotEmpty &&
                                  !_isFavoritando
                              ? const Color(0xFFFFD600)
                              : const Color(0xFFF2F2F2),
                          foregroundColor: Colors.black,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                        child: _isFavoritando
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.black54,
                                ),
                              )
                            : const Text('concluir'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VotacaoSucessoBottomSheet extends StatelessWidget {
  final List<Map<String, dynamic>> estabelecimentos;

  const _VotacaoSucessoBottomSheet({
    required this.estabelecimentos,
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
                    margin: const EdgeInsets.only(bottom: 16),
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
                              fontSize: 32,
                              color: Colors.black),
                        ),
                        TextSpan(
                          text: 'excelente!',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 32,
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
                    'Obrigado pela sua participação.',
                    style: TextStyle(
                        fontSize: 15, color: Color(0xFF444444)),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 18),
                ...estabelecimentos
                    .map((est) => _EstabelecimentoVotadoCard(est: est))
                    .toList(),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Cartão no mesmo estilo da tela "que gosto excelente" após indicar (colaborador).
class _EstabelecimentoVotadoCard extends StatelessWidget {
  final Map<String, dynamic> est;

  const _EstabelecimentoVotadoCard({required this.est, Key? key})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final nome = (est['titulo'] ?? est['nome'] ?? '').toString();
    final endereco = (est['endereco'] ?? est['morada'] ?? '').toString();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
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
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                    color: Colors.black,
                  ),
                ),
                Text(
                  endereco,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                    fontSize: 11,
                    color: Color(0xFF444444),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.thumb_up_outlined,
            color: Color(0xFF444444),
            size: 18,
          ),
        ],
      ),
    );
  }
}
