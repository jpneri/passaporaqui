import 'dart:io';
import 'package:flutter/material.dart';
import 'package:carris_passageiro/api/beneficios_service.dart';
import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/home/pages/gerir_beneficios_page.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';

/// Converte string do app (ex.: "10%", "60€") em número.
double? _parseNum(String? s) {
  if (s == null || s.trim().isEmpty) return null;
  final cleaned = s.replaceAll(RegExp(r'[^\d,.]'), '').replaceFirst(',', '.');
  return double.tryParse(cleaned);
}

int? _parseInt(String? s) {
  if (s == null || s.trim().isEmpty) return null;
  final cleaned = s.replaceAll(RegExp(r'[^\d]'), '');
  return int.tryParse(cleaned);
}

/// Constrói o body do POST criar benefício a partir dos dados do wizard.
Map<String, dynamic> buildBodyCriarBeneficio({
  required int nivelSelecionado,
  String? tituloSelecionado,
  String? relacionamentoSelecionado,
  required bool necessarioReservar,
  required String tipoBeneficio,
  required Map<String, String> dadosBeneficio,
  String? fotoUrl,
  String? textoPost,
}) {
  final body = <String, dynamic>{
    'nivel_utilizador': 'Nível $nivelSelecionado',
    'titulo_utilizador': tituloSelecionado?.trim().isNotEmpty == true ? tituloSelecionado : 'Indiferente',
    'necessita_reserva': necessarioReservar ? 'Sim' : 'Não',
    'tipo_beneficio': tipoBeneficio,
  };
  if (relacionamentoSelecionado != null && relacionamentoSelecionado.trim().isNotEmpty) {
    body['relacionamento'] = relacionamentoSelecionado.trim();
  }
  final descricao = dadosBeneficio['descricao']?.trim();
  if (descricao != null && descricao.isNotEmpty) body['descricao_criterios'] = descricao;

  final hashtags = <String>[];
  if (nivelSelecionado > 0) hashtags.add('#nível$nivelSelecionado');
  if (tituloSelecionado != null && tituloSelecionado.trim().isNotEmpty) hashtags.add('#${tituloSelecionado.trim()}');
  if (relacionamentoSelecionado != null && relacionamentoSelecionado.trim().isNotEmpty) hashtags.add('#${relacionamentoSelecionado.trim()}');
  hashtags.add('#fidelidade');
  if (hashtags.isNotEmpty) body['hashtag_sistema'] = hashtags.join(' ');
  if (fotoUrl != null && fotoUrl.trim().isNotEmpty) body['foto_url'] = fotoUrl.trim();
  if (textoPost != null && textoPost.trim().isNotEmpty) body['texto_post'] = textoPost.trim();

  final dataInicio = dadosBeneficio['dataInicio']?.trim();
  final dataFim = dadosBeneficio['dataFim']?.trim();
  if (dataInicio != null && dataInicio.isNotEmpty) body['data_inicio'] = dataInicio;
  if (dataFim != null && dataFim.isNotEmpty) body['data_fim'] = dataFim;

  switch (tipoBeneficio) {
    case 'desconto_percentagem':
      final pct = _parseNum(dadosBeneficio['percentagem']);
      if (pct != null) body['porcentagem_desconto'] = pct;
      final vMin = _parseNum(dadosBeneficio['valorMinimo']);
      if (vMin != null) body['valor_minimo'] = vMin;
      break;
    case 'desconto_valor':
      final vDesc = _parseNum(dadosBeneficio['valorDesconto']);
      if (vDesc != null) body['valor_desconto_fixo'] = vDesc;
      final vMin = _parseNum(dadosBeneficio['valorMinimo']);
      if (vMin != null) body['valor_minimo'] = vMin;
      break;
    case 'cartao_fidelidade':
      final qtd = _parseInt(dadosBeneficio['quantidade']);
      if (qtd != null) body['quantidade_fidelidade'] = qtd;
      final parts = <String>[];
      final item = dadosBeneficio['item']?.trim();
      if (item != null && item.isNotEmpty) parts.add('Item: $item');
      final dias = dadosBeneficio['dias']?.trim();
      if (dias != null && dias.isNotEmpty) parts.add('$dias dias');
      final premio = dadosBeneficio['premio']?.trim();
      if (premio != null && premio.isNotEmpty) parts.add('Prémio: $premio');
      if (parts.isNotEmpty) body['cartao_fidelidade_detalhes'] = parts.join('; ');
      break;
    case 'pague1_leve2':
      final i1 = dadosBeneficio['item1']?.trim();
      final i2 = dadosBeneficio['item2']?.trim();
      if (i1 != null && i2 != null && (i1.isNotEmpty || i2.isNotEmpty)) {
        body['item_oferta'] = 'Na compra de $i1 leve $i2';
      } else if (i1 != null && i1.isNotEmpty) {
        body['item_oferta'] = i1;
      } else if (i2 != null && i2.isNotEmpty) {
        body['item_oferta'] = i2;
      }
      break;
    case 'reserva_app':
      final premio = dadosBeneficio['premio']?.trim();
      if (premio != null && premio.isNotEmpty) {
        body['cartao_fidelidade_detalhes'] = 'Prémio reserva: $premio';
      }
      break;
  }
  return body;
}

