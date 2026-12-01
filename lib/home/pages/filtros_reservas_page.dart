import 'package:flutter/material.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:carris_passageiro/home/pages/resultados_filtros_page.dart';

class FiltrosReservasPage extends StatefulWidget {
  final String? periodoInicial;
  final Set<String> publicoInicial;
  final Set<String> statusInicial;
  final DateTime? dataInicioInicial;
  final DateTime? dataFimInicial;

  const FiltrosReservasPage({
    Key? key,
    this.periodoInicial,
    this.publicoInicial = const {},
    this.statusInicial = const {},
    this.dataInicioInicial,
    this.dataFimInicial,
  }) : super(key: key);

  @override
  State<FiltrosReservasPage> createState() => _FiltrosReservasPageState();
}

class _FiltrosReservasPageState extends State<FiltrosReservasPage> {
  String? _periodoSelecionado;
  Set<String> _publicoSelecionado = {};
  Set<String> _statusSelecionado = {};
  DateTime? _dataInicio;
  DateTime? _dataFim;

  @override
  void initState() {
    super.initState();
    // Inicializa com os valores recebidos
    _periodoSelecionado = widget.periodoInicial;
    _publicoSelecionado = Set<String>.from(widget.publicoInicial);
    _statusSelecionado = Set<String>.from(widget.statusInicial);
    _dataInicio = widget.dataInicioInicial;
    _dataFim = widget.dataFimInicial;
  }

  // Verifica se há algum filtro selecionado
  bool _temConteudoSelecionado() {
    return _periodoSelecionado != null ||
        _publicoSelecionado.isNotEmpty ||
        _statusSelecionado.isNotEmpty ||
        _dataInicio != null ||
        _dataFim != null;
  }

