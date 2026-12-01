import 'package:flutter/material.dart';
import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/api/beneficios_service.dart';
import 'package:carris_passageiro/home/pages/editar_beneficio_page.dart';
import 'package:carris_passageiro/services/preferences_service.dart';

class GerirBeneficiosPage extends StatefulWidget {
  const GerirBeneficiosPage({Key? key}) : super(key: key);

  @override
  State<GerirBeneficiosPage> createState() => _GerirBeneficiosPageState();
}

class _GerirBeneficiosPageState extends State<GerirBeneficiosPage> {
  List<Map<String, dynamic>>? _beneficios;
  List<Map<String, dynamic>> _meusEstab = [];
  String? _error;
  /// null = todos; caso contrário filtra por estabelecimento_id
  int? _filtroEstabelecimentoId;
  bool _mostrarDropdownFiltro = false;

  @override
  void initState() {
    super.initState();
    _carregarBeneficios();
  }

  Future<void> _carregarBeneficios() async {
    setState(() {
      _beneficios = null;
      _error = null;
      _meusEstab = [];
    });
    final prefs = PreferencesService();
    await prefs.init();
    final estabService = EstabelecimentosService(prefs);
    final beneficiosService = BeneficiosService(prefs);
    final meusEstab = await estabService.getMeusEstabelecimentos();
    if (!mounted) return;
    if (meusEstab.isEmpty) {
      setState(() {
        _beneficios = [];
        _error = 'Nenhum estabelecimento associado.';
      });
      return;
    }
    final List<Map<String, dynamic>> todas = [];
    for (final e in meusEstab) {
      final id = e['id'];
      if (id == null) continue;
      final idInt = id is int ? id : int.tryParse(id.toString());
      if (idInt == null) continue;
      final list = await beneficiosService.listarBeneficiosDoEstabelecimento(idInt);
      if (!mounted) return;
      if (list != null) {
        final nomeEstab = e['nome']?.toString() ?? '—';
        for (final b in list) {
          todas.add({
            ...b,
            '_estabelecimento_nome': nomeEstab,
            '_estabelecimento_id': idInt,
          });
        }
      }
    }
    setState(() {
      _beneficios = todas;
      _meusEstab = meusEstab;
    });
  }

  List<Map<String, dynamic>> get _beneficiosFiltrados {
    if (_beneficios == null) return [];
    if (_filtroEstabelecimentoId == null) return _beneficios!;
    return _beneficios!
        .where((b) => (b['_estabelecimento_id'] as int?) == _filtroEstabelecimentoId)
        .toList();
  }

  String _labelFiltroAtual() {
    if (_filtroEstabelecimentoId == null) return 'Todos';
    for (final e in _meusEstab) {
      final id = e['id'];
      final idInt = id is int ? id : int.tryParse(id?.toString() ?? '');
      if (idInt == _filtroEstabelecimentoId) return e['nome']?.toString() ?? 'Estabelecimento';
    }
    return 'Todos';
  }

  /// Gera o texto curto do benefício para o card a partir do mapa da API.
  static String textoBeneficioFromMap(Map<String, dynamic> b) {
    final tipo = b['tipo_beneficio']?.toString().toLowerCase() ?? '';
    final pct = b['porcentagem_desconto'];
    final valorMin = b['valor_minimo'];
    final valorDesc = b['valor_desconto_fixo'];
    final itemOferta = b['item_oferta']?.toString();
    final cartao = b['cartao_fidelidade_detalhes']?.toString();
    final qtdFid = b['quantidade_fidelidade'];

    if (tipo.contains('percentagem') || (tipo.isEmpty && pct != null)) {
      final p = pct is num ? pct.toInt() : int.tryParse(pct?.toString() ?? '') ?? 10;
      final v = valorMin != null ? '${valorMin}€' : '60€';
      return '[$p%] de desconto em pedidos acima de [$v]';
    }
    if (tipo.contains('valor') || (valorDesc != null && valorMin != null)) {
      final vd = valorDesc is num ? '${valorDesc.toInt()}€' : '${valorDesc}€';
      final vm = valorMin is num ? '${valorMin.toInt()}€' : '${valorMin}€';
      return '[$vd] de desconto em pedidos acima de [$vm]';
    }
    if (tipo.contains('pague') || tipo.contains('leve') || itemOferta != null) {
      return itemOferta != null && itemOferta.isNotEmpty
          ? 'Na compra de [um prato], leve [$itemOferta]'
          : 'Na compra de [um prato executivo], leve [uma coca-cola]';
    }
    if (tipo.contains('fidelidade') || cartao != null || qtdFid != null) {
      final q = qtdFid is int ? qtdFid : int.tryParse(qtdFid?.toString() ?? '') ?? 5;
      return 'Compre [um almoço executivo] durante [$q] dias e ganhe [um café expresso]';
    }
    if (pct != null) {
      final p = pct is num ? pct.toInt() : 10;
      final v = valorMin != null ? '${valorMin}€' : '60€';
      return '[$p%] de desconto em pedidos acima de [$v]';
    }
    return b['descricao_criterios']?.toString() ?? 'Benefício';
  }

  /// Gera a string de validade (data início / fim) a partir do mapa.
  static String validadeFromMap(Map<String, dynamic> b) {
    final ini = b['data_inicio'] ?? b['validade_inicio'] ?? b['data_inicio_validade'];
    final fim = b['data_fim'] ?? b['validade_fim'] ?? b['data_fim_validade'];
    if (ini != null && fim != null) {
      return 'Válido de ${ini.toString()} a ${fim.toString()}';
    }
    if (ini != null) return 'A partir de ${ini.toString()}';
    if (fim != null) return 'Até ${fim.toString()}';
    return 'Sem validade definida';
  }

