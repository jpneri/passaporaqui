import 'package:flutter/material.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:carris_passageiro/home/pages/novo_beneficio_confirmacao_page.dart';

class NovoBeneficioEtapa3CartaoFidelidadePage extends StatefulWidget {
  final int nivelSelecionado;
  final String? tituloSelecionado;
  final String? relacionamentoSelecionado;
  final bool necessarioReservar;
  final String? fotoUrl;
  final String? pickedImagePath;

  const NovoBeneficioEtapa3CartaoFidelidadePage({
    Key? key,
    required this.nivelSelecionado,
    this.tituloSelecionado,
    this.relacionamentoSelecionado,
    required this.necessarioReservar,
    this.fotoUrl,
    this.pickedImagePath,
  }) : super(key: key);

  @override
  State<NovoBeneficioEtapa3CartaoFidelidadePage> createState() =>
      _NovoBeneficioEtapa3CartaoFidelidadePageState();
}

class _NovoBeneficioEtapa3CartaoFidelidadePageState
    extends State<NovoBeneficioEtapa3CartaoFidelidadePage> {
  final TextEditingController _itemController =
      TextEditingController(text: 'um almoço executivo');
  final TextEditingController _comprasController =
      TextEditingController(text: '5');
  final TextEditingController _premioController =
      TextEditingController(text: 'um café expresso');
  final TextEditingController _dataInicioController =
      TextEditingController(text: '12/12/2024');
  final TextEditingController _dataFimController =
      TextEditingController(text: '12/02/2025');
  final TextEditingController _descricaoController = TextEditingController(
    text:
        'Limitado a 10 utilizações por cliente, forneça o código PASSAPORAQUI à chegada.',
  );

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
                _StepIndicator(number: 2, isCompleted: true),
                Container(width: 40, height: 2, color: Colors.grey[300]),
                _StepIndicator(number: 3, isActive: true),
              ],
            ),
            const SizedBox(height: 32),

            // Preview do benefício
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
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(fontSize: 16, color: Colors.black),
                      children: [
                        const TextSpan(text: 'Compre ['),
                        TextSpan(
                          text: _itemController.text,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const TextSpan(text: '] durante ['),
                        TextSpan(
                          text: _comprasController.text,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const TextSpan(text: '] dias e ganhe ['),
                        TextSpan(
                          text: _premioController.text,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const TextSpan(text: ']'),
                      ],
                    ),
                  ),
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
            const SizedBox(height: 24),

            // Campos de entrada
            _FormField(
              label: 'Que item deve ser comprado ou qual valor mínimo?',
              controller: _itemController,
            ),
            const SizedBox(height: 16),
            _FormField(
              label: 'Após quantas compras recorrentes?',
              controller: _comprasController,
            ),
            const SizedBox(height: 16),
            _FormField(
              label: 'O que ganha o utilizador?',
              controller: _premioController,
            ),
            const SizedBox(height: 16),
            _FormField(
              label: 'Data de início',
              controller: _dataInicioController,
            ),
            const SizedBox(height: 16),
            _FormField(
              label: 'Data de fim',
              controller: _dataFimController,
            ),
            const SizedBox(height: 16),
            _FormField(
              label: 'Outros critérios e texto de descrição *',
              controller: _descricaoController,
              maxLines: 3,
            ),
            const SizedBox(height: 32),

            // Botão confirmar
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  TapFeedback.tap();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => NovoBeneficioConfirmacaoPage(
                        nivelSelecionado: widget.nivelSelecionado,
                        tituloSelecionado: widget.tituloSelecionado,
                        relacionamentoSelecionado:
                            widget.relacionamentoSelecionado,
                        necessarioReservar: widget.necessarioReservar,
                        tipoBeneficio: 'cartao_fidelidade',
                        dadosBeneficio: {
                          'item': _itemController.text,
                          'quantidade': _comprasController.text,
                          'dias': '30',
                          'premio': _premioController.text,
                          'dataInicio': _dataInicioController.text,
                          'dataFim': _dataFimController.text,
                          'descricao': _descricaoController.text,
                        },
                        fotoUrl: widget.fotoUrl,
                        pickedImagePath: widget.pickedImagePath,
                      ),
                    ),
                  );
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
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'confirmar',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward, size: 20),
                  ],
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
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey[400]!),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
      ],
    );
  }
}
