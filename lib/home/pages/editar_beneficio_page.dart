import 'package:flutter/material.dart';
import 'package:carris_passageiro/api/beneficios_service.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';

class EditarBeneficioPage extends StatefulWidget {
  /// Dados do benefício vindos da API (lista Gerir Benefícios). Se null, usa [beneficio] e [validade] em modo legado.
  final Map<String, dynamic>? beneficioData;
  final String? beneficio;
  final String? validade;

  const EditarBeneficioPage({
    Key? key,
    this.beneficioData,
    this.beneficio,
    this.validade,
  }) : super(key: key);

  @override
  State<EditarBeneficioPage> createState() => _EditarBeneficioPageState();
}

class _EditarBeneficioPageState extends State<EditarBeneficioPage> {
  late final TextEditingController _percentagemController;
  late final TextEditingController _valorMinimoController;
  late final TextEditingController _valorDescontoController;
  late final TextEditingController _dataInicioController;
  late final TextEditingController _dataFimController;
  late final TextEditingController _descricaoController;

  /// Tipo inferido do texto ou do mapa da API.
  late String _tipoBeneficio;

  @override
  void initState() {
    super.initState();
    final b = widget.beneficioData;
    if (b != null) {
      final pct = b['porcentagem_desconto'];
      final vMin = b['valor_minimo'];
      final vDesc = b['valor_desconto_fixo'];
      final desc = b['descricao_criterios']?.toString() ?? '';
      final ini = b['data_inicio'] ?? b['validade_inicio'] ?? '';
      final fim = b['data_fim'] ?? b['validade_fim'] ?? '';
      _percentagemController = TextEditingController(
        text: pct != null ? '${pct is num ? pct.toInt() : pct}%' : '10%',
      );
      _valorMinimoController = TextEditingController(
        text: vMin != null ? '${vMin}€' : (vDesc != null ? '${vDesc}€' : '60€'),
      );
      _valorDescontoController = TextEditingController(
        text: vDesc != null ? '${vDesc is num ? vDesc.toInt() : vDesc}€' : '5€',
      );
      _dataInicioController = TextEditingController(text: ini.toString().isNotEmpty ? ini.toString() : '12/12/2024');
      _dataFimController = TextEditingController(text: fim.toString().isNotEmpty ? fim.toString() : '12/02/2025');
      _descricaoController = TextEditingController(text: desc.isNotEmpty ? desc : 'Limitado a 10 utilizações por cliente, forneça o código PASSAPORAQUI à chegada.');
      _tipoBeneficio = b['tipo_beneficio']?.toString().toLowerCase() ?? _inferirTipoFromMap(b);
    } else {
      _percentagemController = TextEditingController(text: '10%');
      _valorMinimoController = TextEditingController(text: '60€');
      _valorDescontoController = TextEditingController(text: '5€');
      _dataInicioController = TextEditingController(text: '12/12/2024');
      _dataFimController = TextEditingController(text: '12/02/2025');
      _descricaoController = TextEditingController(
        text: 'Limitado a 10 utilizações por cliente, forneça o código PASSAPORAQUI à chegada.',
      );
      _tipoBeneficio = _getTipoBeneficioFromText(widget.beneficio ?? '');
    }
  }

  String _inferirTipoFromMap(Map<String, dynamic> b) {
    if (b['porcentagem_desconto'] != null) return 'desconto_percentagem';
    if (b['valor_desconto_fixo'] != null && b['valor_minimo'] != null) return 'desconto_valor';
    if (b['item_oferta'] != null) return 'pague1_leve2';
    if (b['cartao_fidelidade_detalhes'] != null || b['quantidade_fidelidade'] != null) return 'cartao_fidelidade';
    return 'desconto_percentagem';
  }

