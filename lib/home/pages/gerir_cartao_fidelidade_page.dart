import 'package:flutter/material.dart';
import 'package:carris_passageiro/api/cartoes_fidelidade_service.dart';
import 'package:carris_passageiro/home/pages/filtros_cartao_fidelidade_page.dart';
import 'package:carris_passageiro/services/preferences_service.dart';

/// Status do cartão fidelidade (vista gerente).
enum _StatusCartaoFidelidade { aberto, concluido, expirado }

extension on _StatusCartaoFidelidade {
  String get label => switch (this) {
        _StatusCartaoFidelidade.aberto => 'Aberto',
        _StatusCartaoFidelidade.concluido => 'Concluído',
        _StatusCartaoFidelidade.expirado => 'Expirado',
      };
}

/// Converte um item da API para o formato esperado pelo card (progresso, nomeCliente, etc.).
Map<String, dynamic> _normalizarCartaoFromApi(
  Map<String, dynamic> raw, {
  String? nomeEstabelecimento,
}) {
  final usuario = raw['usuario'] is Map ? raw['usuario'] as Map<String, dynamic>? : null;
  final estab = raw['estabelecimento'];
  final estabNome = estab is Map ? estab['nome']?.toString() : estab?.toString();
  final progressoAtual = raw['progresso_atual'] ?? 0;
  final quantidadeTotal = raw['quantidade_total'] ?? raw['quantidade_fidelidade'] ?? '?';
  return {
    'id': raw['id']?.toString() ?? '',
    'progresso': raw['progresso'] ?? '$progressoAtual de $quantidadeTotal',
    'nomeCliente': raw['nomeCliente'] ?? raw['nome_cliente'] ?? usuario?['nome'] ?? '',
    'estabelecimento': raw['estabelecimento'] is String
        ? raw['estabelecimento'] as String
        : (estabNome ?? nomeEstabelecimento ?? ''),
    'status': raw['status']?.toString() ?? 'aberto',
    'beneficio': raw['beneficio'] ?? raw['cartao_fidelidade_detalhes'] ?? raw['beneficio_descricao'] ?? '',
    'telefone': raw['telefone'] ?? usuario?['telefone'] ?? usuario?['contacto'] ?? '',
    'nivelTitulo': raw['nivelTitulo'] ?? raw['nivel_titulo'] ?? usuario?['titulo'] ?? 'Nível 1',
    'expiracao': raw['expiracao'] ?? raw['expiracao_texto'],
  };
}

class GerirCartaoFidelidadePage extends StatefulWidget {
  final int estabelecimentoId;
  final String? nomeEstabelecimento;

  const GerirCartaoFidelidadePage({
    Key? key,
    required this.estabelecimentoId,
    this.nomeEstabelecimento,
  }) : super(key: key);

  @override
  State<GerirCartaoFidelidadePage> createState() =>
      _GerirCartaoFidelidadePageState();
}

class _GerirCartaoFidelidadePageState extends State<GerirCartaoFidelidadePage> {
  _StatusCartaoFidelidade? _filtroStatus;
  Set<String> _filtroPromocao = {};
  Set<String> _filtroPublico = {};
  final Set<String> _cartoesExpandidos = {};
  List<Map<String, dynamic>>? _cartoes;
  String? _loadError;

  List<Map<String, dynamic>> get _cartoesFiltrados {
    var list = List<Map<String, dynamic>>.from(_cartoes ?? []);
    if (_filtroStatus != null) {
      list = list.where((c) => c['status'] == _filtroStatus!.name).toList();
    }
    if (_filtroPromocao.isNotEmpty) {
      list = list.where((c) {
        final b = (c['beneficio'] as String?)?.toLowerCase() ?? '';
        return _filtroPromocao.any((p) => b.contains(p.toLowerCase()));
      }).toList();
    }
    if (_filtroPublico.isNotEmpty) {
      list = list.where((c) {
        final n = (c['nivelTitulo'] as String?)?.toLowerCase() ?? '';
        return _filtroPublico.any((p) => n.contains(p.toLowerCase()));
      }).toList();
    }
    return list;
  }

