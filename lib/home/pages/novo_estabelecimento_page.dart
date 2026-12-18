import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:carris_passageiro/api/nominatim_service.dart';
import 'package:carris_passageiro/utils/estabelecimento_validators.dart';
import 'package:carris_passageiro/widgets/campo_com_validacao.dart';
import 'dados_estabelecimento_page.dart';
import 'package:carris_passageiro/api/api_config.dart';

class NovoEstabelecimentoPage extends StatefulWidget {
  final Map<String, dynamic>? dadosIniciais;

  const NovoEstabelecimentoPage({Key? key, this.dadosIniciais}) : super(key: key);

  @override
  State<NovoEstabelecimentoPage> createState() =>
      _NovoEstabelecimentoPageState();
}

class _NovoEstabelecimentoPageState extends State<NovoEstabelecimentoPage> {
  String categoriaSelecionada = 'Culinária Oriental';
  late final TextEditingController moradaController;
  late final TextEditingController nomeController;
  int? _categoriaId;
  String? _erroMorada;
  String? _erroNome;
  LatLng? _mapPoint;

  void _validarMorada() {
    setState(() {
      _erroMorada = EstabelecimentoValidators.validarMorada(moradaController.text);
    });
  }

  void _validarNome() {
    setState(() {
      _erroNome = EstabelecimentoValidators.validarNome(nomeController.text);
    });
  }

  static const LatLng _defaultCenter = LatLng(38.6979, -9.4205);