class NovoBeneficioConfirmacaoPage extends StatefulWidget {
  final int nivelSelecionado;
  final String? tituloSelecionado;
  final String? relacionamentoSelecionado;
  final bool necessarioReservar;
  final String tipoBeneficio;
  final Map<String, String> dadosBeneficio;
  final String? fotoUrl;
  final String? pickedImagePath;

  const NovoBeneficioConfirmacaoPage({
    Key? key,
    required this.nivelSelecionado,
    this.tituloSelecionado,
    this.relacionamentoSelecionado,
    required this.necessarioReservar,
    required this.tipoBeneficio,
    required this.dadosBeneficio,
    this.fotoUrl,
    this.pickedImagePath,
  }) : super(key: key);

  @override
  State<NovoBeneficioConfirmacaoPage> createState() => _NovoBeneficioConfirmacaoPageState();
}

class _NovoBeneficioConfirmacaoPageState extends State<NovoBeneficioConfirmacaoPage> {
  bool _isPublishing = false;
  List<Map<String, dynamic>> _meusEstab = [];
  int? _estabelecimentoIdSelected;
  bool _estabLoaded = false;

  @override
  void initState() {
    super.initState();
    _carregarEstabelecimentos();
  }

  Future<void> _carregarEstabelecimentos() async {
    final prefs = PreferencesService();
    await prefs.init();
    final list = await EstabelecimentosService(prefs).getMeusEstabelecimentos();
    if (!mounted) return;
    setState(() {
      _meusEstab = list;
      _estabLoaded = true;
      if (list.isNotEmpty && _estabelecimentoIdSelected == null) {
        _estabelecimentoIdSelected = EstabelecimentosService.extrairEstabelecimentoId(list.first);
      }
    });
  }

  String _getTituloBeneficio() {
    final tipoBeneficio = widget.tipoBeneficio;
    final dadosBeneficio = widget.dadosBeneficio;
    switch (tipoBeneficio) {
      case 'desconto_percentagem':
        return '${dadosBeneficio['percentagem'] ?? '10%'} de desconto em pedidos acima de ${dadosBeneficio['valorMinimo'] ?? '60€'}';
      case 'desconto_valor':
        return 'Desconto de ${dadosBeneficio['valorDesconto'] ?? '5€'} em pedidos acima de ${dadosBeneficio['valorMinimo'] ?? '30€'}';
      case 'cartao_fidelidade':
        return 'Compre ${dadosBeneficio['quantidade'] ?? '5'} durante ${dadosBeneficio['dias'] ?? '30'} dias e ganhe ${dadosBeneficio['premio'] ?? '10€'}';
      case 'pague1_leve2':
        return 'Na compra de ${dadosBeneficio['item1'] ?? '1 pizza'}, leve ${dadosBeneficio['item2'] ?? '1 bebida'}';
      case 'reserva_app':
        return 'Reserve pela App e ganhe ${dadosBeneficio['premio'] ?? '10% de desconto'}';
      default:
        return 'Benefício personalizado';
    }
  }

  String _getDescricaoBeneficio() {
    final descricao = widget.dadosBeneficio['descricao'] ??
        'Benefício exclusivo para clientes especiais.';
    final reserva = widget.necessarioReservar
        ? 'É necessário reservar.'
        : 'Não é necessário reservar.';
    return '$descricao $reserva';
  }

