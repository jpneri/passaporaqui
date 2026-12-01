import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Campo de texto com validação em tempo real e feedback visual abaixo.
class CampoComValidacao extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? erro;
  final bool valido;
  final bool mostrarValido;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputType? keyboardType;
  final int? maxLines;
  final FocusNode? focusNode;
  final String? hintText;
  final String? prefixText;

  const CampoComValidacao({
    Key? key,
    required this.controller,
    required this.label,
    this.erro,
    this.valido = false,
    this.mostrarValido = true,
    this.onChanged,
    this.inputFormatters,
    this.keyboardType,
    this.maxLines = 1,
    this.focusNode,
    this.hintText,
    this.prefixText,
  }) : super(key: key);

  Color get _borderColor {
    if (erro != null && erro!.isNotEmpty) return Colors.red;
    if (valido && mostrarValido) return Colors.green;
    return const Color(0xFFE0E0E0);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            border: Border.all(color: _borderColor, width: erro != null ? 1.5 : 1),
            borderRadius: BorderRadius.circular(8),
            color: Colors.white,
          ),
          child: TextFormField(
            controller: controller,
            focusNode: focusNode,
            onChanged: onChanged,
            inputFormatters: inputFormatters,
            keyboardType: keyboardType,
            maxLines: maxLines,
            decoration: InputDecoration(
              labelText: label,
              hintText: hintText,
              prefixText: prefixText,
              prefixStyle: prefixText != null
                  ? const TextStyle(
                      fontSize: 16,
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                    )
                  : null,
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
              suffixIcon: erro != null && erro!.isNotEmpty
                  ? const Icon(Icons.error_outline, color: Colors.red, size: 20)
                  : (valido && mostrarValido
                      ? const Icon(Icons.check_circle, color: Colors.green, size: 20)
                      : null),
            ),
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        if (erro != null && erro!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.info_outline, size: 14, color: Colors.red),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  erro!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.red,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ] else if (valido && mostrarValido) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.check_circle_outline, size: 14, color: Colors.green),
              const SizedBox(width: 6),
              Text(
                'Campo preenchido corretamente',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.green[700],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