  Future<void> _carregarCartoes() async {
    if (!mounted) return;
    setState(() {
      _loadError = null;
      _cartoes = null;
    });
    final prefs = PreferencesService();
    await prefs.init();
    final service = CartoesFidelidadeService(prefs);
    final rawList = await service.listarCartoes(widget.estabelecimentoId);
    if (!mounted) return;
    setState(() {
      if (rawList == null) {
        _loadError = 'Não foi possível carregar os cartões.';
        _cartoes = [];
      } else {
        _cartoes = rawList
            .map((e) => _normalizarCartaoFromApi(
                  Map<String, dynamic>.from(e),
                  nomeEstabelecimento: widget.nomeEstabelecimento,
                ))
            .toList();
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _carregarCartoes();
  }

  void _abrirMenuLateral() {
    showDialog(
      context: context,
      barrierColor: Colors.black26,
      builder: (context) => _MenuLateralGerirCartaoFidelidade(
        menuTop: 5,
        onSelect: (index) {
          Navigator.of(context).pop();
        },
      ),
    );
  }

  Future<void> _incrementar(String id) async {
    final cartaoId = int.tryParse(id);
    if (cartaoId == null) return;
    final prefs = PreferencesService();
    await prefs.init();
    final result = await CartoesFidelidadeService(prefs).incrementar(cartaoId);
    if (!mounted) return;
    if (result.success) {
      await _carregarCartoes();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('+1 registado.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.errorMessage ?? 'Erro ao registar.')),
      );
    }
  }

  void _mostrarDialogoIncrementar(
    BuildContext context,
    String id,
    String nomeCliente,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(
          'Deseja contabilizar mais uma compra no cartão de $nomeCliente?',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Colors.black,
          ),
        ),
        content: const Text(
          'Esta ação não pode ser desfeita',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: Colors.black87),
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Voltar', style: TextStyle(color: Colors.blue)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _incrementar(id);
            },
            child: const Text('Sim', style: TextStyle(color: Colors.blue)),
          ),
        ],
      ),
    );
  }

  Future<void> _reiniciar(String id) async {
    final cartaoId = int.tryParse(id);
    if (cartaoId == null) return;
    final prefs = PreferencesService();
    await prefs.init();
    final result = await CartoesFidelidadeService(prefs).reiniciar(cartaoId);
    if (!mounted) return;
    if (result.success) {
      await _carregarCartoes();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cartão reiniciado.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.errorMessage ?? 'Erro ao reiniciar.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: const Text(
          'Gerenciar Cartão Fidelidade',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: Image.asset(
              'assets/images/ondas.png',
              width: 24,
              height: 24,
              color: Colors.black,
            ),
            onPressed: _abrirMenuLateral,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Botão filtrar (abre página de filtros)
            InkWell(
              onTap: () => _abrirPaginaFiltros(context),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFBDBDBD)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'filtrar',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: 20,
                      color: Colors.black87,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _cartoes == null
                  ? const Center(child: CircularProgressIndicator())
                  : _loadError != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _loadError!,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.grey[700],
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextButton(
                                onPressed: _carregarCartoes,
                                child: const Text('Tentar novamente'),
                              ),
                            ],
                          ),
                        )
                      : _cartoesFiltrados.isEmpty
                          ? Center(
                              child: Text(
                                'Nenhum cartão com este filtro.',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 16,
                                ),
                              ),
                            )
                          : ListView.separated(
                      itemCount: _cartoesFiltrados.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final c = _cartoesFiltrados[i];
                        final id = c['id'] as String;
                        final isExpanded = _cartoesExpandidos.contains(id);
                        return _CartaoFidelidadeGerenteCard(
                          progresso: c['progresso'] as String,
                          nomeCliente: c['nomeCliente'] as String,
                          estabelecimento: c['estabelecimento'] as String,
                          status: _statusFromString(c['status'] as String),
                          beneficio: c['beneficio'] as String,
                          telefone: c['telefone'] as String,
                          nivelTitulo: c['nivelTitulo'] as String,
                          expiracao: c['expiracao'] as String?,
                          isExpanded: isExpanded,
                          onTap: () {
                            setState(() {
                              if (_cartoesExpandidos.contains(id)) {
                                _cartoesExpandidos.remove(id);
                              } else {
                                _cartoesExpandidos.add(id);
                              }
                            });
                          },
                          onIncrementar: () => _mostrarDialogoIncrementar(
                            context,
                            id,
                            c['nomeCliente'] as String,
                          ),
                          onReiniciar: () => _reiniciar(id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _abrirPaginaFiltros(BuildContext context) async {
    final result = await Navigator.of(context).push<FiltrosCartaoFidelidadeResult>(
      MaterialPageRoute(
        builder: (_) => FiltrosCartaoFidelidadePage(
          initialStatus: _filtroStatus?.name,
          initialPromocao: _filtroPromocao,
          initialPublico: _filtroPublico,
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      _filtroStatus = result.status != null ? _statusFromString(result.status!) : null;
      _filtroPromocao = result.promocao;
      _filtroPublico = result.publico;
    });
  }

  _StatusCartaoFidelidade _statusFromString(String s) {
    switch (s) {
      case 'concluido':
        return _StatusCartaoFidelidade.concluido;
      case 'expirado':
        return _StatusCartaoFidelidade.expirado;
      default:
        return _StatusCartaoFidelidade.aberto;
    }
  }
}

class _CartaoFidelidadeGerenteCard extends StatelessWidget {
  final String progresso;
  final String nomeCliente;
  final String estabelecimento;
  final _StatusCartaoFidelidade status;
  final String beneficio;
  final String telefone;
  final String nivelTitulo;
  final String? expiracao;
  final bool isExpanded;
  final VoidCallback onTap;
  final VoidCallback? onIncrementar;
  final VoidCallback? onReiniciar;

  const _CartaoFidelidadeGerenteCard({
    required this.progresso,
    required this.nomeCliente,
    required this.estabelecimento,
    required this.status,
    required this.beneficio,
    required this.telefone,
    required this.nivelTitulo,
    this.expiracao,
    required this.isExpanded,
    required this.onTap,
    this.onIncrementar,
    this.onReiniciar,
    Key? key,
  }) : super(key: key);

  /// Ícone de status: aberto usa tabler-icon-check; concluído usa tabler-icon-checks; expirado timex.
  String get _statusIconPath {
    switch (status) {
      case _StatusCartaoFidelidade.expirado:
        return 'assets/icons/timex.png';
      case _StatusCartaoFidelidade.concluido:
        return 'assets/icons/tabler-icon-checks.png';
      case _StatusCartaoFidelidade.aberto:
        return 'assets/icons/tabler-icon-check.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE0E0E0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$progresso • $nomeCliente',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: Color(0xFF333333),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$estabelecimento • ${status.label}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      beneficio,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$telefone • $nivelTitulo',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    if (expiracao != null && expiracao!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        expiracao!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(
                width: 28,
                height: 28,
                child: Image.asset(
                  _statusIconPath,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.check_circle_outline,
                    size: 24,
                    color: Colors.grey[600],
                  ),
                ),
              ),
            ],
          ),
          if (isExpanded) ...[
            if (status == _StatusCartaoFidelidade.aberto && onIncrementar != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onIncrementar,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black,
                    side: const BorderSide(color: Color(0xFFBDBDBD)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: const Text('+1'),
                ),
              ),
            ],
            if (status == _StatusCartaoFidelidade.expirado && onReiniciar != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onReiniciar,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black,
                    side: const BorderSide(color: Color(0xFFBDBDBD)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: const Text('reiniciar'),
                ),
              ),
            ],
          ],
        ],
      ),
    ),
    );
  }
}

