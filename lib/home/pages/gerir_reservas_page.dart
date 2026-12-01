import 'package:flutter/material.dart';
import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/api/reservas_service.dart';
import 'package:carris_passageiro/home/pages/filtros_reservas_page.dart';
import 'package:carris_passageiro/home/pages/gerente_ativo_detalhe_page.dart';
import 'package:carris_passageiro/services/preferences_service.dart';

class GerirReservasPage extends StatefulWidget {
  const GerirReservasPage({Key? key}) : super(key: key);

  @override
  State<GerirReservasPage> createState() => _GerirReservasPageState();
}

class _GerirReservasPageState extends State<GerirReservasPage> {
  List<Map<String, dynamic>>? _reservas;
  String? _error;
  Set<int> _reservasExpandidas = {};
  static const List<String> _monthNames = [
    'Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun',
    'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez',
  ];

  @override
  void initState() {
    super.initState();
    _carregarReservas();
  }

  Future<void> _carregarReservas() async {
    setState(() {
      _reservas = null;
      _error = null;
    });
    final prefs = PreferencesService();
    await prefs.init();
    final estabService = EstabelecimentosService(prefs);
    final reservasService = ReservasService(prefs);
    final meusEstab = await estabService.getMeusEstabelecimentos();
    if (!mounted) return;
    if (meusEstab.isEmpty) {
      setState(() {
        _reservas = [];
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
      final list = await reservasService.listarReservasDoEstabelecimento(idInt);
      if (!mounted) return;
      if (list != null) {
        final nomeEstab = e['nome']?.toString() ?? '—';
        final fotoEstab = e['foto_principal'] ?? e['foto'] ?? e['imagem'] ?? e['foto_url'];
        final fotoEstabStr = fotoEstab?.toString().trim();
        for (final r in list) {
          todas.add({
            ...r,
            '_estabelecimento_nome': nomeEstab,
            '_estabelecimento_foto': (fotoEstabStr != null && fotoEstabStr.isNotEmpty) ? fotoEstabStr : null,
          });
        }
      }
    }
    setState(() => _reservas = todas);
  }

  static String _formatDataHora(String dataStr, String horaStr) {
    if (dataStr.isEmpty) return '—';
    final parts = dataStr.split('-');
    if (parts.length < 3) return dataStr;
    final d = parts[2];
    final m = int.tryParse(parts[1]) ?? 0;
    final y = parts[0];
    final monthName = m >= 1 && m <= 12 ? _monthNames[m - 1] : '';
    if (horaStr.length >= 5) horaStr = horaStr.substring(0, 5);
    return '$d $monthName $y, $horaStr';
  }

  static ({String label, String icon, Color color}) _statusInfo(String? status) {
    switch (status?.toLowerCase()) {
      case 'aguardando':
        return (label: 'Aguardando', icon: 'assets/icons/tabler-icon-clock-pause.png', color: Color(0xFFFFD600));
      case 'confirmado':
        return (label: 'Confirmada', icon: 'assets/icons/tabler-icon-checks.png', color: Colors.green);
      case 'cancelado':
        return (label: 'Cancelada', icon: 'assets/icons/tabler-icon-calendar-off.png', color: Colors.red);
      default:
        return (label: status ?? '—', icon: 'assets/icons/tabler-icon-clock-pause.png', color: Color(0xFF757575));
    }
  }

  Widget _buildListaReservas() {
    if (_reservas == null) {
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
                onPressed: _carregarReservas,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }
    if (_reservas!.isEmpty) {
      return Center(
        child: Text('Nenhuma reserva.', style: TextStyle(color: Colors.grey[600], fontSize: 16)),
      );
    }
    final prefs = PreferencesService();
    final reservasService = ReservasService(prefs);
    return RefreshIndicator(
      onRefresh: _carregarReservas,
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: _reservas!.length,
        itemBuilder: (context, index) {
          final r = _reservas![index];
          final id = r['id'];
          final idInt = id is int ? id : int.tryParse(id?.toString() ?? '');
          final dataStr = r['data_reserva']?.toString() ?? '';
          final horaStr = r['hora_reserva']?.toString() ?? '';
          final dataFormatada = _formatDataHora(dataStr, horaStr);
          final statusRaw = r['status']?.toString() ?? 'aguardando';
          final statusInfo = _statusInfo(statusRaw);
          final nome = r['nome_responsavel']?.toString() ?? '—';
          final estabNome = r['_estabelecimento_nome']?.toString() ?? r['estabelecimento']?.toString();
          final estObj = r['estabelecimento'];
          final estabNome2 = estObj is Map ? (estObj['nome']?.toString() ?? '—') : (estabNome ?? '—');
          final pessoas = r['numero_pessoas']?.toString() ?? '0';
          final telefone = r['contato_responsavel']?.toString() ?? r['contacto_responsavel']?.toString() ?? '—';
          final isExpanded = idInt != null && _reservasExpandidas.contains(idInt);
          final avatarColors = [const Color(0xFFFFD600), const Color(0xFF87CEEB), const Color(0xFFFFB6C1), const Color(0xFF98FB98)];
          final avatarColor = avatarColors[index % avatarColors.length];
          final fotoEstabUrl = r['_estabelecimento_foto']?.toString().trim();
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _ReservaCard(
              id: id?.toString() ?? '—',
              nome: nome,
              estabelecimento: estabNome2,
              status: statusInfo.label,
              data: dataFormatada,
              hora: '',
              pessoas: pessoas == '1' ? '1 Pessoa' : '$pessoas Pessoas',
              telefone: telefone,
              nivel: '—',
              statusIcon: statusInfo.icon,
              statusColor: statusInfo.color,
              avatarColor: avatarColor,
              avatarImage: 'assets/images/person1.png',
              fotoEstabelecimentoUrl: (fotoEstabUrl != null && fotoEstabUrl.isNotEmpty && fotoEstabUrl.toLowerCase().startsWith('http')) ? fotoEstabUrl : null,
              isExpanded: isExpanded,
              onTap: () {
                if (idInt == null) return;
                setState(() {
                  if (_reservasExpandidas.contains(idInt)) {
                    _reservasExpandidas.remove(idInt);
                  } else {
                    _reservasExpandidas.add(idInt);
                  }
                });
              },
              onConfirmar: statusRaw.toLowerCase() == 'aguardando' && idInt != null
                  ? () => _onConfirmarReserva(reservasService, idInt)
                  : null,
              onConcluir: statusRaw.toLowerCase() == 'confirmado' && idInt != null
                  ? () => _onConfirmarReserva(reservasService, idInt)
                  : null,
              onCancelar: idInt != null ? () => _onCancelarReserva(reservasService, idInt) : null,
            ),
          );
        },
      ),
    );
  }

