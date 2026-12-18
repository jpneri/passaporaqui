import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import 'package:carris_passageiro/api/reservas_service.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/api/api_config.dart';

class ReservaConfirmadaPage extends StatelessWidget {
  /// Dados da reserva (da listagem), incluindo latitude/longitude para o mapa.
  final Map<String, dynamic>? reserva;

  ReservaConfirmadaPage({Key? key, this.reserva}) : super(key: key);

  LatLng get _mapCenter {
    if (reserva != null) {
      final lat = reserva!['latitude'] as num?;
      final lng = reserva!['longitude'] as num?;
      if (lat != null && lng != null) return LatLng(lat.toDouble(), lng.toDouble());
    }
    return const LatLng(38.7223, -9.1393);
  }

  /// Aguardando = pode cancelar e alterar; confirmado = só cancelar.
  bool get _isAguardando =>
      (reserva?['status']?.toString().toLowerCase() ?? '') == 'aguardando';

  String _buildShareText(String nome, String data, String endereco, String numeroPessoa) {
    return 'Minha reserva\n\n'
        '$nome\n'
        'Data e hora: $data\n'
        '$numeroPessoa\n'
        'Endereço: $endereco';
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final r = reserva;
    final nome = r?['nome'] as String? ?? 'Pizzaria Lisboa';
    final data = r?['data'] as String? ?? '22 de Abril, 6 p.m, 2 pessoas';
    final endereco = r?['endereco'] as String? ?? r?['pessoa'] as String? ?? 'Rua Nova da Trindade, 18. 1200-303 Lisboa, +351 215 830 290';
    final numeroPessoa = r != null ? '${r['numero']} • ${r['pessoa'] ?? ''}' : '#1234 • Joaquim Manoel';
    final center = _mapCenter;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Fundo
          Positioned.fill(
            child: Image.asset(
              'assets/images/bg-reservas.jpg',
              fit: BoxFit.cover,
            ),
          ),
          // Gradiente branco-translúcido do topo até antes do mapa
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 140,
            child: IgnorePointer(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color.fromARGB(255, 255, 255, 255),
                      Color.fromARGB(0, 255, 255, 255),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Conteúdo principal
          SafeArea(
            child: Column(
              children: [
                // Topo customizado (fixo)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Row(
                          children: const [
                            Icon(Icons.arrow_back_ios_new,
                                color: Color(0xFF222222), size: 22),
                            SizedBox(width: 2),
                            Text(
                              'Voltar',
                              style: TextStyle(
                                color: Color(0xFF222222),
                                fontWeight: FontWeight.w400,
                                fontSize: 17,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            'Reserva Confirmada',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Image.asset(
                          'assets/icons/tabler-icon-send.png',
                          width: 24,
                          height: 24,
                          color: Color(0xFF222222),
                        ),
                        onPressed: () {
                          final shareText = _buildShareText(nome, data, endereco, numeroPessoa);
                          Share.share(shareText);
                        },
                        splashRadius: 22,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                // Conteúdo rolável (ticket + botões)
                Expanded(
                  child: SingleChildScrollView(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Ticket visual
                          Stack(
                      children: [
                        // Cartão principal com recorte
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // PARTE DE CIMA
                              Container(
                                width: width * 0.92,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(32),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Data/hora da reserva e mapa
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          top: 16, left: 16, right: 16),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            data,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 15,
                                              color: Color(0xFF333333),
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          SizedBox(
                                            height: 165,
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              child: FlutterMap(
                                                options: MapOptions(
                                                  center: center,
                                                  zoom: 15,
                                                  interactiveFlags:
                                                      InteractiveFlag.none,
                                                ),
                                                children: [
                                                  TileLayer(
                                                    urlTemplate:
                                                        ApiConfig.tileUrl,
                                                    userAgentPackageName:
                                                        'com.example.carris_passageiro',
                                                  ),
                                                  MarkerLayer(
                                                    markers: [
                                                      Marker(
                                                        width: 40.0,
                                                        height: 40.0,
                                                        point: center,
                                                        child: const Icon(
                                                            Icons.location_on,
                                                            color: Colors.red,
                                                            size: 32),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.end,
                                            children: [
                                              Image.asset(
                                                'assets/images/passaporaqui.png',
                                                height: 36,
                                                fit: BoxFit.contain,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 0),
                                    // Paradas
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          _paradaInfo(
                                              'R. João Cachoeiras',
                                              ['166', '348D', '362C'],
                                              '200 metros'),
                                          const SizedBox(height: 4),
                                          _paradaInfo('R. Joaquim Floriano',
                                              ['162', '322C'], '180 metros',
                                              icone: Icons.directions_walk),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                  ],
                                ),
                              ),
                              LinhaPontilhadaPreta(width: 300, thickness: 2),
                              // PARTE DE BAIXO (vidro fosco com blur que se mantém ao scrollar)
                              ClipRRect(
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(32),
                                  topRight: Radius.circular(32),
                                  bottomLeft: Radius.circular(32),
                                  bottomRight: Radius.circular(32),
                                ),
                                child: BackdropFilter(
                                  filter: ui.ImageFilter.blur(
                                      sigmaX: 12, sigmaY: 12),
                                  child: Container(
                                    width: width * 0.92,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.25),
                                      borderRadius: BorderRadius.circular(32),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20, vertical: 16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Text(
                                          nome,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 19,
                                            color: Colors.black,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          data,
                                          style: const TextStyle(
                                              fontSize: 15,
                                              color: Colors.black),
                                          textAlign: TextAlign.center,
                                        ),
                                        SizedBox(height: 2),
                                        Text(
                                          endereco,
                                          style: const TextStyle(
                                              fontSize: 16.23,
                                              color: Colors.black),
                                          textAlign: TextAlign.center,
                                        ),
                                        SizedBox(height: 10),
                                        SizedBox(height: 6),
                                        Text(
                                          numeroPessoa,
                                          style: const TextStyle(
                                              fontSize: 15,
                                              color: Colors.black,
                                              fontWeight: FontWeight.w700),
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                          // Botões: aguardando = cancelar + alterar; confirmado = só cancelar
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                          color: Color(0xFFE0E0E0), width: 1.2),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.06),
                                          blurRadius: 6,
                                          offset: Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(14),
                                        onTap: () async {
                                          final confirm = await showDialog<bool>(
                                            context: context,
                                            builder: (context) => AlertDialog(
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(18),
                                              ),
                                              title: const Text(
                                                'Confirma o cancelamento?',
                                                style: TextStyle(
                                                    fontWeight: FontWeight.bold),
                                              ),
                                              content: const Text(
                                                  'Tem certeza que deseja cancelar esta reserva?'),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.of(context).pop(false),
                                                  child: const Text('Voltar'),
                                                ),
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.of(context).pop(true),
                                                  child: const Text('Sim'),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (confirm != true || reserva == null) return;
                                          final id = reserva!['id'];
                                          final idInt = id is int ? id : int.tryParse(id?.toString() ?? '');
                                          if (idInt == null) return;
                                          final prefs = PreferencesService();
                                          final res = await ReservasService(prefs).cancelarReserva(idInt);
                                          if (!context.mounted) return;
                                          if (res.success) {
                                            Navigator.of(context).pop(true);
                                          } else {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text(res.errorMessage ?? 'Erro ao cancelar.'),
                                                backgroundColor: Colors.red[700],
                                              ),
                                            );
                                          }
                                        },
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Container(
                                              width: 24,
                                              height: 24,
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                    color: Color(0xFFBDBDBD), width: 1.2),
                                              ),
                                              child: Padding(
                                                padding: const EdgeInsets.all(3.5),
                                                child: Image.asset(
                                                  'assets/icons/tabler-icon-clock-x.png',
                                                  fit: BoxFit.contain,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            const Text(
                                              'cancelar',
                                              style: TextStyle(
                                                color: Colors.black,
                                                fontWeight: FontWeight.w600,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (_isAguardando) ...[
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Container(
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: Color(0xFFFFD600),
                                        borderRadius: BorderRadius.circular(14),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.06),
                                            blurRadius: 6,
                                            offset: Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(14),
                                          onTap: () {
                                            showModalBottomSheet<void>(
                                              context: context,
                                              isScrollControlled: true,
                                              backgroundColor: Colors.transparent,
                                              builder: (ctx) => AlterarReservaBottomSheet(
                                                reserva: reserva!,
                                                onSuccess: () {
                                                  Navigator.of(ctx).pop();
                                                  Navigator.of(context).pop(true);
                                                },
                                              ),
                                            );
                                          },
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              const Text(
                                                'alterar',
                                                style: TextStyle(
                                                  color: Colors.black,
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 16,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              const Icon(Icons.chevron_right_rounded,
                                                  size: 26, color: Colors.black),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet para alterar reserva — mesmo visual que o de criar reserva. Chama PATCH /api/v1/reservas/{id}.
class AlterarReservaBottomSheet extends StatefulWidget {
  final Map<String, dynamic> reserva;
  final VoidCallback onSuccess;

  const AlterarReservaBottomSheet({Key? key, required this.reserva, required this.onSuccess}) : super(key: key);

  @override
  State<AlterarReservaBottomSheet> createState() => _AlterarReservaBottomSheetState();
}

class _DataHoraOption {
  final DateTime date;
  final String label;
  _DataHoraOption({required this.date, required this.label});
}

class _AlterarReservaBottomSheetState extends State<AlterarReservaBottomSheet> {
  static const double _pickerHeight = 120;
  static const double _pickerItemExtent = 44;

  late List<_DataHoraOption> _datas;
  late List<String> _horas;
  late List<String> _pessoasOptions;
  late int _selectedDataIndex;
  late int _selectedHoraIndex;
  late int _selectedPessoasIndex;
  final _nomeController = TextEditingController();
  final _contactoController = TextEditingController();
  bool _isEnviando = false;

  static String _weekdayAbbrev(int w) {
    const ab = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
    return ab[w - 1];
  }

  static bool _isToday(DateTime d) {
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  static bool _horaIsAtLeast30MinFromNow(String hora) {
    final parts = hora.split(':');
    if (parts.length < 2) return true;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    final now = DateTime.now();
    final then = DateTime(now.year, now.month, now.day, h, m);
    return then.difference(now).inMinutes >= 30;
  }

  List<String> get _horasDisponiveis {
    if (_datas.isEmpty) return _horas;
    final selectedDate = _datas[_selectedDataIndex].date;
    if (!_isToday(selectedDate)) return _horas;
    final list = _horas.where((h) => _horaIsAtLeast30MinFromNow(h)).toList();
    return list.isEmpty ? _horas : list;
  }

  @override
  void initState() {
    super.initState();
    _buildDatasHoras();
    _selectInitial();
  }

  void _buildDatasHoras() {
    final now = DateTime.now();
    _datas = [];
    for (var i = 0; i <= 14; i++) {
      final dt = now.add(Duration(days: i));
      _datas.add(_DataHoraOption(date: dt, label: '${_weekdayAbbrev(dt.weekday)} ${dt.day}/${dt.month}'));
    }
    _horas = [];
    for (var h = 9; h <= 21; h++) {
      for (var m = 0; m < 60; m += 30) {
        if (h == 21 && m > 0) break;
        _horas.add('${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}');
      }
    }
    _pessoasOptions = List.generate(9, (i) => i == 0 ? '1 pessoa' : '${i + 1} pessoas');
  }

  void _selectInitial() {
    final dataStr = widget.reserva['data_reserva']?.toString() ?? '';
    final horaStr = widget.reserva['hora_reserva']?.toString() ?? '';
    final horaMatch = horaStr.length >= 5 ? horaStr.substring(0, 5) : horaStr;
    _selectedDataIndex = 0;
    for (var i = 0; i < _datas.length; i++) {
      final d = _datas[i].date;
      final s = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      if (s == dataStr) { _selectedDataIndex = i; break; }
    }

    final selectedDate = _datas[_selectedDataIndex].date;
    final list = _isToday(selectedDate)
        ? _horas.where((h) => _horaIsAtLeast30MinFromNow(h)).toList()
        : _horas;
    _selectedHoraIndex = 0;
    if (_isToday(selectedDate) && list.isNotEmpty) {
      for (var i = 0; i < list.length; i++) {
        if (list[i] == horaMatch) { _selectedHoraIndex = i; break; }
      }
    } else {
      for (var i = 0; i < _horas.length; i++) {
        if (_horas[i] == horaMatch) { _selectedHoraIndex = i; break; }
      }
    }
    _selectedPessoasIndex = 0;
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _contactoController.dispose();
    super.dispose();
  }

  Future<void> _onGuardar() async {
    final nome = _nomeController.text.trim();
    final contacto = _contactoController.text.trim();
    if (nome.isEmpty || contacto.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Preencha nome e contacto.')));
      return;
    }
    final id = widget.reserva['id'];
    final idInt = id is int ? id : int.tryParse(id?.toString() ?? '');
    if (idInt == null) return;
    final dataOpt = _datas[_selectedDataIndex];
    final dataApi = '${dataOpt.date.year}-${dataOpt.date.month.toString().padLeft(2, '0')}-${dataOpt.date.day.toString().padLeft(2, '0')}';
    final horasList = _horasDisponiveis;
    final horaIndex = _selectedHoraIndex.clamp(0, horasList.length - 1);
    final horaStr = horasList[horaIndex];
    final numeroPessoas = _selectedPessoasIndex + 1;

    setState(() => _isEnviando = true);
    final prefs = PreferencesService();
    final res = await ReservasService(prefs).atualizarReserva(
      id: idInt,
      data: dataApi,
      hora: horaStr,
      numeroPessoas: numeroPessoas,
      nomeResponsavel: nome,
      contactoResponsavel: contacto,
    );
    if (!mounted) return;
    setState(() => _isEnviando = false);
    if (res.success) {
      widget.onSuccess();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.errorMessage ?? 'Erro ao atualizar.'), backgroundColor: Colors.red[700]),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final nomeEst = widget.reserva['nome'] as String? ?? 'Reserva';
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: EdgeInsets.only(left: 20, right: 20, top: 12, bottom: MediaQuery.of(context).padding.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Text('$nomeEst • Alterar reserva', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 20, color: Color(0xFF212121))),
            const SizedBox(height: 12),
            Divider(height: 1, thickness: 0.8, color: Colors.grey[350]),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(child: Text('data', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: Color(0xFF616161), fontWeight: FontWeight.w500))),
                const Expanded(child: Text('hora', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: Color(0xFF616161), fontWeight: FontWeight.w500))),
                const Expanded(child: Text('nº de pessoas', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: Color(0xFF616161), fontWeight: FontWeight.w500))),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: _pickerHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: (_pickerHeight - _pickerItemExtent) / 2,
                    height: _pickerItemExtent,
                    child: Container(decoration: BoxDecoration(color: const Color(0xFFEEEEEE), borderRadius: BorderRadius.circular(10))),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: ListWheelScrollView.useDelegate(
                          itemExtent: _pickerItemExtent,
                          diameterRatio: 1.2,
                          physics: const FixedExtentScrollPhysics(),
                          onSelectedItemChanged: (i) => setState(() {
                                _selectedDataIndex = i;
                                final list = _horasDisponiveis;
                                _selectedHoraIndex = _selectedHoraIndex.clamp(0, list.length - 1);
                              }),
                          childDelegate: ListWheelChildBuilderDelegate(
                            childCount: _datas.length,
                            builder: (context, index) {
                              final selected = index == _selectedDataIndex;
                              return Center(
                                child: Text(_datas[index].label, style: TextStyle(fontSize: 16, color: selected ? const Color(0xFF212121) : Colors.grey[400], fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ListWheelScrollView.useDelegate(
                          itemExtent: _pickerItemExtent,
                          diameterRatio: 1.2,
                          physics: const FixedExtentScrollPhysics(),
                          onSelectedItemChanged: (i) => setState(() => _selectedHoraIndex = i),
                          childDelegate: ListWheelChildBuilderDelegate(
                            childCount: _horasDisponiveis.length,
                            builder: (context, index) {
                              final selected = index == _selectedHoraIndex;
                              return Center(
                                child: Text(_horasDisponiveis[index], style: TextStyle(fontSize: 16, color: selected ? const Color(0xFF212121) : Colors.grey[400], fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ListWheelScrollView.useDelegate(
                          itemExtent: _pickerItemExtent,
                          diameterRatio: 1.2,
                          physics: const FixedExtentScrollPhysics(),
                          onSelectedItemChanged: (i) => setState(() => _selectedPessoasIndex = i),
                          childDelegate: ListWheelChildBuilderDelegate(
                            childCount: _pessoasOptions.length,
                            builder: (context, index) {
                              final selected = index == _selectedPessoasIndex;
                              return Center(
                                child: Text(_pessoasOptions[index], style: TextStyle(fontSize: 15, color: selected ? const Color(0xFF212121) : Colors.grey[400], fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _nomeController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Nome do responsável pela reserva *',
                floatingLabelBehavior: FloatingLabelBehavior.always,
                labelStyle: const TextStyle(fontSize: 14, color: Color(0xFF424242), fontWeight: FontWeight.w600),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE0E0E0))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE0E0E0))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFB38600), width: 1.5)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              ),
              style: const TextStyle(fontSize: 16, color: Color(0xFF212121)),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _contactoController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Contacto do responsável pela reserva *',
                floatingLabelBehavior: FloatingLabelBehavior.always,
                labelStyle: const TextStyle(fontSize: 14, color: Color(0xFF424242), fontWeight: FontWeight.w600),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE0E0E0))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE0E0E0))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFB38600), width: 1.5)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              ),
              keyboardType: TextInputType.phone,
              style: const TextStyle(fontSize: 16, color: Color(0xFF212121)),
            ),
            const SizedBox(height: 24),
            Builder(
              builder: (context) {
                final canGuardar = _nomeController.text.trim().isNotEmpty && _contactoController.text.trim().isNotEmpty && !_isEnviando;
                return SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: canGuardar ? _onGuardar : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: canGuardar ? const Color(0xFFFFD600) : Colors.grey[400],
                      foregroundColor: Colors.black,
                      disabledBackgroundColor: Colors.grey[400],
                      disabledForegroundColor: Colors.grey[600],
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isEnviando
                        ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black54))
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('guardar', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward, size: 22),
                            ],
                          ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// Recorte do ticket
class TicketClipper extends CustomClipper<ui.Path> {
  @override
  ui.Path getClip(Size size) {
    const radius = 32.0;
    final path = ui.Path();
    path.moveTo(0, 0);
    path.lineTo(0, size.height - radius);
    path.quadraticBezierTo(0, size.height, radius, size.height);
    path.lineTo(size.width - radius, size.height);
    path.quadraticBezierTo(
        size.width, size.height, size.width, size.height - radius);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<ui.Path> oldClipper) => false;
}

// Widget para paradas
Widget _paradaInfo(String rua, List<String> linhas, String distancia,
    {IconData icone = Icons.directions_bus}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rua,
          style: const TextStyle(
            color: Color(0xFF757575),
            fontWeight: FontWeight.w500,
            fontSize: 17,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            // Ícone de ônibus sempre antes das linhas
            SizedBox(
              height: 24,
              width: 24,
              child: Center(
                child:
                    Icon(Icons.directions_bus, size: 22, color: Colors.black),
              ),
            ),
            ...linhas.map((l) => Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child: SizedBox(
                    height: 24,
                    child: _LinhaChip(text: l),
                  ),
                )),
            // Ícone de '>'
            SizedBox(
              height: 24,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(Icons.chevron_right, size: 20, color: Color(0xFFBDBDBD)),
                  const SizedBox(width: 2),
                  Icon(Icons.directions_walk, size: 20, color: Colors.black),
                  const SizedBox(width: 2),
                  Align(
                    alignment: Alignment.center,
                    child: Text(
                      distancia,
                      style: const TextStyle(
                        color: Color(0xFF757575),
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _LinhaChip extends StatelessWidget {
  final String text;
  const _LinhaChip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFFFD600),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.w700,
          fontSize: 14,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

// Widget para código de barras fake
class _BarCodeWidget extends StatelessWidget {
  const _BarCodeWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Container(
        height: 48,
        width: double.infinity,
        child: CustomPaint(
          painter: _BarcodePainter(),
        ),
      ),
    );
  }
}

class _BarcodePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF000000)
      ..strokeWidth = 2;
    final barCount = 48;
    final barWidth = size.width / (barCount * 1.5);
    for (int i = 0; i < barCount; i++) {
      final x = i * barWidth * 1.2;
      final isThick = i % 3 == 0;
      paint.strokeWidth = isThick ? 3.2 : 1.2;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class LinhaPontilhadaPreta extends StatelessWidget {
  final double width;
  final double thickness;
  const LinhaPontilhadaPreta(
      {Key? key, required this.width, this.thickness = 3})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: width,
        height: thickness + 2,
        child: CustomPaint(
          painter: _LinhaPontilhadaPainter(thickness: thickness),
        ),
      ),
    );
  }
}

class _LinhaPontilhadaPainter extends CustomPainter {
  final double thickness;
  _LinhaPontilhadaPainter({required this.thickness});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = thickness
      ..style = PaintingStyle.stroke;
    const dashWidth = 8.0;
    const dashSpace = 6.0;
    double startX = 0;
    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, size.height / 2),
        Offset((startX + dashWidth).clamp(0, size.width), size.height / 2),
        paint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class TicketInvertedClipper extends CustomClipper<ui.Path> {
  @override
  ui.Path getClip(Size size) {
    const double radius = 80;
    const double cutRadius = 40;
    final path = ui.Path();
    // Topo reto com cantos arredondados
    path.moveTo(0, radius);
    path.quadraticBezierTo(0, 0, radius, 0);
    path.lineTo(size.width - radius, 0);
    path.quadraticBezierTo(size.width, 0, size.width, radius);
    // Laterais retas até a altura do recorte
    path.lineTo(size.width, size.height - cutRadius);
    // Recorte invertido à direita embaixo
    path.arcToPoint(
      ui.Offset(size.width, size.height),
      radius: ui.Radius.circular(cutRadius),
      clockwise: false,
    );
    // Linha reta até a esquerda
    path.lineTo(0, size.height);
    // Recorte invertido à esquerda embaixo
    path.arcToPoint(
      ui.Offset(0, size.height - cutRadius),
      radius: ui.Radius.circular(cutRadius),
      clockwise: false,
    );
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<ui.Path> oldClipper) => false;
}
