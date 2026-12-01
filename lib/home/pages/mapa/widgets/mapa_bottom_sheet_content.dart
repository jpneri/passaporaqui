import 'package:flutter/material.dart';

import 'package:carris_passageiro/home/pages/favoritos/empresa_detalhe_page.dart';
import 'package:carris_passageiro/home/pages/filtro_mapas.dart';
import 'package:carris_passageiro/home/pages/mapa/widgets/empresa_card.dart';

class MapaBottomSheetContent extends StatelessWidget {
  final bool isDarkMap;
  final String searchTerm;
  final List<Map<String, dynamic>> estabelecimentosProximos;
  final bool loadingProximos;
  final void Function(Set<String>)? onApplyFilters;
  final Set<String> initialFiltrosLabels;

  const MapaBottomSheetContent({
    required this.isDarkMap,
    required this.searchTerm,
    required this.estabelecimentosProximos,
    required this.loadingProximos,
    this.onApplyFilters,
    this.initialFiltrosLabels = const {},
    Key? key,
  }) : super(key: key);

  /// Lista já vem da API: com termo = busca por nome; sem termo = por perto/filtros.
  List<Map<String, dynamic>> get _filteredEstablishments =>
      estabelecimentosProximos;

  @override
  Widget build(BuildContext context) {
    const double cardsStripHeight = 152.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15.0),
          child: Row(
            children: [
              Text(
                searchTerm.isEmpty ? 'Por Perto...' : 'Pesquisa: "$searchTerm"',
                style: TextStyle(
                  fontWeight: FontWeight.w400,
                  fontSize: 20,
                  color: isDarkMap ? Colors.white : Colors.black,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 15, right: 15, top: 2, bottom: 8),
          child: Divider(
            color:
                isDarkMap ? const Color(0xFF444444) : const Color(0xFFE0E0E0),
            thickness: 1,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
          child: Row(
            children: [
              OutlinedButton(
                onPressed: () async {
                  final result = await showModalBottomSheet<Set<String>>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => FiltroMapas(
                      initialSelecionados: initialFiltrosLabels,
                    ),
                  );
                  if (result != null && onApplyFilters != null) {
                    onApplyFilters!(result);
                  }
                },
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  side: BorderSide(
                    color: isDarkMap
                        ? const Color(0xFF444444)
                        : const Color(0xFFE0E0E0),
                  ),
                  minimumSize: const Size(0, 40),
                  backgroundColor: isDarkMap
                      ? const Color(0xFF2A2A2E)
                      : Colors.white,
                  elevation: 0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'filtrar',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: isDarkMap ? Colors.white : Colors.black,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_drop_down,
                        size: 20,
                        color: isDarkMap ? Colors.white : Colors.black),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: cardsStripHeight,
          child: loadingProximos
              ? _SkeletonStrip(isDarkMap: isDarkMap)
              : ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(right: 15),
                  children: _filteredEstablishments.map((e) {
                    final nome = e['nome'] as String? ?? '';
                    final morada = e['morada'] as String? ?? '';
                    final fotoPrincipal = e['foto_principal'] as String?;
                    final notaRaw = e['nota'];
                    final nota = notaRaw != null
                        ? (notaRaw is num
                            ? notaRaw.toDouble()
                            : double.tryParse(notaRaw.toString()))
                        : null;
                    final qntAvaliacoesRaw = e['qnt_avaliacoes'];
                    final reviews = qntAvaliacoesRaw != null
                        ? (qntAvaliacoesRaw is int
                            ? qntAvaliacoesRaw
                            : int.tryParse(qntAvaliacoesRaw.toString()))
                        : null;
                    final abertoAgoraRaw = e['aberto_agora'];
                    final abertoAgora = abertoAgoraRaw is bool
                        ? abertoAgoraRaw
                        : null;
                    final rawId = e['id'] ?? e['estabelecimento_id'];
                    final estabelecimentoId = rawId is int
                        ? rawId
                        : (int.tryParse(rawId?.toString() ?? '1') ?? 1);
                    return GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => EmpresaDetalhePage(
                              id: estabelecimentoId,
                            ),
                          ),
                        );
                      },
                      child: EmpresaCard(
                        imageUrl: fotoPrincipal?.isNotEmpty == true
                            ? fotoPrincipal
                            : null,
                        nome: nome,
                        endereco: morada,
                        nota: nota,
                        reviews: reviews,
                        abertoAgora: abertoAgora,
                        isDarkMode: isDarkMap,
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }
}

class _SkeletonStrip extends StatelessWidget {
  final bool isDarkMap;

  const _SkeletonStrip({required this.isDarkMap});

  static const double _cardWidth = 280.0;
  static const double _thumbSize = 72.0;

  @override
  Widget build(BuildContext context) {
    return ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(right: 15),
      children: List.generate(3, (_) => _skeletonCard()),
    );
  }

  Widget _skeletonCard() {
    final color = isDarkMap ? Colors.grey[700]! : Colors.grey[300]!;
    return Container(
      width: _cardWidth,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDarkMap ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDarkMap ? const Color(0xFF444444) : const Color(0xFFE0E0E0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: _thumbSize,
                height: _thumbSize,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 16,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 12,
                      width: 120,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: 12,
                      width: 80,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                height: 14,
                width: 24,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 6),
              ...List.generate(5, (_) => Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  )),
            ],
          ),
        ],
      ),
    );
  }
}
