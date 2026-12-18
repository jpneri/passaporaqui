import 'package:flutter/material.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:carris_passageiro/colaborador/colaborador_indicacao2_confirm_page.dart';
import 'package:carris_passageiro/api/api_config.dart';

class ColaboradorIndicacao2Page extends StatefulWidget {
  const ColaboradorIndicacao2Page({Key? key}) : super(key: key);

  @override
  State<ColaboradorIndicacao2Page> createState() =>
      _ColaboradorIndicacao2PageState();
}

class _ColaboradorIndicacao2PageState extends State<ColaboradorIndicacao2Page> {
  final TextEditingController _moradaController = TextEditingController();
  final TextEditingController _nomeController = TextEditingController();
  String? _categoriaSelecionada;
  bool _moradaValida = false;
  bool _mostraSucesso = false;
  bool _mostraNome = false;
  bool _mostraMapa = false;

  /// Lista fixa de categorias (estabelecimento) — sem chamada à API
  final List<String> _categorias = [
    'Brasileira',
    'Italiana',
    'Japonesa',
    'Portuguesa',
    'Indiana',
    'Pequeno-almoço',
    'Fast Food',
    'Chinesa',
    'Vegetariana',
    'Mexicana',
    'Doces',
    'Pastelaria',
  ];

  void _verificarMorada() {
    setState(() {
      if (_moradaController.text.trim() == 'Rua do Poço Novo 180, Cascais') {
        _moradaValida = true;
        _mostraSucesso = true;
        _mostraNome = true;
        _mostraMapa = true;
      } else {
        _moradaValida = false;
        _mostraSucesso = false;
        _mostraNome = false;
        _mostraMapa = false;
      }
    });
  }

  void _proximo() {
    if (_moradaValida && _nomeController.text.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ColaboradorIndicacao2ConfirmPage(
            nome: _nomeController.text,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Image.asset(
              'assets/images/foto_colaborador.png',
              fit: BoxFit.cover,
              height: 220,
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.only(top: 180.0, left: 0, right: 0),
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24.0, vertical: 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: const [
                            Text(
                              '2/3',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w700,
                                fontSize: 20,
                              ),
                            ),
                            SizedBox(width: 12),
                            Text(
                              'segundo indicado',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w600,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                        const Text(
                          'Categoria',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: _categoriaSelecionada,
                          items: _categorias
                              .map((cat) => DropdownMenuItem(
                                    value: cat,
                                    child: Text(cat,
                                        style: const TextStyle(
                                            fontFamily: 'Inter', fontSize: 16)),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _categoriaSelecionada = value;
                            });
                          },
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide:
                                  const BorderSide(color: Color(0xFFE0E0E0)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Morada *',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _moradaController,
                                style: const TextStyle(
                                    fontFamily: 'Inter', fontSize: 16),
                                decoration: InputDecoration(
                                  hintText: 'Rua do Poço Novo 180, Cascais',
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: _moradaValida
                                          ? const Color(0xFF0057A3)
                                          : const Color(0xFFE0E0E0),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: _moradaValida
                                          ? const Color(0xFF0057A3)
                                          : const Color(0xFFE0E0E0),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.search),
                              color: const Color(0xFF0057A3),
                              onPressed: () {
                                TapFeedback.tap();
                                _verificarMorada();
                              },
                            ),
                          ],
                        ),
                        if (_moradaValida)
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Row(
                              children: const [
                                Icon(Icons.check_circle,
                                    color: Color(0xFF0057A3), size: 20),
                                SizedBox(width: 4),
                                Text(
                                  'Rua do Poço Novo 180, Cascais',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 14,
                                    color: Color(0xFF0057A3),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (_mostraSucesso)
                          Padding(
                            padding: const EdgeInsets.only(top: 16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Incrível! Trouxe uma novidade!\nComplete os dados do estabelecimento:',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w500,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Nome *',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w500,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _nomeController,
                                  style: const TextStyle(
                                      fontFamily: 'Inter', fontSize: 16),
                                  decoration: InputDecoration(
                                    hintText: 'Izakaya Cascais',
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 12),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: const BorderSide(
                                          color: Color(0xFFE0E0E0)),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                if (_mostraMapa)
                                  SizedBox(
                                    height: 180,
                                    child: FlutterMap(
                                      options: MapOptions(
                                        center: LatLng(38.6979, -9.4205),
                                        zoom: 15,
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
                                              point: LatLng(38.6979, -9.4205),
                                              child: const Icon(
                                                  Icons.location_on,
                                                  color: Colors.red,
                                                  size: 40),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: 24),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: () {
                                      TapFeedback.tap();
                                      _proximo();
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          _nomeController.text.isNotEmpty
                                              ? const Color(0xFFFFD600)
                                              : const Color(0xFFE0E0E0),
                                      foregroundColor: Colors.black,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 16),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      textStyle: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontWeight: FontWeight.w600,
                                        fontSize: 16,
                                      ),
                                    ),
                                    child: const Text('confirmar   >'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (!_mostraSucesso)
                          Padding(
                            padding: const EdgeInsets.only(top: 24.0),
                            child: SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _moradaValida
                                    ? () {
                                        TapFeedback.tap();
                                        _proximo();
                                      }
                                    : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFE0E0E0),
                                  foregroundColor: Colors.black,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  textStyle: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                  ),
                                ),
                                child: const Text('próximo'),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