  Future<void> _onConfirmarReserva(ReservasService service, int id) async {
    final res = await service.confirmarReserva(id);
    if (!mounted) return;
    if (res.success) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reserva confirmada.')));
      _reservasExpandidas.remove(id);
      _carregarReservas();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.errorMessage ?? 'Erro ao confirmar.')));
    }
  }

  Future<void> _onCancelarReserva(ReservasService service, int id) async {
    final res = await service.cancelarReserva(id);
    if (!mounted) return;
    if (res.success) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reserva cancelada.')));
      _reservasExpandidas.remove(id);
      _carregarReservas();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.errorMessage ?? 'Erro ao cancelar.')));
    }
  }

  void _abrirMenuLateral() {
    showDialog(
      context: context,
      barrierColor: Colors.black26,
      builder: (context) => _MenuLateralGerirReservas(
        menuTop: 5,
        onSelect: (index) {
          print('Menu selecionado: $index'); // Debug
          Navigator.of(context).pop();
          if (index != null) {
            print('Ação selecionada: $index'); // Debug
            // Aqui você pode adicionar as ações específicas para cada item do menu
          }
        },
      ),
    );
  }

  void _abrirModalFiltros() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const FiltrosReservasPage(),
      ),
    );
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
          onPressed: () {
            // Volta para a página Gerente Ativo
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => const GerenteAtivoDetalhePage(),
              ),
            );
          },
        ),
        centerTitle: true,
        title: const Text(
          'Gerir Reservas',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_horiz, color: Colors.black),
            onPressed: () {
              // Menu de opções adicionais
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Botão de filtro
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    _abrirModalFiltros();
                  },
                  icon: const Icon(Icons.keyboard_arrow_down,
                      color: Colors.black),
                  label: const Text(
                    'filtrar',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFBDBDBD)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    _abrirMenuLateral();
                  },
                  child: Image.asset(
                    'assets/images/ondas.png',
                    width: 24,
                    height: 24,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Lista de reservas (dinâmica)
            Expanded(
              child: _buildListaReservas(),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuLateralGerirReservas extends StatelessWidget {
  final double menuTop;
  final void Function(int?)? onSelect;
  const _MenuLateralGerirReservas({this.menuTop = 40, this.onSelect});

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
                    // Ícone ondas no topo
                    GestureDetector(
                      onTap: () => onSelect?.call(0),
                      child: Center(
                          child: Image.asset('assets/images/ondas.png',
                              height: 28)),
                    ),
                    const SizedBox(height: 12),

                    // Primeiro estabelecimento - Izakaya Cascais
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
                                      color: Color(0xFF1DBA4C),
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
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 2.0),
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

                    // Separador
                    Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      height: 1,
                      color: Colors.grey[300],
                    ),

                    // Segundo estabelecimento - Pizzaria Lisboa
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
                                      color: Color(0xFF1DBA4C),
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
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 2.0),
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



