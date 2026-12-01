import 'package:flutter/material.dart';

class NovoHorarioAtendimentoPage extends StatefulWidget {
  final Map<String, String>? horarioParaEditar;
  final int? indexParaEditar;
  const NovoHorarioAtendimentoPage(
      {this.horarioParaEditar, this.indexParaEditar, Key? key})
      : super(key: key);

  @override
  State<NovoHorarioAtendimentoPage> createState() =>
      _NovoHorarioAtendimentoPageState();
}

class _NovoHorarioAtendimentoPageState
    extends State<NovoHorarioAtendimentoPage> {
  String _horaInicio = '08:00';
  String _horaFim = '18:00';
  String _diaSelecionado = 'segunda';
  /// true = dia encerrado (não mostra campos das/às); false = mostrar horário.
  bool _estaEncerrado = false;
  bool get _isEditando => widget.horarioParaEditar != null;

  static bool _isEncerradoValue(String? v) {
    if (v == null || v.isEmpty) return false;
    final lower = v.trim().toLowerCase();
    return lower == 'encerrado' || lower == 'fechado' || lower == 'closed';
  }

  final Map<String, String> _diasCompletos = {
    'segunda': 'Segunda-Feira',
    'terca': 'Terça-Feira',
    'quarta': 'Quarta-Feira',
    'quinta': 'Quinta-Feira',
    'sexta': 'Sexta-Feira',
    'sabado': 'Sábado',
    'domingo': 'Domingo',
    'feriados': 'Feriados',
  };

  @override
  void initState() {
    super.initState();
    if (_isEditando) {
      final inicio = widget.horarioParaEditar!['inicio']?.toString().trim() ?? '';
      _estaEncerrado = _isEncerradoValue(inicio);
      _horaInicio = widget.horarioParaEditar!['inicio'] ?? '08:00';
      _horaFim = widget.horarioParaEditar!['fim'] ?? '18:00';
      if (_estaEncerrado || _isEncerradoValue(_horaInicio)) {
        _horaInicio = '08:00';
        _horaFim = '18:00';
      }
      final diaCompleto = widget.horarioParaEditar!['dia'] ?? 'Segunda-Feira';
      _diaSelecionado = _diasCompletos.entries
          .firstWhere(
            (entry) => entry.value == diaCompleto,
            orElse: () => MapEntry('segunda', 'Segunda-Feira'),
          )
          .key;
    }
  }

  bool get _podeSalvar {
    if (_diaSelecionado.isEmpty) return false;
    if (_estaEncerrado) return true;
    return _horaInicio.isNotEmpty && _horaFim.isNotEmpty;
  }

  void _salvarHorario() {
    final horario = {
      'dia': _diasCompletos[_diaSelecionado] ?? _diaSelecionado,
      'inicio': _estaEncerrado ? 'Encerrado' : _horaInicio,
      'fim': _estaEncerrado ? '' : _horaFim,
    };
    Navigator.of(context).pop(horario);
  }

  void _excluirHorario() {
    Navigator.of(context)
        .pop({'acao': 'excluir', 'index': widget.indexParaEditar});
  }

  Future<void> _selecionarHorario(bool isInicio) async {
    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time != null) {
      setState(() {
        final hora =
            '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
        if (isInicio) {
          _horaInicio = hora;
        } else {
          _horaFim = hora;
        }
      });
    }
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
      ),
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              _isEditando
                  ? 'Editar horário de atendimento'
                  : 'Novo horário de atendimento',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('dias da semana',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _DiaChip('s', _diaSelecionado == 'segunda',
                      () => setState(() => _diaSelecionado = 'segunda')),
                  const SizedBox(width: 8),
                  _DiaChip('t', _diaSelecionado == 'terca',
                      () => setState(() => _diaSelecionado = 'terca')),
                  const SizedBox(width: 8),
                  _DiaChip('q', _diaSelecionado == 'quarta',
                      () => setState(() => _diaSelecionado = 'quarta')),
                  const SizedBox(width: 8),
                  _DiaChip('q', _diaSelecionado == 'quinta',
                      () => setState(() => _diaSelecionado = 'quinta')),
                  const SizedBox(width: 8),
                  _DiaChip('s', _diaSelecionado == 'sexta',
                      () => setState(() => _diaSelecionado = 'sexta')),
                  const SizedBox(width: 8),
                  _DiaChip('s', _diaSelecionado == 'sabado',
                      () => setState(() => _diaSelecionado = 'sabado')),
                  const SizedBox(width: 8),
                  _DiaChip('d', _diaSelecionado == 'domingo',
                      () => setState(() => _diaSelecionado = 'domingo')),
                  const SizedBox(width: 8),
                  _DiaChip('feriados', _diaSelecionado == 'feriados',
                      () => setState(() => _diaSelecionado = 'feriados')),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('horário',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            ),
            const SizedBox(height: 16),
            if (_estaEncerrado) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFBDBDBD), width: 1.2),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.block, size: 20, color: Colors.black54),
                    SizedBox(width: 10),
                    Text('Encerrado',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.black)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => setState(() {
                  _estaEncerrado = false;
                  if (_isEncerradoValue(_horaInicio) || _horaInicio.isEmpty) {
                    _horaInicio = '08:00';
                    _horaFim = '18:00';
                  }
                }),
                child: const Text('Definir horário',
                    style: TextStyle(
                        fontSize: 15,
                        color: Color(0xFF1976D2),
                        fontWeight: FontWeight.w500)),
              ),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('das', style: TextStyle(fontSize: 15)),
                  const SizedBox(width: 12),
                  _HorarioBox(_horaInicio, () => _selecionarHorario(true)),
                  const SizedBox(width: 6),
                  const Icon(Icons.access_time, size: 20, color: Colors.black54),
                  const SizedBox(width: 24),
                  const Text('às', style: TextStyle(fontSize: 15)),
                  const SizedBox(width: 12),
                  _HorarioBox(_horaFim, () => _selecionarHorario(false)),
                  const SizedBox(width: 6),
                  const Icon(Icons.access_time, size: 20, color: Colors.black54),
                ],
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => setState(() => _estaEncerrado = true),
                child: const Text('Marcar como encerrado',
                    style: TextStyle(
                        fontSize: 14,
                        color: Colors.black54,
                        fontWeight: FontWeight.w500)),
              ),
            ],
            const SizedBox(height: 32),
            if (_isEditando) ...[
              SizedBox(
                width: 260,
                child: OutlinedButton(
                  onPressed: _excluirHorario,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFBDBDBD)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('excluir',
                      style: TextStyle(fontSize: 16, color: Colors.black)),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (!_isEditando) ...[
              SizedBox(
                width: 260,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFBDBDBD)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('cancelar',
                      style: TextStyle(fontSize: 16, color: Colors.black)),
                ),
              ),
              const SizedBox(height: 16),
            ],
            SizedBox(
              width: 260,
              child: ElevatedButton(
                onPressed: _podeSalvar ? _salvarHorario : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _podeSalvar
                      ? const Color(0xFFFFD600)
                      : const Color(0xFFD9D9D9),
                  foregroundColor: Colors.black,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('salvar',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _DiaChip extends StatelessWidget {
  final String label;
  final bool selecionado;
  final VoidCallback onTap;
  const _DiaChip(this.label, this.selecionado, this.onTap, {Key? key})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selecionado ? const Color(0xFFFFD600) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFBDBDBD), width: 1.2),
        ),
        child: Text(
          label,
          style: const TextStyle(
              fontSize: 15, fontWeight: FontWeight.w500, color: Colors.black),
        ),
      ),
    );
  }
}

class _HorarioBox extends StatelessWidget {
  final String hora;
  final VoidCallback onTap;
  const _HorarioBox(this.hora, this.onTap, {Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFBDBDBD), width: 1.2),
        ),
        child: Text(
          hora,
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.w500, color: Colors.black),
        ),
      ),
    );
  }
}
