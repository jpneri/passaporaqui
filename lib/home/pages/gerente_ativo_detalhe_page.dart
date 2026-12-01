import 'package:flutter/material.dart';
import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/home/pages/edicao_estabelecimento_page.dart';
import 'package:carris_passageiro/home/pages/novo_beneficio_page.dart';
import 'package:carris_passageiro/home/pages/gerir_beneficios_page.dart';
import 'package:carris_passageiro/home/pages/gerir_publicacoes_page.dart';
import 'package:carris_passageiro/home/pages/gerir_cartao_fidelidade_page.dart';
import 'package:carris_passageiro/home/pages/gerir_reservas_page.dart';
import 'package:carris_passageiro/services/preferences_service.dart';

class GerenteAtivoDetalhePage extends StatefulWidget {
  const GerenteAtivoDetalhePage({Key? key}) : super(key: key);

  @override
  State<GerenteAtivoDetalhePage> createState() => _GerenteAtivoDetalhePageState();
}

class _GerenteAtivoDetalhePageState extends State<GerenteAtivoDetalhePage> {
  late Future<List<Map<String, dynamic>>> _meusEstabelecimentosFuture;

  late final PageController _pageController = PageController();
  int _currentPage = 0;
  List<Map<String, dynamic>>? _listaEstabelecimentos;

