import 'package:flutter/material.dart';
import 'package:carris_passageiro/utils/estabelecimento_validators.dart';
import 'package:carris_passageiro/widgets/campo_com_validacao.dart';
import 'dados_estabelecimento_fotos_page.dart';

class DadosEstabelecimentoPage extends StatefulWidget {
  final Map<String, dynamic>? dadosEstabelecimento;

  const DadosEstabelecimentoPage({Key? key, this.dadosEstabelecimento})
      : super(key: key);

  @override
  State<DadosEstabelecimentoPage> createState() =>
      _DadosEstabelecimentoPageState();
}

class _DadosEstabelecimentoPageState extends State<DadosEstabelecimentoPage> {
  final TextEditingController telefoneController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final FocusNode telefoneFocusNode = FocusNode();
  final FocusNode emailFocusNode = FocusNode();
  /// Valores aceites pela API: "Sim, aceita" | "Não, não aceita"
  String reservasApp = 'Sim, aceita';

  // Horários de funcionamento
  Map<String, bool> diasAtivos = {
    'segunda-feira': false,
    'terça-feira': false,
    'quarta-feira': false,
    'quinta-feira': false,
    'sexta-feira': false,
    'sábado': false,
    'domingo': false,
    'feriado': false,
  };

  Map<String, String> horariosInicio = {
    'segunda-feira': '',
    'terça-feira': '',
    'quarta-feira': '',
    'quinta-feira': '',
    'sexta-feira': '',
    'sábado': '',
    'domingo': '',
    'feriado': '',
  };

  Map<String, String> horariosFim = {
    'segunda-feira': '',
    'terça-feira': '',
    'quarta-feira': '',
    'quinta-feira': '',
    'sexta-feira': '',
    'sábado': '',
    'domingo': '',
    'feriado': '',
  };

  String? _erroTelefone;
  String? _erroEmail;

  void _validarTelefone() {
    setState(() {
      final completo = EstabelecimentoValidators.telefonePrefixo + telefoneController.text.trim();
      _erroTelefone = EstabelecimentoValidators.validarTelefone(completo);
    });
  }

  void _validarEmail() {
    setState(() {
      _erroEmail = EstabelecimentoValidators.validarEmail(emailController.text);
    });
  }