  @override
  void initState() {
    super.initState();
    final d = widget.dadosIniciais ?? {};
    final moradaInicial = (d['morada'] ?? 'Rua do Poço Novo 180, Cascais').toString().trim();
    final nomeInicial = (d['nome'] ?? '').toString().trim();
    final vemDaBusca = d['morada'] != null && d['morada'].toString().trim().isNotEmpty;
    moradaController = TextEditingController(
      text: moradaInicial.isNotEmpty ? moradaInicial : 'Rua do Poço Novo 180, Cascais',
    );
    nomeController = TextEditingController(
      text: vemDaBusca ? '' : (nomeInicial.isNotEmpty ? nomeInicial : 'Izakaya Cascais'),
    );
    _categoriaId = d['categoria_id'] is int ? d['categoria_id'] as int : int.tryParse(d['categoria_id']?.toString() ?? '');
    categoriaSelecionada = (d['categoria_nome'] ?? '').toString().trim();
    if (categoriaSelecionada.isEmpty) categoriaSelecionada = 'Culinária Oriental';
    final lat = d['latitude'];
    final lng = d['longitude'];
    if (lat != null && lng != null) {
      _mapPoint = LatLng(
        lat is num ? lat.toDouble() : (double.tryParse(lat.toString()) ?? _defaultCenter.latitude),
        lng is num ? lng.toDouble() : (double.tryParse(lng.toString()) ?? _defaultCenter.longitude),
      );
    } else if (moradaInicial.isNotEmpty && moradaInicial != 'Rua do Poço Novo 180, Cascais') {
      _geocodeMorada(moradaInicial);
    } else {
      _mapPoint = _defaultCenter;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _validarMorada();
      _validarNome();
    });
  }

  Future<void> _geocodeMorada(String morada) async {
    final r = await NominatimService().buscarEndereco(morada);
    if (!mounted || r.isEmpty) {
      if (mounted) setState(() => _mapPoint = _defaultCenter);
      return;
    }
    final lat = double.tryParse(r.first['lat']?.toString() ?? '');
    final lon = double.tryParse(r.first['lon']?.toString() ?? '');
    if (mounted && lat != null && lon != null) {
      setState(() => _mapPoint = LatLng(lat, lon));
    } else if (mounted) {
      setState(() => _mapPoint = _defaultCenter);
    }
  }

  @override
  void dispose() {
    moradaController.dispose();
    nomeController.dispose();
    super.dispose();
  }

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
          'Novo Estabelecimento',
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
                          child: Text(
                            '1',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 2,
                          color: const Color(0xFFE0E0E0),
                        ),
                      ),
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0E0E0),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Text(
                            '2',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 2,
                          color: const Color(0xFFE0E0E0),
                        ),
                      ),
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0E0E0),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Text(
                            '3',
                            style: TextStyle(
                              color: Colors.grey,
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
                          color: Colors.grey,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Expanded(child: Container()),
                      const Text(
                        '3',
                        style: TextStyle(
                          color: Colors.grey,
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
                  // Campo Categoria
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFE0E0E0)),
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.white,
                    ),
                    child: TextFormField(
                      readOnly: true,
                      initialValue: categoriaSelecionada,
                      decoration: InputDecoration(
                        labelText: 'Categoria',
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                        floatingLabelStyle: const TextStyle(
                          color: Color(0xFF666666),
                          fontSize: 12,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        suffixIcon: const Icon(
                          Icons.keyboard_arrow_down,
                          color: Colors.black,
                        ),
                      ),
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Campo Morada
                  CampoComValidacao(
                    controller: moradaController,
                    label: 'Morada *',
                    erro: _erroMorada,
                    valido: moradaController.text.trim().isNotEmpty && _erroMorada == null,
                    mostrarValido: moradaController.text.trim().isNotEmpty,
                    onChanged: (_) => _validarMorada(),
                  ),

                  const SizedBox(height: 16),

                  // Campo Nome
                  CampoComValidacao(
                    controller: nomeController,
                    label: 'Nome *',
                    erro: _erroNome,
                    valido: nomeController.text.trim().isNotEmpty && _erroNome == null,
                    mostrarValido: nomeController.text.trim().isNotEmpty,
                    onChanged: (_) => _validarNome(),
                  ),

                  const SizedBox(height: 24),

                  // Informational Text
                  const Text(
                    'Incrível! Trouxe uma novidade!',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Complete os dados do estabelecimento:',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF666666),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Map Section (pin no endereço da morada, como no fluxo de indicação)
                  Builder(
                    builder: (context) {
                      final point = _mapPoint ?? _defaultCenter;
                      return Container(
                        width: double.infinity,
                        height: 200,
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFE0E0E0)),
                          borderRadius: BorderRadius.circular(12),
                          color: const Color(0xFFF8F9FA),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: FlutterMap(
                            options: MapOptions(
                              center: point,
                              zoom: 15.0,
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
                                    point: point,
                                    child: const Icon(
                                      Icons.location_on,
                                      color: Colors.red,
                                      size: 40,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 32),

                  // Next Button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        final nome = nomeController.text.trim();
                        final morada = moradaController.text.trim();
                        final errNome = EstabelecimentoValidators.validarNome(nome);
                        final errMorada = EstabelecimentoValidators.validarMorada(morada);
                        if (errNome != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(errNome), backgroundColor: Colors.red),
                          );
                          return;
                        }
                        if (errMorada != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(errMorada), backgroundColor: Colors.red),
                          );
                          return;
                        }
                        final d = widget.dadosIniciais ?? {};
                        final dados = <String, dynamic>{
                          'nome': nome,
                          'morada': morada,
                          'indicacao': false,
                          if (_categoriaId != null) 'categoria_id': _categoriaId,
                        };
                        if (d['latitude'] != null) dados['latitude'] = d['latitude'] is num ? (d['latitude'] as num).toDouble() : double.tryParse(d['latitude'].toString());
                        if (d['longitude'] != null) dados['longitude'] = d['longitude'] is num ? (d['longitude'] as num).toDouble() : double.tryParse(d['longitude'].toString());
                        if (d['display_name'] != null) dados['display_name'] = d['display_name'].toString();
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (context) => DadosEstabelecimentoPage(
                              dadosEstabelecimento: dados,
                            ),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.black,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Colors.black, width: 1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text(
                        'próximo',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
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
}