class _ReservaCard extends StatelessWidget {
  final String id;
  final String nome;
  final String estabelecimento;
  final String status;
  final String data;
  final String hora;
  final String pessoas;
  final String telefone;
  final String nivel;
  final String statusIcon;
  final Color statusColor;
  final Color avatarColor;
  final String avatarImage;
  final String? fotoEstabelecimentoUrl;
  final bool isExpanded;
  final VoidCallback onTap;
  final VoidCallback? onConfirmar;
  final VoidCallback? onCancelar;
  final VoidCallback? onConcluir;

  const _ReservaCard({
    required this.id,
    required this.nome,
    required this.estabelecimento,
    required this.status,
    required this.data,
    required this.hora,
    required this.pessoas,
    required this.telefone,
    required this.nivel,
    required this.statusIcon,
    required this.statusColor,
    required this.avatarColor,
    required this.avatarImage,
    this.fotoEstabelecimentoUrl,
    required this.isExpanded,
    required this.onTap,
    this.onConfirmar,
    this.onCancelar,
    this.onConcluir,
  });

  Widget _buildPlaceholderFoto() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(color: avatarColor),
      child: const Icon(Icons.store, color: Colors.white70, size: 28),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFBDBDBD), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Foto do estabelecimento
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: avatarColor,
                      shape: BoxShape.circle,
                    ),
                    child: ClipOval(
                      child: fotoEstabelecimentoUrl != null
                          ? Image.network(
                              fotoEstabelecimentoUrl!,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _buildPlaceholderFoto(),
                            )
                          : _buildPlaceholderFoto(),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Informações da reserva
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ID e Nome
                        Text(
                          '#$id • $nome',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Estabelecimento e Status
                        Text(
                          '$estabelecimento • $status',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Data, Hora e Pessoas
                        Text(
                          '$data $hora • $pessoas',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Telefone e Nível
                        Text(
                          '$telefone • $nivel',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Ícone de status
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset(
                      statusIcon,
                      width: 20,
                      height: 20,
                    ),
                  ),
                ],
              ),
            ),

            // Botões de ação (aparecem quando expandido)
            if (isExpanded) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(12),
                    bottomRight: Radius.circular(12),
                  ),
                ),
                child: Column(
                  children: [
                    // Botão Confirmar (para status Aguardando)
                    if (status == 'Aguardando' && onConfirmar != null) ...[
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: onConfirmar,
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.black),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text(
                            'confirmar',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],

                    // Botão Concluir (para status Confirmada e Expirada)
                    if ((status == 'Confirmada' || status == 'Expirada') &&
                        onConcluir != null) ...[
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: onConcluir,
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.black),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text(
                            'concluir',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],

                    // Botão Cancelar (para todos os status)
                    if (onCancelar != null) ...[
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: onCancelar,
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.black),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text(
                            'cancelar',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
