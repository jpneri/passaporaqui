import 'dart:io';
import 'package:flutter/material.dart';
import 'dart:async';
import 'package:image_picker/image_picker.dart';
import 'package:carris_passageiro/home/pages/novo_beneficio_etapa3_desconto_percentagem_page.dart';
import 'package:carris_passageiro/home/pages/novo_beneficio_etapa3_desconto_valor_page.dart';
import 'package:carris_passageiro/home/pages/novo_beneficio_etapa3_cartao_fidelidade_page.dart';
import 'package:carris_passageiro/home/pages/novo_beneficio_etapa3_pague1_leve2_page.dart';
import 'package:carris_passageiro/home/pages/novo_beneficio_etapa3_reserva_app_page.dart';
import 'dart:ui';

class NovoBeneficioEtapa2Page extends StatefulWidget {
  final int nivelSelecionado;
  final String? tituloSelecionado;
  final String? relacionamentoSelecionado;

  const NovoBeneficioEtapa2Page({
    Key? key,
    required this.nivelSelecionado,
    this.tituloSelecionado,
    this.relacionamentoSelecionado,
  }) : super(key: key);

  @override
  State<NovoBeneficioEtapa2Page> createState() =>
      _NovoBeneficioEtapa2PageState();
}

class _NovoBeneficioEtapa2PageState extends State<NovoBeneficioEtapa2Page>
    with TickerProviderStateMixin {
  String? _tipoBeneficioSelecionado;
  bool _necessarioReservar = true;
  bool _fotoSelecionada = false;
  Timer? _timer;
  String? _fotoUrl;
  String? _pickedImagePath;
  /// true = mostrar blur + ícone de excluir; segundo toque exclui.
  bool _showDeletePhotoOverlay = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _selecionarFoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeria'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Câmara'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final picker = ImagePicker();
    final xFile = await picker.pickImage(source: source, maxWidth: 800, imageQuality: 85);
    if (xFile == null || !mounted) return;
    setState(() {
      _pickedImagePath = xFile.path;
      _fotoSelecionada = true;
      _showDeletePhotoOverlay = false;
      // _fotoUrl permanece null até existir endpoint de upload; quando existir, preencher aqui
    });
  }

  void _desmarcarFoto() {
    setState(() {
      _fotoSelecionada = false;
      _pickedImagePath = null;
      _showDeletePhotoOverlay = false;
    });
    _timer?.cancel();
  }

  Widget _getEtapa3Page() {
    switch (_tipoBeneficioSelecionado) {
      case 'desconto_percentagem':
        return NovoBeneficioEtapa3DescontoPercentagemPage(
          nivelSelecionado: widget.nivelSelecionado,
          tituloSelecionado: widget.tituloSelecionado,
          relacionamentoSelecionado: widget.relacionamentoSelecionado,
          necessarioReservar: _necessarioReservar,
          fotoUrl: _fotoUrl,
          pickedImagePath: _pickedImagePath,
        );
      case 'desconto_valor':
        return NovoBeneficioEtapa3DescontoValorPage(
          nivelSelecionado: widget.nivelSelecionado,
          tituloSelecionado: widget.tituloSelecionado,
          relacionamentoSelecionado: widget.relacionamentoSelecionado,
          necessarioReservar: _necessarioReservar,
          fotoUrl: _fotoUrl,
          pickedImagePath: _pickedImagePath,
        );
      case 'cartao_fidelidade':
        return NovoBeneficioEtapa3CartaoFidelidadePage(
          nivelSelecionado: widget.nivelSelecionado,
          tituloSelecionado: widget.tituloSelecionado,
          relacionamentoSelecionado: widget.relacionamentoSelecionado,
          necessarioReservar: _necessarioReservar,
          fotoUrl: _fotoUrl,
          pickedImagePath: _pickedImagePath,
        );
      case 'pague1_leve2':
        return NovoBeneficioEtapa3Pague1Leve2Page(
          nivelSelecionado: widget.nivelSelecionado,
          tituloSelecionado: widget.tituloSelecionado,
          relacionamentoSelecionado: widget.relacionamentoSelecionado,
          necessarioReservar: _necessarioReservar,
          fotoUrl: _fotoUrl,
          pickedImagePath: _pickedImagePath,
        );
      case 'reserva_app':
        return NovoBeneficioEtapa3ReservaAppPage(
          nivelSelecionado: widget.nivelSelecionado,
          tituloSelecionado: widget.tituloSelecionado,
          relacionamentoSelecionado: widget.relacionamentoSelecionado,
          necessarioReservar: _necessarioReservar,
          fotoUrl: _fotoUrl,
          pickedImagePath: _pickedImagePath,
        );
      default:
        return NovoBeneficioEtapa3DescontoPercentagemPage(
          nivelSelecionado: widget.nivelSelecionado,
          tituloSelecionado: widget.tituloSelecionado,
          relacionamentoSelecionado: widget.relacionamentoSelecionado,
          necessarioReservar: _necessarioReservar,
          fotoUrl: _fotoUrl,
          pickedImagePath: _pickedImagePath,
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Indicador de progresso
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _StepIndicator(number: 1, isCompleted: true),
                Container(width: 40, height: 2, color: Colors.grey[300]),
                _StepIndicator(number: 2, isActive: true),
                Container(width: 40, height: 2, color: Colors.grey[300]),
                _StepIndicator(number: 3, isActive: false),
              ],
            ),
            const SizedBox(height: 32),

            // Tipo de benefício
            const Text(
              'Tipo de Benefício',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 16),

            // Opções de benefício
            _BeneficioOption(
              title: 'Desconto em percentagem',
              description: '[%] de desconto em pedidos acima de [€]',
              isSelected: _tipoBeneficioSelecionado == 'desconto_percentagem',
              onTap: () => setState(
                  () => _tipoBeneficioSelecionado = 'desconto_percentagem'),
            ),
            const SizedBox(height: 12),
            _BeneficioOption(
              title: 'Desconto em valor',
              description: 'Desconto de [€] em pedidos acima de [€]',
              isSelected: _tipoBeneficioSelecionado == 'desconto_valor',
              onTap: () =>
                  setState(() => _tipoBeneficioSelecionado = 'desconto_valor'),
            ),
            const SizedBox(height: 12),
            _BeneficioOption(
              title: 'Cartão Fidelidade',
              description: 'Compre [x] durante [n] dias e ganhe [€]',
              isSelected: _tipoBeneficioSelecionado == 'cartao_fidelidade',
              onTap: () => setState(
                  () => _tipoBeneficioSelecionado = 'cartao_fidelidade'),
            ),
            const SizedBox(height: 12),
            _BeneficioOption(
              title: 'Pague 1, Leve 2',
              description: 'Na compra de [x], leve [y]',
              isSelected: _tipoBeneficioSelecionado == 'pague1_leve2',
              onTap: () =>
                  setState(() => _tipoBeneficioSelecionado = 'pague1_leve2'),
            ),
            const SizedBox(height: 12),
            _BeneficioOption(
              title: 'Reserva pela App',
              description: 'Reserve pela App e ganhe [x]',
              isSelected: _tipoBeneficioSelecionado == 'reserva_app',
              onTap: () =>
                  setState(() => _tipoBeneficioSelecionado = 'reserva_app'),
            ),
            const SizedBox(height: 24),

            // Necessário reservar
            const Text(
              'é necessário reservar?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ReservaButton(
                    text: 'sim',
                    isSelected: _necessarioReservar,
                    onTap: () => setState(() => _necessarioReservar = true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ReservaButton(
                    text: 'não',
                    isSelected: !_necessarioReservar,
                    onTap: () => setState(() => _necessarioReservar = false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Foto ilustrativa
            const Text(
              'envie uma foto ilustrativa',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () {
                if (_pickedImagePath == null) {
                  _selecionarFoto();
                } else if (!_showDeletePhotoOverlay) {
                  setState(() => _showDeletePhotoOverlay = true);
                }
              },
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 160,
                    height: 90,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[300]!, width: 1),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: _pickedImagePath != null
                          ? Image.file(
                              File(_pickedImagePath!),
                              width: 160,
                              height: 90,
                              fit: BoxFit.cover,
                            )
                          : Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_photo_alternate_outlined,
                                    size: 40,
                                    color: Colors.grey[500],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Adicionar foto',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                  // Blur e lixeira: só após primeiro toque (segundo toque exclui)
                  if (_pickedImagePath != null && _showDeletePhotoOverlay) ...[
                    Positioned.fill(
                      child: GestureDetector(
                        onTap: _desmarcarFoto,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                            child: Container(
                              color: Colors.black.withOpacity(0.08),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      child: GestureDetector(
                        onTap: _desmarcarFoto,
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.75),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.delete_outline,
                              size: 30, color: Colors.black),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Botão próximo
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  if (_tipoBeneficioSelecionado != null) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => _getEtapa3Page(),
                      ),
                    );
                  }
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.black),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  'próximo',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.black),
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

class _StepIndicator extends StatelessWidget {
  final int number;
  final bool isCompleted;
  final bool isActive;

  const _StepIndicator({
    required this.number,
    this.isCompleted = false,
    this.isActive = false,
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
        color: isActive ? const Color(0xFFFFD600) : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: isActive ? const Color(0xFFFFD600) : Colors.grey[400]!,
          width: 2,
        ),
      ),
      child: Center(
        child: Text(
          number.toString(),
          style: TextStyle(
            color: isActive ? Colors.black : Colors.grey[600],
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class _BeneficioOption extends StatelessWidget {
  final String title;
  final String description;
  final bool isSelected;
  final VoidCallback onTap;

  const _BeneficioOption({
    required this.title,
    required this.description,
    required this.isSelected,
    required this.onTap,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? const Color(0xFFFFD600) : Colors.grey[300]!,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFFFD600) : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color:
                      isSelected ? const Color(0xFFFFD600) : Colors.grey[400]!,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check, size: 14, color: Colors.black)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.black : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReservaButton extends StatelessWidget {
  final String text;
  final bool isSelected;
  final VoidCallback onTap;

  const _ReservaButton({
    required this.text,
    required this.isSelected,
    required this.onTap,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFD600) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? const Color(0xFFFFD600) : Colors.grey[400]!,
            width: 1,
          ),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: isSelected ? Colors.black : Colors.black87,
          ),
        ),
      ),
    );
  }
}