  String _getTipoBeneficioFromText(String beneficio) {
    final t = beneficio.toLowerCase();
    if (t.contains('desconto') && t.contains('%')) return 'desconto_percentagem';
    if (t.contains('desconto') && t.contains('€')) return 'desconto_valor';
    if (t.contains('compre') && t.contains('dias') && t.contains('ganhe')) return 'cartao_fidelidade';
    if (t.contains('compra') && t.contains('leve')) return 'pague1_leve2';
    return 'desconto_percentagem';
  }

  @override
  void dispose() {
    _percentagemController.dispose();
    _valorMinimoController.dispose();
    _valorDescontoController.dispose();
    _dataInicioController.dispose();
    _dataFimController.dispose();
    _descricaoController.dispose();
    super.dispose();
  }

  String _getTipoBeneficio() => _tipoBeneficio;

  Future<void> _onConcluir() async {
    TapFeedback.tap();
    final b = widget.beneficioData;
    if (b == null) {
      Navigator.of(context).pop();
      return;
    }
    final id = b['id'];
    if (id == null) {
      Navigator.of(context).pop();
      return;
    }
    final idInt = id is int ? id : int.tryParse(id.toString());
    if (idInt == null) {
      Navigator.of(context).pop();
      return;
    }
    final pctStr = _percentagemController.text.replaceFirst(RegExp(r'%'), '').trim();
    final valorStr = _valorMinimoController.text.replaceFirst(RegExp(r'€'), '').trim().replaceAll(RegExp(r'\s'), '');
    final body = <String, dynamic>{
      'descricao_criterios': _descricaoController.text.trim().isEmpty ? null : _descricaoController.text.trim(),
      'data_inicio': _dataInicioController.text.trim().isEmpty ? null : _dataInicioController.text.trim(),
      'data_fim': _dataFimController.text.trim().isEmpty ? null : _dataFimController.text.trim(),
    };
    final pct = num.tryParse(pctStr);
    if (pct != null) body['porcentagem_desconto'] = pct;
    final valor = num.tryParse(valorStr);
    if (valor != null) body['valor_minimo'] = valor;
    if (_tipoBeneficio == 'desconto_valor') {
      final vDescStr = _valorDescontoController.text.replaceFirst(RegExp(r'€'), '').trim().replaceAll(RegExp(r'\s'), '');
      final vDesc = num.tryParse(vDescStr);
      if (vDesc != null) body['valor_desconto_fixo'] = vDesc;
    }

    final prefs = PreferencesService();
    await prefs.init();
    final service = BeneficiosService(prefs);
    final result = await service.atualizarBeneficio(idInt, body);
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.errorMessage ?? 'Não foi possível guardar.')),
      );
    }
  }

  Future<void> _confirmarExcluir() async {
    final b = widget.beneficioData;
    if (b == null) return;
    final id = b['id'];
    if (id == null) return;
    final idInt = id is int ? id : int.tryParse(id.toString());
    if (idInt == null) return;

    final confirmar = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Deseja mesmo eliminar?',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black),
        ),
        content: const Text(
          'Esta ação não pode ser desfeita',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, color: Colors.black),
        ),
        actions: [
          Expanded(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Voltar', style: TextStyle(color: Colors.blue, fontSize: 16)),
            ),
          ),
          Container(width: 1, height: 40, color: Colors.grey[300]),
          Expanded(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Sim', style: TextStyle(color: Colors.blue, fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
        actionsAlignment: MainAxisAlignment.spaceEvenly,
      ),
    );
    if (confirmar != true || !mounted) return;

    final prefs = PreferencesService();
    await prefs.init();
    final result = await BeneficiosService(prefs).eliminarBeneficio(idInt);
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.errorMessage ?? 'Não foi possível eliminar.')),
      );
    }
  }

  // Widget dinâmico para o card amarelo
  Widget _buildBeneficioCard() {
    switch (_getTipoBeneficio()) {
      case 'desconto_percentagem':
        return RichText(
          text: TextSpan(
            style: const TextStyle(fontSize: 16, color: Colors.black),
            children: [
              const TextSpan(text: '['),
              TextSpan(
                text: _percentagemController.text,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const TextSpan(text: '] de desconto em pedidos acima de ['),
              TextSpan(
                text: _valorMinimoController.text,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const TextSpan(text: ']'),
            ],
          ),
        );

      case 'desconto_valor':
        return RichText(
          text: TextSpan(
            style: const TextStyle(fontSize: 16, color: Colors.black),
            children: [
              const TextSpan(text: 'Desconto de ['),
              TextSpan(
                text: _valorDescontoController.text.isNotEmpty ? _valorDescontoController.text : '—€',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const TextSpan(text: '] em pedidos acima de ['),
              TextSpan(
                text: _valorMinimoController.text.isNotEmpty ? _valorMinimoController.text : '—€',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const TextSpan(text: ']'),
            ],
          ),
        );

      case 'pague1_leve2': {
        final itemOferta = widget.beneficioData?['item_oferta']?.toString();
        final texto = itemOferta != null && itemOferta.isNotEmpty
            ? itemOferta
            : 'Na compra de [um prato], leve [oferta]';
        return Text(
          texto,
          style: const TextStyle(fontSize: 16, color: Colors.black),
        );
      }

      case 'cartao_fidelidade': {
        final detalhes = widget.beneficioData?['cartao_fidelidade_detalhes']?.toString();
        final qtd = widget.beneficioData?['quantidade_fidelidade'];
        final qtdStr = qtd != null ? '${qtd is num ? qtd.toInt() : qtd}' : '—';
        final texto = detalhes != null && detalhes.isNotEmpty
            ? '$detalhes (quantidade: $qtdStr)'
            : 'Compre [item] durante [$qtdStr] dias e ganhe [prémio]';
        return Text(
          texto,
          style: const TextStyle(fontSize: 16, color: Colors.black),
        );
      }

      default:
        return RichText(
          text: TextSpan(
            style: const TextStyle(fontSize: 16, color: Colors.black),
            children: [
              const TextSpan(text: '['),
              TextSpan(
                text: _percentagemController.text,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const TextSpan(text: '] de desconto em pedidos acima de ['),
              TextSpan(
                text: _valorMinimoController.text,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const TextSpan(text: ']'),
            ],
          ),
        );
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
        centerTitle: true,
        title: const Text(
          'Editar Benefício',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner de resumo do benefício
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFB74D), width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildBeneficioCard(),
                  const SizedBox(height: 8),
                  Text(
                    'Válido de ${_dataInicioController.text} a ${_dataFimController.text}',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Campos de entrada
            _FormField(
              label: 'Qual a percentagem do desconto?',
              controller: _percentagemController,
            ),
            const SizedBox(height: 20),
            _FormField(
              label: 'Qual o valor de consumo mínimo?',
              controller: _valorMinimoController,
            ),
            if (_tipoBeneficio == 'desconto_valor') ...[
              const SizedBox(height: 20),
              _FormField(
                label: 'Qual o valor do desconto? (€)',
                controller: _valorDescontoController,
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _FormField(
                    label: 'Data de início',
                    controller: _dataInicioController,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _FormField(
                    label: 'Data de fim',
                    controller: _dataFimController,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _FormField(
              label: 'Outros critérios e texto de descrição *',
              controller: _descricaoController,
              maxLines: 3,
            ),
            const SizedBox(height: 28),

            // Botão concluir
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _onConcluir(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD600),
                  foregroundColor: Colors.black,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'concluir',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward, size: 20),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Botão excluir
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => _confirmarExcluir(),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.grey[100],
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  'excluir',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final int maxLines;

  const _FormField({
    required this.label,
    required this.controller,
    this.maxLines = 1,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: maxLines,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey[400]!, width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey[400]!, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey[500]!, width: 1.5),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
      ],
    );
  }
}
