import 'package:flutter/material.dart';
import 'package:carris_passageiro/home/pages/filtros_reservas_page.dart';
import 'package:carris_passageiro/home/pages/gerir_reservas_page.dart';

class ResultadosFiltrosPage extends StatefulWidget {
  final String? periodo;
  final Set<String> publico;
  final Set<String> status;
  final DateTime? dataInicio;
  final DateTime? dataFim;

  const ResultadosFiltrosPage({
    Key? key,
    this.periodo,
    required this.publico,
    required this.status,
    this.dataInicio,
    this.dataFim,
  }) : super(key: key);

  @override
  State<ResultadosFiltrosPage> createState() => _ResultadosFiltrosPageState();
}

class _ResultadosFiltrosPageState extends State<ResultadosFiltrosPage> {
  bool _reservaExpandida = true; // Controla se o card está expandido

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
            // Volta para a página principal de Gerir Reservas e remove todas as outras páginas
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (_) => GerirReservasPage(),
              ),
              (route) => false, // Remove todas as rotas da pilha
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
            icon: Image.asset(
              'assets/images/ondas.png',
              width: 24,
              height: 24,
            ),
            onPressed: () {
              _abrirMenuLateral();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Seção de filtros ativados
          GestureDetector(
            onTap: () {
              // Abre a página de filtros com as seleções atuais
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => FiltrosReservasPage(
                    periodoInicial: widget.periodo,
                    publicoInicial: widget.publico,
                    statusInicial: widget.status,
                    dataInicioInicial: widget.dataInicio,
                    dataFimInicial: widget.dataFim,
                  ),
                ),
              );
            },
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFD600),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Text(
                    'filtros ativados',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    color: Colors.black,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),

          // Texto de exibição com filtros roláveis
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'exibindo:',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Indicador de scroll horizontal
                    Icon(
                      Icons.swap_horiz,
                      size: 16,
                      color: Colors.grey[400],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Filtros em chips roláveis horizontalmente
                Container(
                  height: 36,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: _buildFiltrosChips(),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Lista de reservas filtradas (exemplo com uma reserva)
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _ReservaCardFiltrada(
                  id: '12345',
                  nome: 'Ellie Joana',
                  estabelecimento: 'Izakaya Cascais',
                  status: 'Aguardando',
                  data: '12 De Janeiro 6 P.M',
                  pessoas: '2 Pessoas',
                  telefone: '555 555 55552',
                  nivel: 'Nível 1',
                  categoria: 'Guru',
                  statusIcon: 'assets/icons/tabler-icon-clock-pause.png',
                  statusColor: const Color(0xFFFFA000),
                  avatarColor: const Color(0xFFFFD600),
                  avatarImage: 'assets/images/person2.png',
                  isExpanded: _reservaExpandida,
                  onToggle: () {
                    setState(() {
                      _reservaExpandida = !_reservaExpandida;
                    });
                  },
                  onConfirmar: () {
                    setState(() {
                      _reservaExpandida = false;
                    });
                    print('Confirmar reserva 12345');
                  },
                  onCancelar: () {
                    setState(() {
                      _reservaExpandida = false;
                    });
                    print('Cancelar reserva 12345');
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getFiltrosTexto() {
    List<String> filtros = [];

    // Adiciona período se selecionado
    if (widget.periodo != null) {
      String periodoTexto = _getPeriodoTexto(widget.periodo!);
      filtros.add(periodoTexto);
    }

    // Adiciona público se selecionado
    if (widget.publico.isNotEmpty) {
      filtros.addAll(widget.publico);
    }

    // Adiciona status se selecionado
    if (widget.status.isNotEmpty) {
      filtros.addAll(widget.status);
    }

    // Adiciona datas se selecionadas
    if (widget.dataInicio != null && widget.dataFim != null) {
      String dataTexto =
          '${_formatarData(widget.dataInicio!)} - ${_formatarData(widget.dataFim!)}';
      filtros.add(dataTexto);
    } else if (widget.dataInicio != null) {
      filtros.add('a partir de ${_formatarData(widget.dataInicio!)}');
    } else if (widget.dataFim != null) {
      filtros.add('até ${_formatarData(widget.dataFim!)}');
    }

    return filtros.isEmpty ? 'todas as reservas' : filtros.join(', ');
  }

  String _getPeriodoTexto(String periodo) {
    switch (periodo) {
      case '7_dias_anteriores':
        return '7 dias anteriores';
      case 'proximos_7_dias':
        return 'próximos 7 dias';
      case '15_dias_anteriores':
        return '15 dias anteriores';
      case 'proximos_15_dias':
        return 'próximos 15 dias';
      case '30_dias_anteriores':
        return '30 dias anteriores';
      case 'proximos_30_dias':
        return 'próximos 30 dias';
      default:
        return periodo;
    }
  }

  String _formatarData(DateTime data) {
    return '${data.day}/${data.month}/${data.year}';
  }

  List<Widget> _buildFiltrosChips() {
    List<Widget> chips = [];

    // Adiciona período se selecionado
    if (widget.periodo != null) {
      String periodoTexto = _getPeriodoTexto(widget.periodo!);
      chips.add(_buildFiltroChip(periodoTexto));
    }

    // Adiciona público se selecionado
    for (String publico in widget.publico) {
      chips.add(_buildFiltroChip(publico));
    }

    // Adiciona status se selecionado
    for (String status in widget.status) {
      chips.add(_buildFiltroChip(status));
    }

    // Adiciona datas se selecionadas
    if (widget.dataInicio != null && widget.dataFim != null) {
      String dataTexto =
          '${_formatarData(widget.dataInicio!)} - ${_formatarData(widget.dataFim!)}';
      chips.add(_buildFiltroChip(dataTexto));
    } else if (widget.dataInicio != null) {
      chips.add(_buildFiltroChip(
          'a partir de ${_formatarData(widget.dataInicio!)}'));
    } else if (widget.dataFim != null) {
      chips.add(_buildFiltroChip(
          'até ${_formatarData(widget.dataFim!)}'));
    }

    // Se não há filtros, mostra "todas as reservas"
    if (chips.isEmpty) {
      chips.add(_buildFiltroChip('todas as reservas'));
    }

    // Adiciona espaço extra no final para garantir que o último chip seja visível
    chips.add(const SizedBox(width: 16));

    return chips;
  }

  Widget _buildFiltroChip(String texto) {
    const selectedColor = Color(0xFFFFE066);
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: selectedColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: selectedColor, width: 1),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.black,
        ),
      ),
    );
  }

  void _abrirMenuLateral() {
    showDialog(
      context: context,
      barrierColor: Colors.black26,
      builder: (BuildContext dialogContext) => _MenuLateralResultadosFiltros(
        menuTop: 5,
        onSelect: (index) {
          print('Menu selecionado: $index'); // Debug
          Navigator.of(dialogContext).pop();
          if (index != null) {
            print('Ação selecionada: $index'); // Debug
            // Aqui você pode adicionar as ações específicas para cada item do menu
          }
        },
      ),
    );
  }
}

