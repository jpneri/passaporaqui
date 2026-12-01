import 'package:flutter/material.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';

class FiltrosPage extends StatefulWidget {
  final int? initialTipoNovidade;
  final List<int>? initialCategoria;
  final List<bool>? initialOutros;
  const FiltrosPage({Key? key, this.initialTipoNovidade, this.initialCategoria, this.initialOutros}) : super(key: key);

  @override
  State<FiltrosPage> createState() => _FiltrosPageState();
}

class _FiltrosPageState extends State<FiltrosPage> {
  late int tipoNovidade;
  late List<int> categoria;
  late List<bool> outros;

  final tiposNovidade = ['todas', 'beneficios', 'eventos'];
  final categorias = [
    'todas', 'portuguesa', 'italiana', 'brasileira',
    'japonesa', 'chinesa', 'fast food', 'indiana',
    'vegetariana', 'pequeno-almoço', 'mexicana',
    'doces', 'pastelaria',
  ];
  final outrosFiltros = [
    'aberto agora',
    'aceita reserva',
    'com beneficios para mim',
  ];

  @override
  void initState() {
    super.initState();
    tipoNovidade = widget.initialTipoNovidade ?? 0;
    categoria = List<int>.from(widget.initialCategoria ?? []);
    outros = List<bool>.from(widget.initialOutros ?? [false, false, false]);
    
    // Se não há categorias selecionadas, pré-selecionar "todas"
    if (categoria.isEmpty) {
      categoria.add(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Não contar "todas" (índice 0) como categoria selecionada
    final categoriasSelecionadas = categoria.where((cat) => cat != 0).toList();
    final isFiltrarAtivo =
        tipoNovidade != 0 || categoriasSelecionadas.isNotEmpty || outros.any((v) => v);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              const Text('Filtrar por', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 17)),
              const SizedBox(height: 18),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('tipo de novidades', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: List.generate(tiposNovidade.length, (i) {
                          final selected = tipoNovidade == i;
                          return ChoiceChip(
                            label: Text(
                              tiposNovidade[i],
                              style: TextStyle(
                                color: selected ? Colors.black : Color(0xFF222222),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            selected: selected,
                            selectedColor: Color(0xFFFFD600),
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(color: selected ? Color(0xFFFFD600) : Color(0xFFBDBDBD)),
                            ),
                            onSelected: (_) => setState(() => tipoNovidade = i),
                            showCheckmark: false,
                            padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
                          );
                        }),
                      ),
                      const SizedBox(height: 18),
                      const Text('categoria', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: List.generate(categorias.length, (i) {
                          final selected = categoria.contains(i);
                          return ChoiceChip(
                            label: Text(
                              categorias[i],
                              style: TextStyle(
                                color: selected ? Colors.black : const Color(0xFF222222),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            selected: selected,
                            selectedColor: const Color(0xFFFFD600),
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(color: selected ? const Color(0xFFFFD600) : const Color(0xFFBDBDBD)),
                            ),
                            onSelected: (_) {
                              setState(() {
                                if (i == 0) {
                                  categoria
                                    ..clear()
                                    ..add(0);
                                } else if (selected) {
                                  categoria.remove(i);
                                  if (categoria.isEmpty) {
                                    categoria.add(0);
                                  }
                                } else {
                                  categoria.remove(0);
                                  categoria.add(i);
                                }
                              });
                            },
                            showCheckmark: false,
                            padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
                          );
                        }),
                      ),
                      const SizedBox(height: 18),
                      const Text('outros', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: List.generate(outrosFiltros.length, (i) {
                          final selected = outros[i];
                          return ChoiceChip(
                            label: Text(
                              outrosFiltros[i],
                              style: TextStyle(
                                color: selected ? Colors.black : Color(0xFF222222),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            selected: selected,
                            selectedColor: Color(0xFFFFD600),
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(color: selected ? Color(0xFFFFD600) : Color(0xFFBDBDBD)),
                            ),
                            onSelected: (_) => setState(() => outros[i] = !outros[i]),
                            showCheckmark: false,
                            padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
                          );
                        }),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewPadding.bottom + 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: SizedBox(
                        width: 242,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF6A7278)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            backgroundColor: Colors.white,
                          ),
                          child: const Text('cancelar', style: TextStyle(color: Color(0xFF6A7278), fontWeight: FontWeight.w500, fontSize: 16)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (isFiltrarAtivo) ...[
                      Center(
                        child: SizedBox(
                          width: 242,
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.of(context).pop({
                                'limpar': true,
                              });
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.black, width: 1),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              backgroundColor: Colors.white,
                            ),
                            child: const Text('limpar', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w500, fontSize: 16)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Center(
                      child: SizedBox(
                        width: 242,
                        child: ElevatedButton(
                          onPressed: isFiltrarAtivo
                              ? () {
                                  TapFeedback.tap();
                                  Navigator.of(context).pop({
                                    'limpar': false,
                                    'tipoNovidade': tipoNovidade,
                                    'categoria': categoria,
                                    'outros': outros,
                                  });
                                }
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isFiltrarAtivo ? Color(0xFFFFD600) : Color(0xFFF2F2F2),
                            foregroundColor: isFiltrarAtivo ? Colors.black : Color(0xFFBDBDBD),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            elevation: 0,
                          ),
                          child: const Text('aplicar', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 16)),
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
    );
  }
} 