/// Painel lateral 100% igual a Gerir Publicações: ondas + dois estabelecimentos.
class _MenuLateralGerirCartaoFidelidade extends StatelessWidget {
  final double menuTop;
  final void Function(int?)? onSelect;

  const _MenuLateralGerirCartaoFidelidade({
    this.menuTop = 40,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: EdgeInsets.only(top: menuTop),
        child: FractionallySizedBox(
          widthFactor: 0.22,
          child: Material(
            color: Colors.transparent,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 12,
                    offset: Offset(-2, 0),
                  ),
                ],
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: () => onSelect?.call(0),
                      child: Center(
                        child: Image.asset(
                          'assets/images/ondas.png',
                          height: 28,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () => onSelect?.call(1),
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.asset(
                                    'assets/images/izakaya.png',
                                    width: 38,
                                    height: 38,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1DBA4C),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: Colors.white, width: 2),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2.0),
                              child: Text(
                                'izakaya cascais',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 13),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      height: 1,
                      color: Colors.grey[300],
                    ),
                    GestureDetector(
                      onTap: () => onSelect?.call(2),
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.asset(
                                    'assets/images/comercio.png',
                                    width: 38,
                                    height: 38,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1DBA4C),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: Colors.white, width: 2),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2.0),
                              child: Text(
                                'pizzaria lisboa',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 13),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