class _MenuLateralResultadosFiltros extends StatelessWidget {
  final double menuTop;
  final void Function(int?)? onSelect;
  const _MenuLateralResultadosFiltros({this.menuTop = 40, this.onSelect});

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

class _ReservaCardFiltrada extends StatelessWidget {
  final String id;
  final String nome;
  final String estabelecimento;
  final String status;
  final String data;
  final String pessoas;
  final String telefone;
  final String nivel;
  final String categoria;
  final String statusIcon;
  final Color statusColor;
  final Color avatarColor;
  final String avatarImage;
  final bool isExpanded;
  final VoidCallback? onToggle;
  final VoidCallback? onConfirmar;
  final VoidCallback? onCancelar;

  const _ReservaCardFiltrada({
    required this.id,
    required this.nome,
    required this.estabelecimento,
    required this.status,
    required this.data,
    required this.pessoas,
    required this.telefone,
    required this.nivel,
    required this.categoria,
    required this.statusIcon,
    required this.statusColor,
    required this.avatarColor,
    required this.avatarImage,
    required this.isExpanded,
    this.onToggle,
    this.onConfirmar,
    this.onCancelar,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        // Toggle da expansão do card
        if (onToggle != null) {
          onToggle!();
        }
      },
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
                  // Avatar do usuário
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: avatarColor,
                      shape: BoxShape.circle,
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        avatarImage,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Informações da reserva
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ID e Nome
                        Row(
                          children: [
                            Text(
                              '#$id • $nome',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                            const Spacer(),
                            // Ícone de status
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Image.asset(
                                statusIcon,
                                width: 16,
                                height: 16,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),

                        // Estabelecimento e Status
                        Text(
                          '$estabelecimento • $status',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Data e Pessoas
                        Text(
                          '$data • $pessoas',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Telefone, Nível e Categoria
                        Text(
                          '$telefone • $nivel • $categoria',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Botões de ação (aparecem apenas quando expandido)
            if (isExpanded) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  children: [
                    // Botão Confirmar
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
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Botão Cancelar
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
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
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
