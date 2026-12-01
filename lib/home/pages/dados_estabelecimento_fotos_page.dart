import 'package:flutter/material.dart';
import 'dart:io';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/api/nominatim_service.dart';
import 'package:carris_passageiro/api/onboarding_service.dart';
import 'package:carris_passageiro/api/xp_service.dart';
import 'package:carris_passageiro/api/xp_ticket.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/services/tickets_balance_notifier.dart';
import 'package:carris_passageiro/utils/estabelecimento_validators.dart';
import 'dados_estabelecimento_confirmacao_page.dart';

class DadosEstabelecimentoFotosPage extends StatefulWidget {
  final Map<String, dynamic>? dadosEstabelecimento;

  const DadosEstabelecimentoFotosPage({Key? key, this.dadosEstabelecimento})
      : super(key: key);

  @override
  State<DadosEstabelecimentoFotosPage> createState() =>
      _DadosEstabelecimentoFotosPageState();
}

class _DadosEstabelecimentoFotosPageState
    extends State<DadosEstabelecimentoFotosPage> {
  bool aceitaTermos = false;
  bool _enviando = false;

  // Controllers para cada seção
  final List<File> fotoPrincipal = [];
  final List<File> fotosInterior = [];
  final List<File> fotosExterior = [];
  final List<File> cardapio = [];
  final List<File> produtos = [];

  final ImagePicker _picker = ImagePicker();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F5F5),
        elevation: 0,
        toolbarHeight: 50,
        leading: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: const Icon(
            Icons.arrow_back,
            color: Colors.black,
            size: 20,
          ),
        ),
        title: const Text(
          'Dados do Estabelecimento',
          style: TextStyle(
            color: Colors.black,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Topo cinza
          Container(
            width: double.infinity,
            color: const Color(0xFFF5F5F5),
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              children: [
                // Progress Indicator
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Row(
                    children: [
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: Colors.black,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 10,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 2,
                          color: Colors.black,
                        ),
                      ),
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: Colors.black,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 10,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 2,
                          color: Colors.black,
                        ),
                      ),
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: Colors.black,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Text(
                            '3',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                // Step numbers
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Row(
                    children: [
                      const Text(
                        '1',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Expanded(child: Container()),
                      const Text(
                        '2',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Expanded(child: Container()),
                      const Text(
                        '3',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Conteúdo principal
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Seção Foto Principal
                  const Text(
                    'foto principal (será usada como foto do perfil)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildUploadArea('Clique aqui para fazer o upload',
                      'fotoPrincipal', fotoPrincipal),

                  const SizedBox(height: 24),

                  // Seção Fotos do Interior
                  const Text(
                    'fotos do interior do estabelecimento (mínimo 3)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildUploadArea('Clique aqui para fazer o upload',
                      'fotosInterior', fotosInterior,
                      minImages: 3),

                  const SizedBox(height: 24),

                  // Seção Exterior
                  const Text(
                    'exterior',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildUploadArea('Clique aqui para fazer o upload',
                      'fotosExterior', fotosExterior),

                  const SizedBox(height: 24),

                  // Seção Cardápio
                  const Text(
                    'cardápio (menu)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildUploadArea(
                      'Clique aqui para fazer o upload', 'cardapio', cardapio),

                  const SizedBox(height: 24),

                  // Seção Produtos
                  const Text(
                    'produtos',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildUploadArea(
                      'Clique aqui para fazer o upload', 'produtos', produtos),

                  const SizedBox(height: 32),

                  // Checkbox Termos
                  Row(
                    children: [
                      Checkbox(
                        value: aceitaTermos,
                        onChanged: (value) {
                          setState(() {
                            aceitaTermos = value ?? false;
                          });
                        },
                        activeColor: Colors.yellow,
                        checkColor: Colors.black,
                      ),
                      Expanded(
                        child: RichText(
                          text: const TextSpan(
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.black,
                            ),
                            children: [
                              TextSpan(
                                  text:
                                      'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Gravida eget '),
                              TextSpan(
                                text: 'ultricies.',
                                style: TextStyle(
                                    decoration: TextDecoration.underline),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Botão Confirmar
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _enviando ? null : () => _confirmarECriar(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.yellow,
                        foregroundColor: Colors.black,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: _enviando
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.black,
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'confirmar',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Icon(
                                  Icons.arrow_forward,
                                  size: 16,
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static double? _parseDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  Future<void> _confirmarECriar() async {
    if (!aceitaTermos) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aceite os termos para continuar.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    final dados = widget.dadosEstabelecimento;
    if (dados == null || dados.isEmpty) {
      _mostrarErro('Dados do estabelecimento em falta. Volte e preencha os campos.');
      return;
    }

    // Validações com mensagens específicas
    final nome = (dados['nome'] ?? '').toString().trim();
    final morada = (dados['morada'] ?? '').toString().trim();
    final telefone = (dados['telefone'] ?? '').toString().trim();
    final email = (dados['email'] ?? '').toString().trim();
    final faixaPreco = (dados['faixa_preco'] ?? '').toString().trim();

    final errNome = EstabelecimentoValidators.validarNome(nome);
    if (errNome != null) {
      _mostrarErro(errNome);
      return;
    }
    final errMorada = EstabelecimentoValidators.validarMorada(morada);
    if (errMorada != null) {
      _mostrarErro(errMorada);
      return;
    }
    final errTel = EstabelecimentoValidators.validarTelefone(telefone);
    if (errTel != null) {
      _mostrarErro(errTel);
      return;
    }
    final errEmail = EstabelecimentoValidators.validarEmail(email);
    if (errEmail != null) {
      _mostrarErro(errEmail);
      return;
    }
    final errFaixa = EstabelecimentoValidators.validarFaixaPreco(
        faixaPreco.isEmpty ? null : faixaPreco);
    if (errFaixa != null) {
      _mostrarErro(errFaixa);
      return;
    }

    setState(() => _enviando = true);
    final prefs = PreferencesService();
    await prefs.init();
    final service = EstabelecimentosService(prefs);

    // Usar latitude/longitude da localização passada pelo utilizador; fallback: geocoding, depois GPS
    double? lat = _parseDouble(dados['latitude']);
    double? lon = _parseDouble(dados['longitude']);
    int? municipioId = _parseInt(dados['municipio_id']);
    final rawDisplay = (dados['display_name'] ?? '').toString().trim();
    String? displayNameForMunicipio = rawDisplay.isEmpty ? null : rawDisplay;

    if ((lat == null || lon == null) && morada.isNotEmpty) {
      final nominatim = NominatimService();
      final resultados = await nominatim.buscarEndereco(morada);
      if (resultados.isNotEmpty) {
        final r = resultados.first;
        lat ??= _parseDouble(r['lat']);
        lon ??= _parseDouble(r['lon']);
        displayNameForMunicipio ??= (r['display_name'] ?? '').toString();
      }
    }
    if (lat == null || lon == null) {
      try {
        final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.medium);
        lat ??= pos.latitude;
        lon ??= pos.longitude;
      } catch (_) {
        final storedLat = await prefs.getUserLatitude();
        final storedLng = await prefs.getUserLongitude();
        lat ??= storedLat;
        lon ??= storedLng;
      }
    }
    if (municipioId == null && displayNameForMunicipio != null && displayNameForMunicipio.isNotEmpty) {
      final onboarding = OnboardingService(prefs);
      final options = await onboarding.getOnboardingOptions();
      if (options != null) {
        final dn = displayNameForMunicipio.toLowerCase();
        for (final m in options.municipios) {
          if (m.nome.isNotEmpty && dn.contains(m.nome.toLowerCase())) {
            municipioId = m.id;
            break;
          }
        }
      }
    }

    // Construir body no formato esperado pela API (JSON plano, chaves snake_case, tipos corretos)
    final catId = dados['categoria_id'];
    final categoriaId = catId is int ? catId : (catId != null ? int.tryParse(catId.toString()) : null);
    final reservas = (dados['reservas_pela_app'] ?? '').toString().trim();

    final body = <String, dynamic>{
      'nome': nome,
      'morada': morada,
      'indicacao': false,
      if (categoriaId != null) 'categoria_id': categoriaId,
      if (municipioId != null) 'municipio_id': municipioId,
      if (lat != null) 'latitude': lat,
      if (lon != null) 'longitude': lon,
      'telefone': telefone.isNotEmpty ? telefone : null,
      'email': email.isNotEmpty ? email : null,
      'reservas_pela_app': reservas.isNotEmpty ? reservas : null,
      if (faixaPreco.isNotEmpty) 'faixa_preco': faixaPreco,
      if ((dados['descricao'] ?? '').toString().trim().isNotEmpty) 'descricao': (dados['descricao'] ?? '').toString().trim(),
    };
    const horarioKeys = ['horario_segunda', 'horario_terca', 'horario_quarta', 'horario_quinta', 'horario_sexta', 'horario_sabado', 'horario_domingo', 'horario_feriados'];
    for (final k in horarioKeys) {
      final v = dados[k];
      if (v != null && v.toString().trim().isNotEmpty) {
        body[k] = v.toString().trim();
      }
    }
    const outrosKeys = ['acessibilidade', 'opcoes_servico', 'pagamentos', 'estacionamento', 'comodidades', 'animais_estimacao', 'opcoes_menu', 'bom_para_publico'];
    for (final k in outrosKeys) {
      final v = dados[k];
      if (v != null && v.toString().trim().isNotEmpty) {
        body[k] = v.toString().trim();
      }
    }
    // Remover nulls para JSON mais limpo (API trata ausência como null na BD)
    body.removeWhere((_, v) => v == null);

    final consumo = await XpService(prefs).verificarEConsumirBilhetes(
      kXpTicketsCustoRegistrarEstabelecimento,
    );
    if (!mounted) return;
    if (!consumo.ok) {
      setState(() => _enviando = false);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(consumo.mensagem ?? 'Operação cancelada.')),
      );
      return;
    }

    TicketsBalanceNotifier.instance.notifyTicketsConsumed();

    final (resultado, erroMsg, errosPorCampo) = await service.criarCompletoWithError(
      body,
      fotoPrincipalPath: fotoPrincipal.isNotEmpty ? fotoPrincipal.first.path : null,
      fotosInteriorPaths: fotosInterior.isNotEmpty
          ? fotosInterior.map((f) => f.path).toList()
          : null,
      fotoExteriorPath: fotosExterior.isNotEmpty ? fotosExterior.first.path : null,
      fotoCardapioPath: cardapio.isNotEmpty ? cardapio.first.path : null,
      fotoPratosBebidasPath: produtos.isNotEmpty ? produtos.first.path : null,
    );
    if (!mounted) return;
    setState(() => _enviando = false);

    if (resultado != null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => DadosEstabelecimentoConfirmacaoPage(
            estabelecimento: resultado,
          ),
        ),
      );
    } else {
      _mostrarErro(
        erroMsg ?? 'Não foi possível criar o estabelecimento. Tente novamente.',
        errosPorCampo: errosPorCampo,
      );
    }
  }

  static const Map<String, String> _rotulosCampo = {
    'nome': 'Nome',
    'morada': 'Morada',
    'categoria_id': 'Categoria',
    'municipio_id': 'Município',
    'latitude': 'Latitude',
    'longitude': 'Longitude',
    'telefone': 'Telefone',
    'email': 'E-mail',
    'reservas_pela_app': 'Reservas pela app',
    'faixa_preco': 'Faixa de preço',
    'descricao': 'Descrição',
    'horario_segunda': 'Horário segunda-feira',
    'horario_terca': 'Horário terça-feira',
    'horario_quarta': 'Horário quarta-feira',
    'horario_quinta': 'Horário quinta-feira',
    'horario_sexta': 'Horário sexta-feira',
    'horario_sabado': 'Horário sábado',
    'horario_domingo': 'Horário domingo',
    'horario_feriados': 'Horário feriados',
  };

  void _mostrarErro(String mensagem, {Map<String, String>? errosPorCampo}) {
    if (errosPorCampo != null && errosPorCampo.isNotEmpty) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Dados inválidos'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(mensagem),
                const SizedBox(height: 16),
                ...errosPorCampo.entries.map((e) {
                  final rotulo = _rotulosCampo[e.key] ?? e.key;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.error_outline, size: 18, color: Colors.red[700]),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                rotulo,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.red[800],
                                ),
                              ),
                              Text(e.value, style: TextStyle(color: Colors.red[700], fontSize: 13)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(mensagem),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  // Métodos para upload
  Future<void> _showImageSourceDialog(String section) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Escolher fonte'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Câmera'),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickImage(ImageSource.camera, section);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Galeria'),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickImage(ImageSource.gallery, section);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickImage(ImageSource source, String section) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 80,
      );

      if (image != null) {
        setState(() {
          switch (section) {
            case 'fotoPrincipal':
              fotoPrincipal.clear();
              fotoPrincipal.add(File(image.path));
              break;
            case 'fotosInterior':
              fotosInterior.add(File(image.path));
              break;
            case 'fotosExterior':
              fotosExterior.add(File(image.path));
              break;
            case 'cardapio':
              cardapio.add(File(image.path));
              break;
            case 'produtos':
              produtos.add(File(image.path));
              break;
          }
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao selecionar imagem: $e')),
      );
    }
  }

  void _removeImage(String section, int index) {
    setState(() {
      switch (section) {
        case 'fotoPrincipal':
          fotoPrincipal.removeAt(index);
          break;
        case 'fotosInterior':
          fotosInterior.removeAt(index);
          break;
        case 'fotosExterior':
          fotosExterior.removeAt(index);
          break;
        case 'cardapio':
          cardapio.removeAt(index);
          break;
        case 'produtos':
          produtos.removeAt(index);
          break;
      }
    });
  }

  Widget _buildUploadArea(String text, String section, List<File> images,
      {int? minImages}) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Área de upload
          GestureDetector(
            onTap: () => _showImageSourceDialog(section),
            child: SizedBox(
              width: double.infinity,
              height: 120,
              child: CustomPaint(
                painter: DashedBorderPainter(),
                child: Container(
                  margin: const EdgeInsets.all(1),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F5),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Icon(
                          Icons.file_upload,
                          color: Color(0xFF666666),
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        text,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.blue,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Miniaturas das imagens
          if (images.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: images.asMap().entries.map((entry) {
                final index = entry.key;
                final image = entry.value;
                return Stack(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE0E0E0)),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          image,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () => _removeImage(section, index),
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],

          // Mensagem de mínimo (se aplicável)
          if (minImages != null && images.length < minImages) ...[
            const SizedBox(height: 8),
            Text(
              'Mínimo de $minImages imagem${minImages > 1 ? 'ns' : ''}',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.orange,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE0E0E0)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        const Radius.circular(8),
      ));

    // Criar efeito pontilhado
    final dashWidth = 5.0;
    final dashSpace = 5.0;
    final pathMetrics = path.computeMetrics().first;
    final distance = pathMetrics.length;
    final dashLength = dashWidth + dashSpace;
    final dashCount = (distance / dashLength).floor();

    for (int i = 0; i < dashCount; i++) {
      final start = i * dashLength;
      final end = start + dashWidth;
      if (end <= distance) {
        final startPoint = pathMetrics.getTangentForOffset(start)?.position;
        final endPoint = pathMetrics.getTangentForOffset(end)?.position;
        if (startPoint != null && endPoint != null) {
          canvas.drawLine(startPoint, endPoint, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