  String _getHashtags() {
    final hashtags = <String>[];
    if (widget.nivelSelecionado > 0) hashtags.add('#nível${widget.nivelSelecionado}');
    if (widget.tituloSelecionado != null) hashtags.add('#${widget.tituloSelecionado}');
    if (widget.relacionamentoSelecionado != null) hashtags.add('#${widget.relacionamentoSelecionado}');
    hashtags.add('#fidelidade');
    return hashtags.join(' ');
  }

  bool _hasFotoParaPreview() {
    if (widget.pickedImagePath != null && widget.pickedImagePath!.trim().isNotEmpty) return true;
    if (widget.fotoUrl != null && widget.fotoUrl!.trim().isNotEmpty) return true;
    return false;
  }

  Widget _buildPreviewImage() {
    if (widget.pickedImagePath != null && widget.pickedImagePath!.trim().isNotEmpty) {
      return Image.file(
        File(widget.pickedImagePath!),
        width: 60,
        height: 60,
        fit: BoxFit.cover,
      );
    }
    if (widget.fotoUrl != null && widget.fotoUrl!.trim().isNotEmpty) {
      return Image.network(
        widget.fotoUrl!,
        width: 60,
        height: 60,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const SizedBox(width: 60, height: 60),
      );
    }
    return const SizedBox(width: 60, height: 60);
  }

  Widget _placeholderEstab(double size) {
    return Container(
      width: size,
      height: size,
      color: Colors.grey[300],
      child: Icon(Icons.store, color: Colors.grey[600], size: size * 0.5),
    );
  }

