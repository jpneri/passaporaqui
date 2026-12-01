import 'package:flutter/services.dart';

/// Validadores e formatadores para o fluxo de criação de estabelecimentos.
class EstabelecimentoValidators {
  EstabelecimentoValidators._();

  /// Regex para email válido.
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  /// Regex para horário HH:mm (00:00 a 23:59).
  static final RegExp _horarioRegex = RegExp(r'^([01]?[0-9]|2[0-3]):[0-5][0-9]$');

  /// Prefixo fixo do telefone Portugal.
  static const String telefonePrefixo = '(351) ';

  /// Formata 9 dígitos no estilo "XXX XXX XXX".
  static String formatarTelefone9Digitos(String digits) {
    if (digits.isEmpty) return '';
    final buf = StringBuffer();
    for (int i = 0; i < digits.length && i < 9; i++) {
      if (i > 0 && i % 3 == 0) buf.write(' ');
      buf.write(digits[i]);
    }
    return buf.toString();
  }

  /// Formata dígitos completos (12) no estilo "(351) 961 204 624".
  static String formatarTelefoneMascara(String digits) {
    if (digits.isEmpty) return '';
    if (digits.length <= 9) {
      return formatarTelefone9Digitos(digits);
    }
    // 12 dígitos: (351) + 9 dígitos
    final pais = digits.substring(0, 3);
    final resto = formatarTelefone9Digitos(digits.substring(3));
    return '($pais) $resto';
  }

  /// InputFormatter para campo com prefixo fixo "(351) " — apenas 9 dígitos: "XXX XXX XXX".
  static List<TextInputFormatter> get telefoneInputFormatters => [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9]')),
        _Telefone9DigitosMaskFormatter(),
        LengthLimitingTextInputFormatter(11), // "961 204 624"
      ];

  /// Valida nome: obrigatório, não vazio, trim.
  static String? validarNome(String? valor) {
    final s = (valor ?? '').trim();
    if (s.isEmpty) return 'O nome do estabelecimento é obrigatório.';
    if (s.length > 255) return 'O nome não pode ter mais de 255 caracteres.';
    return null;
  }

  /// Valida morada: obrigatória, não vazia.
  static String? validarMorada(String? valor) {
    final s = (valor ?? '').trim();
    if (s.isEmpty) return 'A morada é obrigatória.';
    return null;
  }

  /// Valida telefone: se preenchido, deve ter pelo menos 9 dígitos.
  /// Aceita o formato com máscara "(351) XXX XXX XXX".
  static String? validarTelefone(String? valor) {
    final s = (valor ?? '').trim();
    if (s.isEmpty) return null; // opcional
    final digitos = s.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitos.length < 9) return 'O telefone deve ter pelo menos 9 dígitos.';
    if (digitos.length > 12) return 'O telefone não pode ter mais de 12 dígitos.';
    return null;
  }

  /// Valida email: se preenchido, deve ser formato válido.
  static String? validarEmail(String? valor) {
    final s = (valor ?? '').trim();
    if (s.isEmpty) return null; // opcional
    if (!_emailRegex.hasMatch(s)) {
      return 'Introduza um e-mail válido (ex: contacto@exemplo.pt).';
    }
    if (s.length > 255) return 'O e-mail não pode ter mais de 255 caracteres.';
    return null;
  }

  /// Valida horário no formato HH:mm.
  static bool isValidHorario(String? valor) {
    if (valor == null || valor.trim().isEmpty) return true;
    return _horarioRegex.hasMatch(valor.trim());
  }

  /// Valida se horário de fim é maior que o de início.
  /// 00:00 como "até" significa "fecha à meia-noite" (tratado como 24:00).
  static String? validarHorarioInicioFim(String? inicio, String? fim) {
    if (inicio == null || fim == null) return null;
    final i = inicio.trim();
    final f = fim.trim();
    if (i.isEmpty || f.isEmpty) return null;
    if (!_horarioRegex.hasMatch(i) || !_horarioRegex.hasMatch(f)) {
      return 'Formato de horário inválido. Use HH:mm (ex: 09:00).';
    }
    final iParts = i.split(':');
    final fParts = f.split(':');
    int iMin = int.parse(iParts[0]) * 60 + int.parse(iParts[1]);
    int fMin = int.parse(fParts[0]) * 60 + int.parse(fParts[1]);
    if (fMin == 0) fMin = 24 * 60; // 00:00 = fecha à meia-noite (24:00)
    if (fMin <= iMin) {
      return 'O horário "até" deve ser posterior ao "de".';
    }
    return null;
  }

  /// Valida faixa_preco: se preenchido, deve ser $, $$ ou $$$.
  static String? validarFaixaPreco(String? valor) {
    if (valor == null || valor.trim().isEmpty) return null;
    final s = valor.trim();
    if (s != '\$' && s != '\$\$' && s != '\$\$\$') {
      return 'A faixa de preço deve ser \$, \$\$ ou \$\$\$.';
    }
    return null;
  }
}

/// Formata 9 dígitos no estilo "XXX XXX XXX" (para uso com prefixo fixo "(351) ").
class _Telefone9DigitosMaskFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 9) {
      final formatted = EstabelecimentoValidators.formatarTelefone9Digitos(digits.substring(0, 9));
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
    final formatted = EstabelecimentoValidators.formatarTelefone9Digitos(digits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