  @override
  void dispose() {
    telefoneController.dispose();
    emailController.dispose();
    telefoneFocusNode.dispose();
    emailFocusNode.dispose();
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
                          child: Text(
                            '2',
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
                          color: Colors.black,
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
                  // Campo Telefone
                  CampoComValidacao(
                    controller: telefoneController,
                    label: 'Telefone',
                    hintText: 'XXX XXX XXX',
                    prefixText: EstabelecimentoValidators.telefonePrefixo,
                    erro: _erroTelefone,
                    valido: telefoneController.text.trim().isNotEmpty && _erroTelefone == null,
                    mostrarValido: telefoneController.text.trim().isNotEmpty,
                    onChanged: (_) => _validarTelefone(),
                    inputFormatters: EstabelecimentoValidators.telefoneInputFormatters,
                    keyboardType: TextInputType.phone,
                    focusNode: telefoneFocusNode,
                  ),

                  const SizedBox(height: 12),

                  // Campo Email
                  CampoComValidacao(
                    controller: emailController,
                    label: 'E-mail',
                    erro: _erroEmail,
                    valido: emailController.text.trim().isNotEmpty && _erroEmail == null,
                    mostrarValido: emailController.text.trim().isNotEmpty,
                    onChanged: (_) => _validarEmail(),
                    keyboardType: TextInputType.emailAddress,
                    focusNode: emailFocusNode,
                  ),

                  const SizedBox(height: 16),

                  // Seção Reservas App (valores aceites pela API: "Sim, aceita" | "Não, não aceita")
                  GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        builder: (ctx) => SafeArea(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ListTile(
                                title: const Text('Sim, aceita'),
                                onTap: () {
                                  setState(() => reservasApp = 'Sim, aceita');
                                  Navigator.pop(ctx);
                                },
                              ),
                              ListTile(
                                title: const Text('Não, não aceita'),
                                onTap: () {
                                  setState(() => reservasApp = 'Não, não aceita');
                                  Navigator.pop(ctx);
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFE0E0E0)),
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.white,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Aceita reservas pela app',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  reservasApp,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.keyboard_arrow_down, color: Colors.black),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Seção Horários
                  const Text(
                    'horário de funcionamento',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Lista de dias
                  ...diasAtivos.keys
                      .map((dia) => _buildDiaHorario(dia))
                      .toList(),

                  const SizedBox(height: 24),

                  // Botão Próximo
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        final tel = telefoneController.text.trim();
                        final email = emailController.text.trim();
                        final telefoneCompleto = tel.isNotEmpty ? EstabelecimentoValidators.telefonePrefixo + tel : '';
                        final errTel = EstabelecimentoValidators.validarTelefone(telefoneCompleto);
                        final errEmail = EstabelecimentoValidators.validarEmail(email);
                        if (errTel != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(errTel), backgroundColor: Colors.red),
                          );
                          return;
                        }
                        if (errEmail != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(errEmail), backgroundColor: Colors.red),
                          );
                          return;
                        }
                        final dados = Map<String, dynamic>.from(
                          widget.dadosEstabelecimento ?? {},
                        );
                        dados['telefone'] = telefoneCompleto;
                        dados['email'] = email;
                        dados['reservas_pela_app'] = reservasApp;
                        const diaToKey = {
                          'segunda-feira': 'horario_segunda',
                          'terça-feira': 'horario_terca',
                          'quarta-feira': 'horario_quarta',
                          'quinta-feira': 'horario_quinta',
                          'sexta-feira': 'horario_sexta',
                          'sábado': 'horario_sabado',
                          'domingo': 'horario_domingo',
                          'feriado': 'horario_feriados',
                        };
                        for (final entry in diaToKey.entries) {
                          final ativo = diasAtivos[entry.key] ?? false;
                          final ini = (horariosInicio[entry.key] ?? '').trim();
                          final fim = (horariosFim[entry.key] ?? '').trim();
                          if (!ativo || ini.isEmpty || fim.isEmpty) {
                            dados[entry.value] = 'Encerrado';
                            continue;
                          }
                          if (!EstabelecimentoValidators.isValidHorario(ini) || !EstabelecimentoValidators.isValidHorario(fim)) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Horário inválido em ${entry.key}. Use formato HH:mm (ex: 09:00).'),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }
                          final errHorario = EstabelecimentoValidators.validarHorarioInicioFim(ini, fim);
                          if (errHorario != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('$errHorario (${entry.key})'),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }
                          dados[entry.value] = '$ini-$fim';
                        }
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (context) => DadosEstabelecimentoFotosPage(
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
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'próximo',
                        style: TextStyle(
                          fontSize: 14,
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

  String? _erroHorarioDia(String dia) {
    if (diasAtivos[dia] != true) return null;
    final ini = (horariosInicio[dia] ?? '').trim();
    final fim = (horariosFim[dia] ?? '').trim();
    if (ini.isEmpty && fim.isEmpty) return null;
    if (!EstabelecimentoValidators.isValidHorario(ini)) {
      return 'Use formato HH:mm (ex: 09:00)';
    }
    if (fim.isNotEmpty) {
      return EstabelecimentoValidators.validarHorarioInicioFim(ini, fim);
    }
    return null;
  }

  Widget _buildDiaHorario(String dia) {
    final bool isDiaAtivo = diasAtivos[dia] ?? false;
    final erroHorario = _erroHorarioDia(dia);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Checkbox
              Checkbox(
            value: isDiaAtivo,
            onChanged: (value) {
              setState(() {
                diasAtivos[dia] = value ?? false;
                // Limpar horários quando desmarcar
                if (!(value ?? false)) {
                  horariosInicio[dia] = '';
                  horariosFim[dia] = '';
                }
              });
            },
              activeColor: Colors.black,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),

            // Nome do dia
            SizedBox(
              width: 90,
              child: Text(
                dia,
                style: TextStyle(
                  fontSize: 12,
                  color: isDiaAtivo ? Colors.black : const Color(0xFF999999),
                ),
              ),
            ),

            // Horário de início
            Expanded(
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'de',
                  style: TextStyle(
                    fontSize: 10,
                    color: isDiaAtivo
                        ? const Color(0xFF666666)
                        : const Color(0xFFCCCCCC),
                  ),
                ),
                const SizedBox(height: 2),
                GestureDetector(
                  onTap:
                      isDiaAtivo ? () => _selectTime(context, dia, true) : null,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: isDiaAtivo
                              ? const Color(0xFFE0E0E0)
                              : const Color(0xFFF0F0F0),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            horariosInicio[dia]?.isEmpty == true
                                ? '00:00'
                                : horariosInicio[dia]!,
                            style: TextStyle(
                              fontSize: 12,
                              color: isDiaAtivo
                                  ? Colors.black
                                  : const Color(0xFFCCCCCC),
                            ),
                          ),
                        ),
                        Icon(
                          Icons.access_time,
                          size: 14,
                          color: isDiaAtivo
                              ? const Color(0xFF666666)
                              : const Color(0xFFCCCCCC),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              ),
            ),

            const SizedBox(width: 12),

            // Horário de fim
            Expanded(
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'até',
                  style: TextStyle(
                    fontSize: 10,
                    color: isDiaAtivo
                        ? const Color(0xFF666666)
                        : const Color(0xFFCCCCCC),
                  ),
                ),
                const SizedBox(height: 2),
                GestureDetector(
                  onTap: isDiaAtivo
                      ? () => _selectTime(context, dia, false)
                      : null,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: isDiaAtivo
                              ? const Color(0xFFE0E0E0)
                              : const Color(0xFFF0F0F0),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            horariosFim[dia]?.isEmpty == true
                                ? '00:00'
                                : horariosFim[dia]!,
                            style: TextStyle(
                              fontSize: 12,
                              color: isDiaAtivo
                                  ? Colors.black
                                  : const Color(0xFFCCCCCC),
                            ),
                          ),
                        ),
                        Icon(
                          Icons.access_time,
                          size: 14,
                          color: isDiaAtivo
                              ? const Color(0xFF666666)
                              : const Color(0xFFCCCCCC),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              ),
            ),

            ],
          ),
          if (erroHorario != null) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 48),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 12, color: Colors.red[700]),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      erroHorario,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.red[700],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _selectTime(
      BuildContext context, String dia, bool isInicio) async {
    // Remover foco dos campos de texto
    telefoneFocusNode.unfocus();
    emailFocusNode.unfocus();

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: const TimePickerThemeData(
              backgroundColor: Colors.white,
              hourMinuteTextColor: Colors.black,
              hourMinuteColor: Color(0xFFF5F5F5),
              dialHandColor: Colors.black,
              dialBackgroundColor: Color(0xFFF5F5F5),
              dialTextColor: Colors.black,
              entryModeIconColor: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        final timeString =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';

        if (isInicio) {
          horariosInicio[dia] = timeString;
          // Validar se o horário de fim é menor que o de início (00:00 = fecha à meia-noite, não limpar)
          if (horariosFim[dia]?.isNotEmpty == true && horariosFim[dia] != '00:00') {
            final inicioTime = _parseTimeString(timeString);
            final fimTime = _parseTimeString(horariosFim[dia]!);
            if (inicioTime.isAfter(fimTime)) {
              horariosFim[dia] = '';
            }
          }
        } else {
          // Validar se o horário de fim não é menor que o de início (00:00 = fecha à meia-noite, é válido)
          if (horariosInicio[dia]?.isNotEmpty == true) {
            final inicioTime = _parseTimeString(horariosInicio[dia]!);
            final fimTime = _parseTimeString(timeString);
            final isFimMeiaNoite = timeString == '00:00';
            if (!isFimMeiaNoite && fimTime.isBefore(inicioTime)) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('O horário "até" não pode ser menor que "de"'),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }
          }
          horariosFim[dia] = timeString;
        }
      });
    }
  }

  DateTime _parseTimeString(String timeString) {
    final parts = timeString.split(':');
    final now = DateTime.now();
    return DateTime(
        now.year, now.month, now.day, int.parse(parts[0]), int.parse(parts[1]));
  }
}