  Future<void> _publicar() async {
    if (_isPublishing) return;
    if (_meusEstab.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhum estabelecimento associado. Adicione um estabelecimento primeiro.')),
      );
      return;
    }
    final estabelecimentoId = _estabelecimentoIdSelected ?? EstabelecimentosService.extrairEstabelecimentoId(_meusEstab.first);
    if (estabelecimentoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione o estabelecimento para o qual criar o benefício.')),
      );
      return;
    }
    setState(() => _isPublishing = true);
    final prefs = PreferencesService();
    await prefs.init();

    String? fotoUrlParaEnviar = widget.fotoUrl;
    if (fotoUrlParaEnviar == null &&
        widget.pickedImagePath != null &&
        widget.pickedImagePath!.trim().isNotEmpty) {
      final estabService = EstabelecimentosService(prefs);
      final (url, uploadError) = await estabService.uploadPostImage(
        estabelecimentoId,
        widget.pickedImagePath!,
      );
      if (!mounted) return;
      if (uploadError != null || url == null) {
        setState(() => _isPublishing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(uploadError ?? 'Falha ao enviar a foto.')),
        );
        return;
      }
      fotoUrlParaEnviar = url;
    }

    final beneficiosService = BeneficiosService(prefs);
    final body = buildBodyCriarBeneficio(
      nivelSelecionado: widget.nivelSelecionado,
      tituloSelecionado: widget.tituloSelecionado,
      relacionamentoSelecionado: widget.relacionamentoSelecionado,
      necessarioReservar: widget.necessarioReservar,
      tipoBeneficio: widget.tipoBeneficio,
      dadosBeneficio: widget.dadosBeneficio,
      fotoUrl: fotoUrlParaEnviar,
      textoPost: '${_getTituloBeneficio()}\n\n${_getDescricaoBeneficio()}',
    );
    final result = await beneficiosService.criarBeneficio(estabelecimentoId, body);
    if (!mounted) return;
    setState(() => _isPublishing = false);
    if (result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Benefício criado com sucesso.')),
      );
      // Sair de todo o fluxo Novo Benefício (4 páginas) e abrir Gerir Benefícios,
      // para que "voltar" na Gerir Benefícios leve à Conta de Gerente.
      for (int i = 0; i < 4; i++) {
        if (context.mounted) Navigator.of(context).pop();
      }
      if (context.mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const GerirBeneficiosPage(),
          ),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.errorMessage ?? 'Não foi possível criar o benefício.')),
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
          'Novo Benefício',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Indicador de progresso
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _StepIndicator(number: 1, isCompleted: true),
                Container(width: 40, height: 2, color: Colors.grey[300]),
                _StepIndicator(number: 2, isCompleted: true),
                Container(width: 40, height: 2, color: Colors.grey[300]),
                _StepIndicator(number: 3, isCompleted: true),
              ],
            ),
          ),

          // Conteúdo principal
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Título principal
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: RichText(
                        textAlign: TextAlign.center,
                        text: const TextSpan(
                          style: TextStyle(
                            fontSize: 28,
                            color: Colors.black,
                          ),
                          children: [
                            TextSpan(text: 'lorem ipsum dolor sit amet, '),
                            TextSpan(
                              text: 'consec!',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Seletor de estabelecimento (quando há mais do que um)
                  if (_estabLoaded && _meusEstab.length > 1) ...[
                    const Text(
                      'Estabelecimento',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[400]!),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _estabelecimentoIdSelected,
                          isExpanded: true,
                          hint: const Text('Selecione o estabelecimento'),
                          items: _meusEstab
                              .map((e) {
                                final id = EstabelecimentosService.extrairEstabelecimentoId(e);
                                if (id == null) return null;
                                final nome = e['nome']?.toString() ?? '—';
                                return DropdownMenuItem<int>(
                                  value: id,
                                  child: Text(nome, overflow: TextOverflow.ellipsis),
                                );
                              })
                              .whereType<DropdownMenuItem<int>>()
                              .toList(),
                          onChanged: (id) => setState(() => _estabelecimentoIdSelected = id),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Card do benefício
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[300]!, width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Cabeçalho do estabelecimento (dinâmico)
                        Builder(
                          builder: (context) {
                            Map<String, dynamic>? selected;
                            for (final e in _meusEstab) {
                              if (EstabelecimentosService.extrairEstabelecimentoId(e) == _estabelecimentoIdSelected) {
                                selected = e;
                                break;
                              }
                            }
                            selected ??= _meusEstab.isNotEmpty ? _meusEstab.first : null;
                            final nome = selected?['nome']?.toString() ?? 'Estabelecimento';
                            final foto = selected?['foto_principal'] ?? selected?['foto'] ?? selected?['imagem'];
                            return Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: foto != null && foto.toString().isNotEmpty
                                      ? Image.network(
                                          foto.toString(),
                                          width: 40,
                                          height: 40,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => _placeholderEstab(40),
                                        )
                                      : _placeholderEstab(40),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              nome,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                                color: Colors.black,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            width: 12,
                                            height: 12,
                                            decoration: const BoxDecoration(
                                              color: Color(0xFF4CAF50),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const Text(
                                        'agora',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 16),

                        // Conteúdo do post (imagem só se foi escolhida)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _getTituloBeneficio(),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _getDescricaoBeneficio(),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.black,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_hasFotoParaPreview()) ...[
                              const SizedBox(width: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: _buildPreviewImage(),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Hashtags
                        Text(
                          _getHashtags(),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Ícones de engajamento
                        Row(
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.thumb_up_outlined,
                                    size: 16, color: Colors.grey),
                                const SizedBox(width: 4),
                                const Text('-',
                                    style: TextStyle(color: Colors.grey)),
                              ],
                            ),
                            const SizedBox(width: 16),
                            Row(
                              children: [
                                const Icon(Icons.visibility_outlined,
                                    size: 16, color: Colors.grey),
                                const SizedBox(width: 4),
                                const Text('-',
                                    style: TextStyle(color: Colors.grey)),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Linha divisória
                        Container(
                          height: 1,
                          color: Colors.grey[300],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Mensagem de confirmação
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        'Confirme os dados acima e toque em Publicar para criar o benefício.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey[700],
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),

          // Botões de ação
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              children: [
                // Botão publicar
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isPublishing
                        ? null
                        : () {
                            TapFeedback.tap();
                            _publicar();
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD600),
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isPublishing
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black54,
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'publicar',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward, size: 20),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 12),

                // Botão agora não
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.black,
                      side: const BorderSide(color: Colors.grey),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text(
                      'agora não',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 16,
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

class _StepIndicator extends StatelessWidget {
  final int number;
  final bool isCompleted;

  const _StepIndicator({
    required this.number,
    this.isCompleted = false,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (isCompleted) {
      return Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.grey[400],
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check, size: 20, color: Colors.white),
      );
    }

    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.grey[400]!,
          width: 2,
        ),
      ),
      child: Center(
        child: Text(
          number.toString(),
          style: TextStyle(
            color: Colors.grey[600],
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
