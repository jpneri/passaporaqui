import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class FiltroMapas extends StatefulWidget {
  /// Valores já selecionados ao reabrir o filtro (ex.: após aplicar).
  final Set<String>? initialSelecionados;

  const FiltroMapas({Key? key, this.initialSelecionados}) : super(key: key);

  @override
  State<FiltroMapas> createState() => _FiltroMapasState();
}

class _FiltroMapasState extends State<FiltroMapas> {
  // Estado dos filtros
  late final Set<String> selecionados;

  @override
  void initState() {
    super.initState();
    selecionados = Set.from(widget.initialSelecionados ?? {});
  }

  void _toggle(String label) {
    setState(() {
      if (selecionados.contains(label)) {
        selecionados.remove(label);
      } else {
        selecionados.add(label);
      }
    });
  }

  static const _grupos = {
    'categoria': [
      'todas',
      'portuguesa',
      'italiana',
      'brasileira',
      'japonesa',
      'chinesa',
      'fast food',
      'indiana',
      'vegetariana',
      'pequeno-almoço',
      'mexicana',
      'doces',
      'pastelaria'
    ],
    'regiao': [
      'perto de mim',
      'alcochete',
      'almada',
      'amadora',
      'barreiro',
      'cascais',
      'lisboa',
      'loures',
      'mafra',
      'moita',
      'montijo',
      'odivelas',
      'oeiras',
      'palmela',
      'seixal',
      'sesimbra',
      'setúbal',
      'sintra',
      'vila franca de xira'
    ]
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text(
                      'Filtrar por',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      FontAwesomeIcons.xmark,
                      size: 20,
                      color: Colors.black87,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FiltroSection(
                      title: '',
                      children: [
                        _FiltroChip(
                          label: 'aberto agora',
                          selected: selecionados.contains('aberto agora'),
                          onTap: () => _toggle('aberto agora'),
                        ),
                        _FiltroChip(
                          label: 'aceita reserva',
                          selected: selecionados.contains('aceita reserva'),
                          onTap: () => _toggle('aceita reserva'),
                        ),
                        _FiltroChip(
                          label: 'com benefícios para mim',
                          selected:
                              selecionados.contains('com benefícios para mim'),
                          onTap: () => _toggle('com benefícios para mim'),
                        ),
                      ],
                    ),
                    _FiltroSection(
                      title: 'comodidades',
                      children: [
                        _FiltroChip(
                            label: 'pet friendly',
                            selected: selecionados.contains('pet friendly'),
                            onTap: () => _toggle('pet friendly')),
                        _FiltroChip(
                            label: 'opções veganas',
                            selected: selecionados.contains('opções veganas'),
                            onTap: () => _toggle('opções veganas')),
                        _FiltroChip(
                            label: 'opções vegetarianas',
                            selected:
                                selecionados.contains('opções vegetarianas'),
                            onTap: () => _toggle('opções vegetarianas')),
                        _FiltroChip(
                            label: 'opções sem glúten',
                            selected:
                                selecionados.contains('opções sem glúten'),
                            onTap: () => _toggle('opções sem glúten')),
                        _FiltroChip(
                            label: 'opções sem lactose',
                            selected:
                                selecionados.contains('opções sem lactose'),
                            onTap: () => _toggle('opções sem lactose')),
                      ],
                    ),
                    _FiltroSection(
                      title: 'categoria',
                      children: [
                        _FiltroChip(
                            label: 'todas',
                            selected: selecionados.contains('todas'),
                            color: Color(0xFFFFEB3B),
                            onTap: () => _toggle('todas')),
                        _FiltroChip(
                            label: 'portuguesa',
                            selected: selecionados.contains('portuguesa'),
                            onTap: () => _toggle('portuguesa')),
                        _FiltroChip(
                            label: 'italiana',
                            selected: selecionados.contains('italiana'),
                            onTap: () => _toggle('italiana')),
                        _FiltroChip(
                            label: 'brasileira',
                            selected: selecionados.contains('brasileira'),
                            onTap: () => _toggle('brasileira')),
                        _FiltroChip(
                            label: 'japonesa',
                            selected: selecionados.contains('japonesa'),
                            onTap: () => _toggle('japonesa')),
                        _FiltroChip(
                            label: 'chinesa',
                            selected: selecionados.contains('chinesa'),
                            onTap: () => _toggle('chinesa')),
                        _FiltroChip(
                            label: 'fast food',
                            selected: selecionados.contains('fast food'),
                            onTap: () => _toggle('fast food')),
                        _FiltroChip(
                            label: 'indiana',
                            selected: selecionados.contains('indiana'),
                            onTap: () => _toggle('indiana')),
                        _FiltroChip(
                            label: 'vegetariana',
                            selected: selecionados.contains('vegetariana'),
                            onTap: () => _toggle('vegetariana')),
                        _FiltroChip(
                            label: 'pequeno-almoço',
                            selected: selecionados.contains('pequeno-almoço'),
                            onTap: () => _toggle('pequeno-almoço')),
                        _FiltroChip(
                            label: 'mexicana',
                            selected: selecionados.contains('mexicana'),
                            onTap: () => _toggle('mexicana')),
                        _FiltroChip(
                            label: 'doces',
                            selected: selecionados.contains('doces'),
                            onTap: () => _toggle('doces')),
                        _FiltroChip(
                            label: 'pastelaria',
                            selected: selecionados.contains('pastelaria'),
                            onTap: () => _toggle('pastelaria')),
                      ],
                    ),
                    _FiltroSection(
                      title: 'distância e região',
                      children: [
                        _FiltroChip(
                            label: 'perto de mim',
                            selected: selecionados.contains('perto de mim'),
                            color: Color(0xFFFFEB3B),
                            onTap: () => _toggle('perto de mim')),
                        _FiltroChip(
                            label: 'alcochete',
                            selected: selecionados.contains('alcochete'),
                            onTap: () => _toggle('alcochete')),
                        _FiltroChip(
                            label: 'almada',
                            selected: selecionados.contains('almada'),
                            onTap: () => _toggle('almada')),
                        _FiltroChip(
                            label: 'amadora',
                            selected: selecionados.contains('amadora'),
                            onTap: () => _toggle('amadora')),
                        _FiltroChip(
                            label: 'barreiro',
                            selected: selecionados.contains('barreiro'),
                            onTap: () => _toggle('barreiro')),
                        _FiltroChip(
                            label: 'cascais',
                            selected: selecionados.contains('cascais'),
                            onTap: () => _toggle('cascais')),
                        _FiltroChip(
                            label: 'lisboa',
                            selected: selecionados.contains('lisboa'),
                            onTap: () => _toggle('lisboa')),
                        _FiltroChip(
                            label: 'loures',
                            selected: selecionados.contains('loures'),
                            onTap: () => _toggle('loures')),
                        _FiltroChip(
                            label: 'mafra',
                            selected: selecionados.contains('mafra'),
                            onTap: () => _toggle('mafra')),
                        _FiltroChip(
                            label: 'moita',
                            selected: selecionados.contains('moita'),
                            onTap: () => _toggle('moita')),
                        _FiltroChip(
                            label: 'montijo',
                            selected: selecionados.contains('montijo'),
                            onTap: () => _toggle('montijo')),
                        _FiltroChip(
                            label: 'odivelas',
                            selected: selecionados.contains('odivelas'),
                            onTap: () => _toggle('odivelas')),
                        _FiltroChip(
                            label: 'oeiras',
                            selected: selecionados.contains('oeiras'),
                            onTap: () => _toggle('oeiras')),
                        _FiltroChip(
                            label: 'palmela',
                            selected: selecionados.contains('palmela'),
                            onTap: () => _toggle('palmela')),
                        _FiltroChip(
                            label: 'seixal',
                            selected: selecionados.contains('seixal'),
                            onTap: () => _toggle('seixal')),
                        _FiltroChip(
                            label: 'sesimbra',
                            selected: selecionados.contains('sesimbra'),
                            onTap: () => _toggle('sesimbra')),
                        _FiltroChip(
                            label: 'setúbal',
                            selected: selecionados.contains('setúbal'),
                            onTap: () => _toggle('setúbal')),
                        _FiltroChip(
                            label: 'sintra',
                            selected: selecionados.contains('sintra'),
                            onTap: () => _toggle('sintra')),
                        _FiltroChip(
                            label: 'vila franca de xira',
                            selected:
                                selecionados.contains('vila franca de xira'),
                            onTap: () => _toggle('vila franca de xira')),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            Column(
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
                      child: const Text('cancelar',
                          style: TextStyle(
                              color: Color(0xFF6A7278),
                              fontWeight: FontWeight.w500,
                              fontSize: 16)),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: SizedBox(
                    width: 242,
                    child: ElevatedButton(
                      onPressed: selecionados.isNotEmpty
                          ? () =>
                              Navigator.of(context).pop(selecionados.toSet())
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: selecionados.isNotEmpty
                            ? Color(0xFFFFD600)
                            : Color(0xFFF2F2F2),
                        foregroundColor: selecionados.isNotEmpty
                            ? Colors.black
                            : Color(0xFFBDBDBD),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                      ),
                      child: const Text('aplicar',
                          style: TextStyle(
                              fontWeight: FontWeight.w500, fontSize: 16)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _FiltroSection extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _FiltroSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 15,
                  color: Colors.black87,
                ),
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: children,
          ),
        ],
      ),
    );
  }
}

class _FiltroChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color? color;
  final VoidCallback? onTap;
  const _FiltroChip(
      {required this.label, this.selected = false, this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? (color ?? Color(0xFFFFEB3B)) : Colors.transparent,
          border: Border.all(
              color: selected
                  ? (color ?? Color(0xFFFFEB3B)!)
                  : const Color(0xFFE0E0E0)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 15,
            color: selected ? Colors.black : Colors.black87,
          ),
        ),
      ),
    );
  }
}
