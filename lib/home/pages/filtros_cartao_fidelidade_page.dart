import 'package:flutter/material.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';

/// Resultado ao premir "filtrar". status: 'aberto'|'concluido'|'expirado' ou null.
class FiltrosCartaoFidelidadeResult {
  final String? status;
  final Set<String> promocao;
  final Set<String> publico;

  const FiltrosCartaoFidelidadeResult({
    this.status,
    this.promocao = const {},
    this.publico = const {},
  });
}

class FiltrosCartaoFidelidadePage extends StatefulWidget {
  final String? initialStatus;
  final Set<String> initialPromocao;
  final Set<String> initialPublico;

  const FiltrosCartaoFidelidadePage({
    Key? key,
    this.initialStatus,
    this.initialPromocao = const {},
    this.initialPublico = const {},
  }) : super(key: key);

  @override
  State<FiltrosCartaoFidelidadePage> createState() =>
      _FiltrosCartaoFidelidadePageState();
}

class _FiltrosCartaoFidelidadePageState
    extends State<FiltrosCartaoFidelidadePage> {
  String? _status;
  Set<String> _promocao = {};
  Set<String> _publico = {};

  static const List<String> _opcoesPromocao = [
    '1 burguer / 1 burger simples',
    '1 menu de almoço / 1 sobremesa + café',
    '1 café / 1 café + 1 mini pastelaria',
  ];
  static const List<String> _opcoesPublico = [
    'nível 1',
    'nível 2',
    'nível 3',
    'nível 4',
    'guru',
    'prefeito',
    'influenciador',
  ];
  static const List<String> _opcoesStatus = ['aberto', 'concluído', 'expirado'];

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
    _promocao = Set<String>.from(widget.initialPromocao);
    _publico = Set<String>.from(widget.initialPublico);
  }

  bool _temConteudoSelecionado() {
    return _status != null ||
        _promocao.isNotEmpty ||
        _publico.isNotEmpty;
  }

  void _limparFiltros() {
    setState(() {
      _status = null;
      _promocao.clear();
      _publico.clear();
    });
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
          'Filtrar por',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'promoção',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _opcoesPromocao.map((v) => _FiltroChip(
                text: v,
                isSelected: _promocao.contains(v),
                onTap: () => setState(() {
                  if (_promocao.contains(v)) {
                    _promocao.remove(v);
                  } else {
                    _promocao.add(v);
                  }
                }),
              )).toList(),
            ),
            const SizedBox(height: 24),
            const Text(
              'público',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _opcoesPublico.map((v) => _FiltroChip(
                text: v,
                isSelected: _publico.contains(v),
                onTap: () => setState(() {
                  if (_publico.contains(v)) {
                    _publico.remove(v);
                  } else {
                    _publico.add(v);
                  }
                }),
              )).toList(),
            ),
            const SizedBox(height: 24),
            const Text(
              'status',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _opcoesStatus.map((v) {
                final key = v == 'concluído' ? 'concluido' : v;
                return _FiltroChip(
                  text: v,
                  isSelected: _status == key,
                  onTap: () => setState(() {
                    _status = _status == key ? null : key;
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 32),
            Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      if (_temConteudoSelecionado()) {
                        _limparFiltros();
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.black),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: Text(
                      _temConteudoSelecionado() ? 'limpar' : 'cancelar',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _temConteudoSelecionado()
                        ? () {
                            TapFeedback.tap();
                            Navigator.of(context).pop(
                              FiltrosCartaoFidelidadeResult(
                                status: _status,
                                promocao: Set.from(_promocao),
                                publico: Set.from(_publico),
                              ),
                            );
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _temConteudoSelecionado()
                          ? const Color(0xFFE0E0E0)
                          : Colors.grey[300],
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: Text(
                      'filtrar',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: _temConteudoSelecionado()
                            ? Colors.black
                            : Colors.grey[600],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Chip no estilo da página de filtros (amarelo quando selecionado, como no visual).
class _FiltroChip extends StatelessWidget {
  final String text;
  final bool isSelected;
  final VoidCallback onTap;
  static const _selectedColor = Color(0xFFFFD600);
  static const _unselectedBorder = Color(0xFFCCCCCC);
  static const _unselectedText = Color(0xFF888888);

  const _FiltroChip({
    required this.text,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? _selectedColor : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? _selectedColor : _unselectedBorder,
            width: 1,
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: isSelected ? Colors.black : _unselectedText,
          ),
        ),
      ),
    );
  }
}