  @override
  void initState() {
    super.initState();
    _meusEstabelecimentosFuture = _loadMeusEstabelecimentos();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _loadMeusEstabelecimentos() async {
    final prefs = PreferencesService();
    await prefs.init();
    final service = EstabelecimentosService(prefs);
    return service.getMeusEstabelecimentos();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: const Text(
          'Conta de Gerente',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(
            height: 2,
            color: const Color(0xFF2196F3),
          ),
        ),
      ),
      backgroundColor: const Color(0xFFF8F8F8),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              const Text(
                'Os Meus Estabelecimentos',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 12),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _meusEstabelecimentosFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final lista = snapshot.data ?? [];
                  if (snapshot.hasData && lista.isNotEmpty && _listaEstabelecimentos != lista) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) setState(() => _listaEstabelecimentos = lista);
                    });
                  }
                  if (snapshot.hasError || lista.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              lista.isEmpty
                                  ? 'Ainda não tem estabelecimentos associados.'
                                  : 'Não foi possível carregar os seus estabelecimentos.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF666666),
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextButton(
                              onPressed: () async {
                                final prefs = PreferencesService();
                                await prefs.init();
                                final token = await prefs.getToken();
                                if (token != null && token.isNotEmpty) {
                                  // ignore: avoid_print
                                  print('TOKEN_DEBUG: $token');
                                } else {
                                  // ignore: avoid_print
                                  print('TOKEN_DEBUG: (sem token guardado)');
                                }
                                if (!mounted) return;
                                setState(() {
                                  _meusEstabelecimentosFuture =
                                      _loadMeusEstabelecimentos();
                                });
                              },
                              child: const Text('Tentar novamente'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 170,
                        child: PageView.builder(
                          controller: _pageController,
                          onPageChanged: (index) {
                            if (mounted) {
                              setState(() => _currentPage = index);
                            }
                          },
                          itemCount: lista.length,
                          itemBuilder: (context, index) {
                            final e = lista[index];
                            return Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: _CardEstabelecimento(
                                estabelecimento: e,
                                onEditar: () async {
                                  final id = e['id'];
                                  final idInt = id is int
                                      ? id
                                      : int.tryParse(id?.toString() ?? '');
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => EdicaoEstabelecimentoPage(
                                        estabelecimentoId: idInt,
                                      ),
                                    ),
                                  );
                                  if (!mounted) return;
                                  setState(() {
                                    _meusEstabelecimentosFuture =
                                        _loadMeusEstabelecimentos();
                                  });
                                },
                                onRevogar: () => _mostrarDialogoRevogar(context, e),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          lista.length <= 6
                              ? lista.length
                              : 6,
                          (i) {
                            final n = lista.length;
                            final activeIndex = n <= 6
                                ? _currentPage
                                : (_currentPage * 6 / n).floor().clamp(0, 5);
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: i == activeIndex
                                      ? const Color(0xFF2196F3)
                                      : const Color(0xFFBDBDBD),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              const Text(
                'MENU GERENTE',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF888888),
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFFBDBDBD), width: 1),
                ),
                child: Column(
                  children: [
                    _MenuGerenteItem(
                      icon: Icons.add_circle_outline,
                      text: 'Criar Benefício',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const NovoBeneficioPage(),
                          ),
                        );
                      },
                    ),
                    _MenuGerenteItem(
                      icon: Icons.percent,
                      text: 'Gerir Benefícios',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const GerirBeneficiosPage(),
                          ),
                        );
                      },
                    ),
                    _MenuGerenteItem(
                      icon: Icons.campaign_outlined,
                      text: 'Gerir Publicações',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const GerirPublicacoesPage(),
                          ),
                        );
                      },
                    ),
                    _MenuGerenteItem(
                      icon: Icons.calendar_today_outlined,
                      text: 'Gerir Reservas',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const GerirReservasPage(),
                          ),
                        );
                      },
                    ),
                    _MenuGerenteItem(
                      icon: Icons.card_membership_outlined,
                      text: 'Gerenciar Cartão Fidelidade',
                      onTap: () {
                        final lista = _listaEstabelecimentos;
                        if (lista == null || lista.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Carregue os estabelecimentos primeiro.',
                              ),
                            ),
                          );
                          return;
                        }
                        final index = _currentPage.clamp(0, lista.length - 1);
                        final e = lista[index];
                        final id = e['id'];
                        final idInt = id is int
                            ? id
                            : int.tryParse(id?.toString() ?? '');
                        if (idInt == null || idInt <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Estabelecimento inválido.'),
                            ),
                          );
                          return;
                        }
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => GerirCartaoFidelidadePage(
                              estabelecimentoId: idInt,
                              nomeEstabelecimento: e['nome']?.toString(),
                            ),
                          ),
                        );
                      },
                    ),
                    _MenuGerenteItem(
                      icon: Icons.flag_outlined,
                      text: 'Reivindicar Estabelecimento',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Reivindicar Estabelecimento — em breve.'),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _mostrarDialogoRevogar(
    BuildContext context,
    Map<String, dynamic> estabelecimento,
  ) {
    final id = estabelecimento['id'];
    final estabelecimentoId = id is int
        ? id
        : int.tryParse(id?.toString() ?? '');
    if (estabelecimentoId == null || estabelecimentoId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Estabelecimento inválido.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        String input = '';
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Deseja mesmo cessar?',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Se cessar a gerência do estabelecimento, não poderá ter mais acesso às funções de gerente da conta.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    onChanged: (value) => setState(() => input = value),
                    decoration: const InputDecoration(
                      hintText: 'Escreva "EU ENTENDO"',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ],
              ),
              actionsAlignment: MainAxisAlignment.spaceBetween,
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text(
                    'Voltar',
                    style: TextStyle(color: Colors.blue, fontSize: 16),
                  ),
                ),
                TextButton(
                  onPressed: input == 'EU ENTENDO'
                      ? () => _confirmarRevogar(
                            dialogContext,
                            estabelecimentoId,
                          )
                      : null,
                  child: Text(
                    'Sim',
                    style: TextStyle(
                      color: input == 'EU ENTENDO'
                          ? Colors.blue
                          : Colors.blue.withOpacity(0.5),
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _confirmarRevogar(
    BuildContext dialogContext,
    int estabelecimentoId,
  ) async {
    final prefs = PreferencesService();
    await prefs.init();
    final service = EstabelecimentosService(prefs);
    final ok = await service.revogarGerente(estabelecimentoId: estabelecimentoId);
    if (!mounted) return;
    // Só fecha o diálogo se a stack ainda tiver rotas (evita crash quando 401 redireciona para login).
    if (Navigator.of(dialogContext).canPop()) {
      Navigator.of(dialogContext).pop();
    }
    if (ok) {
      setState(() {
        _meusEstabelecimentosFuture = _loadMeusEstabelecimentos();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gerência revogada.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível revogar. Tente novamente.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

class _CardEstabelecimento extends StatelessWidget {
  final Map<String, dynamic> estabelecimento;
  final VoidCallback onEditar;
  final VoidCallback onRevogar;

  const _CardEstabelecimento({
    required this.estabelecimento,
    required this.onEditar,
    required this.onRevogar,
  });

  /// Usa a mesma origem que a edição "foto do perfil": primeiro foto com tipo_foto=='principal' em fotos[]; senão foto_principal/foto/imagem.
  static String? _urlFotoPrincipal(Map<String, dynamic> estabelecimento) {
    final fotos = estabelecimento['fotos'];
    if (fotos is List && fotos.isNotEmpty) {
      for (final e in fotos) {
        if (e is Map<String, dynamic>) {
          final tipo = (e['tipo_foto'] ?? '').toString().trim().toLowerCase();
          if (tipo == 'principal') {
            final link = e['link']?.toString().trim();
            if (link != null && link.isNotEmpty) return link;
          }
        }
      }
    }
    final url = estabelecimento['foto_principal'] ??
        estabelecimento['foto'] ??
        estabelecimento['imagem'] ??
        estabelecimento['foto_url'];
    return url?.toString().trim();
  }

  @override
  Widget build(BuildContext context) {
    final nome =
        estabelecimento['nome']?.toString().trim() ?? 'Estabelecimento';
    final morada =
        estabelecimento['morada']?.toString().trim() ?? estabelecimento['endereco']?.toString().trim() ?? '';
    final fotoStr = _urlFotoPrincipal(estabelecimento);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBDBDBD), width: 1),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(10),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: fotoStr != null && fotoStr.isNotEmpty
                      ? Image.network(
                          fotoStr,
                          width: 54,
                          height: 54,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _placeholderImagem(),
                        )
                      : _placeholderImagem(),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12, right: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nome,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                        ),
                      ),
                      if (morada.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          morada,
                          style: const TextStyle(
                            fontWeight: FontWeight.w400,
                            fontSize: 13,
                            color: Color(0xFF444444),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8, right: 8),
                child: GestureDetector(
                  onTap: onEditar,
                  child: const Icon(
                    Icons.edit,
                    size: 20,
                    color: Colors.black54,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onRevogar,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.black,
                  side: const BorderSide(color: Color(0xFFBDBDBD)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                child: const Text(
                  'revogar',
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholderImagem() {
    return Container(
      width: 54,
      height: 54,
      color: const Color(0xFFE0E0E0),
      child: const Icon(Icons.store, color: Color(0xFF9E9E9E), size: 28),
    );
  }
}

class _MenuGerenteItem extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback onTap;

  const _MenuGerenteItem({
    required this.icon,
    required this.text,
    required this.onTap,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: Colors.black87, size: 22),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Colors.black38,
            ),
          ],
        ),
      ),
    );
  }
}