  Widget _buildListaBeneficios() {
    if (_beneficios == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[700], fontSize: 16)),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _carregarBeneficios,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }
    final lista = _beneficiosFiltrados;
    if (lista.isEmpty) {
      return Center(
        child: Text(
          _filtroEstabelecimentoId != null ? 'Nenhum benefício neste estabelecimento.' : 'Nenhum benefício.',
          style: TextStyle(color: Colors.grey[600], fontSize: 16),
          textAlign: TextAlign.center,
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _carregarBeneficios,
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: lista.length,
        itemBuilder: (context, index) {
          final b = lista[index];
          final texto = textoBeneficioFromMap(b);
          final validade = validadeFromMap(b);
          final nomeEstab = b['_estabelecimento_nome']?.toString();
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: GestureDetector(
              onTap: () async {
                final result = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => EditarBeneficioPage(beneficioData: b),
                  ),
                );
                if (result == true && mounted) _carregarBeneficios();
              },
              child: _BeneficioCard(
                beneficio: texto,
                validade: validade,
                nomeEstabelecimento: nomeEstab,
              ),
            ),
          );
        },
      ),
    );
  }

  void _abrirMenuLateral() {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black26,
      builder: (context) => _MenuLateralGerirBeneficios(
        menuTop: 5,
        meusEstab: _meusEstab,
        filtroAtualId: _filtroEstabelecimentoId,
        onSelect: (estabelecimentoId) {
          Navigator.of(context).pop();
          setState(() => _filtroEstabelecimentoId = estabelecimentoId);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.grey[100],
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: const Text(
          'Gerir Benefícios',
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
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Botão filtrar (dropdown)
            GestureDetector(
              onTap: () => setState(() => _mostrarDropdownFiltro = !_mostrarDropdownFiltro),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.black, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _beneficios != null ? 'filtrar: ${_labelFiltroAtual()}' : 'filtrar',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      _mostrarDropdownFiltro ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      size: 16,
                      color: Colors.black,
                    ),
                  ],
                ),
              ),
            ),
            if (_mostrarDropdownFiltro) ...[
              const SizedBox(height: 8),
              Material(
                elevation: 2,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      _FiltroItem(
                        label: 'Todos',
                        selected: _filtroEstabelecimentoId == null,
                        onTap: () {
                          setState(() {
                            _filtroEstabelecimentoId = null;
                            _mostrarDropdownFiltro = false;
                          });
                        },
                      ),
                      for (final e in _meusEstab) ...[
                        _FiltroItem(
                          label: e['nome']?.toString() ?? '—',
                          selected: (e['id'] is int ? e['id'] as int : int.tryParse(e['id']?.toString() ?? '')) == _filtroEstabelecimentoId,
                          onTap: () {
                            final id = e['id'];
                            final idInt = id is int ? id : int.tryParse(id?.toString() ?? '');
                            setState(() {
                              _filtroEstabelecimentoId = idInt;
                              _mostrarDropdownFiltro = false;
                            });
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),

            // Lista de benefícios (dinâmica)
            Expanded(
              child: _buildListaBeneficios(),
            ),
          ],
        ),
      ),
    );
  }
}

class _BeneficioCard extends StatelessWidget {
  final String beneficio;
  final String validade;
  final String? nomeEstabelecimento;

  const _BeneficioCard({
    required this.beneficio,
    required this.validade,
    this.nomeEstabelecimento,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (nomeEstabelecimento != null && nomeEstabelecimento!.isNotEmpty) ...[
            Text(
              nomeEstabelecimento!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 6),
          ],
          Text(
            beneficio,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            validade,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}

class _FiltroItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FiltroItem({
    required this.label,
    required this.selected,
    required this.onTap,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        color: selected ? Colors.grey[200] : null,
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: Colors.black87,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (selected) const Icon(Icons.check, size: 18, color: Colors.black87),
          ],
        ),
      ),
    );
  }
}

class _MenuLateralGerirBeneficios extends StatelessWidget {
  final double menuTop;
  final List<Map<String, dynamic>> meusEstab;
  final int? filtroAtualId;
  final void Function(int? estabelecimentoId)? onSelect;

  const _MenuLateralGerirBeneficios({
    this.menuTop = 40,
    required this.meusEstab,
    this.filtroAtualId,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: EdgeInsets.only(top: menuTop),
        child: FractionallySizedBox(
          widthFactor: 0.35,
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
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 16),
                      GestureDetector(
                        onTap: () => onSelect?.call(null),
                        child: Center(
                          child: Image.asset(
                            'assets/images/ondas.png',
                            height: 28,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Todos',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[600],
                          fontWeight: filtroAtualId == null ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...meusEstab.map((e) {
                        final id = e['id'];
                        final idInt = id is int ? id : int.tryParse(id?.toString() ?? '');
                        final nome = e['nome']?.toString() ?? '—';
                        final foto = e['foto_principal'] ?? e['foto'] ?? e['imagem'];
                        final selected = idInt == filtroAtualId;
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GestureDetector(
                              onTap: () => onSelect?.call(idInt),
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: selected ? Colors.amber.shade50 : Colors.grey[100],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  children: [
                                    Stack(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: foto != null && foto.toString().isNotEmpty
                                              ? Image.network(
                                                  foto.toString(),
                                                  width: 38,
                                                  height: 38,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) => _placeholderEstab(38),
                                                )
                                              : _placeholderEstab(38),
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
                                              border: Border.all(color: Colors.white, width: 2),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 2.0),
                                      child: Text(
                                        nome,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      }),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _placeholderEstab(double size) {
    return Container(
      width: size,
      height: size,
      color: Colors.grey[300],
      child: const Icon(Icons.store, color: Colors.grey, size: 22),
    );
  }
}