  // Limpa todos os filtros selecionados
  void _limparFiltros() {
    setState(() {
      _periodoSelecionado = null;
      _publicoSelecionado.clear();
      _statusSelecionado.clear();
      _dataInicio = null;
      _dataFim = null;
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
            // Seção Período
            const Text(
              'período',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 12),

            // Botões de período
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FiltroChip(
                  text: '7 dias anteriores',
                  isSelected: _periodoSelecionado == '7_dias_anteriores',
                  onTap: () => setState(() {
                    _periodoSelecionado =
                        _periodoSelecionado == '7_dias_anteriores'
                            ? null
                            : '7_dias_anteriores';
                  }),
                ),
                _FiltroChip(
                  text: 'próximos 7 dias',
                  isSelected: _periodoSelecionado == 'proximos_7_dias',
                  onTap: () => setState(() {
                    _periodoSelecionado =
                        _periodoSelecionado == 'proximos_7_dias'
                            ? null
                            : 'proximos_7_dias';
                  }),
                ),
                _FiltroChip(
                  text: '15 dias anteriores',
                  isSelected: _periodoSelecionado == '15_dias_anteriores',
                  onTap: () => setState(() {
                    _periodoSelecionado =
                        _periodoSelecionado == '15_dias_anteriores'
                            ? null
                            : '15_dias_anteriores';
                  }),
                ),
                _FiltroChip(
                  text: 'próximos 15 dias',
                  isSelected: _periodoSelecionado == 'proximos_15_dias',
                  onTap: () => setState(() {
                    _periodoSelecionado =
                        _periodoSelecionado == 'proximos_15_dias'
                            ? null
                            : 'proximos_15_dias';
                  }),
                ),
                _FiltroChip(
                  text: '30 dias anteriores',
                  isSelected: _periodoSelecionado == '30_dias_anteriores',
                  onTap: () => setState(() {
                    _periodoSelecionado =
                        _periodoSelecionado == '30_dias_anteriores'
                            ? null
                            : '30_dias_anteriores';
                  }),
                ),
                _FiltroChip(
                  text: 'próximos 30 dias',
                  isSelected: _periodoSelecionado == 'proximos_30_dias',
                  onTap: () => setState(() {
                    _periodoSelecionado =
                        _periodoSelecionado == 'proximos_30_dias'
                            ? null
                            : 'proximos_30_dias';
                  }),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Campos de data personalizada
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'de',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _dataInicio ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                          );
                          if (date != null) {
                            setState(() {
                              _dataInicio = date;
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            border: Border(
                                bottom: BorderSide(color: Colors.grey[400]!)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _dataInicio != null
                                    ? '${_dataInicio!.day}/${_dataInicio!.month}/${_dataInicio!.year}'
                                    : 'Selecionar data',
                                style: TextStyle(
                                  color: _dataInicio != null
                                      ? Colors.black
                                      : Colors.grey[600],
                                ),
                              ),
                              const Icon(Icons.calendar_today,
                                  size: 16, color: Colors.grey),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'até',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _dataFim ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                          );
                          if (date != null) {
                            setState(() {
                              _dataFim = date;
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            border: Border(
                                bottom: BorderSide(color: Colors.grey[400]!)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _dataFim != null
                                    ? '${_dataFim!.day}/${_dataFim!.month}/${_dataFim!.year}'
                                    : 'Selecionar data',
                                style: TextStyle(
                                  color: _dataFim != null
                                      ? Colors.black
                                      : Colors.grey[600],
                                ),
                              ),
                              const Icon(Icons.calendar_today,
                                  size: 16, color: Colors.grey),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Seção Público
            const Text(
              'público',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 12),

            // Botões de público
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FiltroChip(
                  text: 'nível 1',
                  isSelected: _publicoSelecionado.contains('nivel_1'),
                  onTap: () => setState(() {
                    if (_publicoSelecionado.contains('nivel_1')) {
                      _publicoSelecionado.remove('nivel_1');
                    } else {
                      _publicoSelecionado.add('nivel_1');
                    }
                  }),
                ),
                _FiltroChip(
                  text: 'nível 2',
                  isSelected: _publicoSelecionado.contains('nivel_2'),
                  onTap: () => setState(() {
                    if (_publicoSelecionado.contains('nivel_2')) {
                      _publicoSelecionado.remove('nivel_2');
                    } else {
                      _publicoSelecionado.add('nivel_2');
                    }
                  }),
                ),
                _FiltroChip(
                  text: 'nível 3',
                  isSelected: _publicoSelecionado.contains('nivel_3'),
                  onTap: () => setState(() {
                    if (_publicoSelecionado.contains('nivel_3')) {
                      _publicoSelecionado.remove('nivel_3');
                    } else {
                      _publicoSelecionado.add('nivel_3');
                    }
                  }),
                ),
                _FiltroChip(
                  text: 'nível 4',
                  isSelected: _publicoSelecionado.contains('nivel_4'),
                  onTap: () => setState(() {
                    if (_publicoSelecionado.contains('nivel_4')) {
                      _publicoSelecionado.remove('nivel_4');
                    } else {
                      _publicoSelecionado.add('nivel_4');
                    }
                  }),
                ),
                _FiltroChip(
                  text: 'guru',
                  isSelected: _publicoSelecionado.contains('guru'),
                  onTap: () => setState(() {
                    if (_publicoSelecionado.contains('guru')) {
                      _publicoSelecionado.remove('guru');
                    } else {
                      _publicoSelecionado.add('guru');
                    }
                  }),
                ),
                _FiltroChip(
                  text: 'prefeito',
                  isSelected: _publicoSelecionado.contains('prefeito'),
                  onTap: () => setState(() {
                    if (_publicoSelecionado.contains('prefeito')) {
                      _publicoSelecionado.remove('prefeito');
                    } else {
                      _publicoSelecionado.add('prefeito');
                    }
                  }),
                ),
                _FiltroChip(
                  text: 'influenciador',
                  isSelected: _publicoSelecionado.contains('influenciador'),
                  onTap: () => setState(() {
                    if (_publicoSelecionado.contains('influenciador')) {
                      _publicoSelecionado.remove('influenciador');
                    } else {
                      _publicoSelecionado.add('influenciador');
                    }
                  }),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Seção Status da Reserva
            const Text(
              'status da reserva',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 12),

            // Botões de status
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FiltroChip(
                  text: 'aguardando',
                  isSelected: _statusSelecionado.contains('aguardando'),
                  onTap: () => setState(() {
                    if (_statusSelecionado.contains('aguardando')) {
                      _statusSelecionado.remove('aguardando');
                    } else {
                      _statusSelecionado.add('aguardando');
                    }
                  }),
                ),
                _FiltroChip(
                  text: 'confirmada',
                  isSelected: _statusSelecionado.contains('confirmada'),
                  onTap: () => setState(() {
                    if (_statusSelecionado.contains('confirmada')) {
                      _statusSelecionado.remove('confirmada');
                    } else {
                      _statusSelecionado.add('confirmada');
                    }
                  }),
                ),
                _FiltroChip(
                  text: 'expirada',
                  isSelected: _statusSelecionado.contains('expirada'),
                  onTap: () => setState(() {
                    if (_statusSelecionado.contains('expirada')) {
                      _statusSelecionado.remove('expirada');
                    } else {
                      _statusSelecionado.add('expirada');
                    }
                  }),
                ),
                _FiltroChip(
                  text: 'cancelada',
                  isSelected: _statusSelecionado.contains('cancelada'),
                  onTap: () => setState(() {
                    if (_statusSelecionado.contains('cancelada')) {
                      _statusSelecionado.remove('cancelada');
                    } else {
                      _statusSelecionado.add('cancelada');
                    }
                  }),
                ),
                _FiltroChip(
                  text: 'concluída',
                  isSelected: _statusSelecionado.contains('concluida'),
                  onTap: () => setState(() {
                    if (_statusSelecionado.contains('concluida')) {
                      _statusSelecionado.remove('concluida');
                    } else {
                      _statusSelecionado.add('concluida');
                    }
                  }),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // Botões de ação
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
                            // Aplicar filtros e navegar para página de resultados
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => ResultadosFiltrosPage(
                                  periodo: _periodoSelecionado,
                                  publico: _publicoSelecionado,
                                  status: _statusSelecionado,
                                  dataInicio: _dataInicio,
                                  dataFim: _dataFim,
                                ),
                              ),
                            );
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _temConteudoSelecionado()
                          ? const Color(0xFFFFD600)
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

class _FiltroChip extends StatelessWidget {
  final String text;
  final bool isSelected;
  final VoidCallback onTap;
  static const _selectedColor = Color(0xFFFFE066);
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
