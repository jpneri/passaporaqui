import 'package:flutter/material.dart';
import 'package:carris_passageiro/home/pages/novo_beneficio_etapa2_page.dart';

class NovoBeneficioPage extends StatefulWidget {
  const NovoBeneficioPage({Key? key}) : super(key: key);

  @override
  State<NovoBeneficioPage> createState() => _NovoBeneficioPageState();
}

class _NovoBeneficioPageState extends State<NovoBeneficioPage> {
  int _nivelSelecionado = 1;
  String? _tituloSelecionado;
  String? _relacionamentoSelecionado;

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
                _StepIndicator(number: 1, isActive: true),
                Container(width: 40, height: 2, color: Colors.grey[300]),
                _StepIndicator(number: 2, isActive: false),
                Container(width: 40, height: 2, color: Colors.grey[300]),
                _StepIndicator(number: 3, isActive: false),
              ],
            ),
            const SizedBox(height: 32),

            // Seleção de nível
            const Text(
              'para utilizadores em que nível?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _NivelChip('nível 1', _nivelSelecionado == 1,
                    () => setState(() => _nivelSelecionado = 1)),
                const SizedBox(width: 8),
                _NivelChip('nível 2', _nivelSelecionado == 2,
                    () => setState(() => _nivelSelecionado = 2)),
                const SizedBox(width: 8),
                _NivelChip('nível 3', _nivelSelecionado == 3,
                    () => setState(() => _nivelSelecionado = 3)),
                const SizedBox(width: 8),
                _NivelChip('nível 4', _nivelSelecionado == 4,
                    () => setState(() => _nivelSelecionado = 4)),
              ],
            ),
            const SizedBox(height: 24),

            // Filtro por título
            const Text(
              'deseja filtrar por titulo?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _TituloChip('prefeito', _tituloSelecionado == 'prefeito',
                    () => setState(() => _tituloSelecionado = 'prefeito')),
                const SizedBox(width: 8),
                _TituloChip('guru', _tituloSelecionado == 'guru',
                    () => setState(() => _tituloSelecionado = 'guru')),
                const SizedBox(width: 8),
                _TituloChip(
                    'influenciador',
                    _tituloSelecionado == 'influenciador',
                    () => setState(() => _tituloSelecionado = 'influenciador')),
              ],
            ),
            const SizedBox(height: 24),

            // Filtro por relacionamento
            const Text(
              'deseja filtrar por relacionamento?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Column(
              children: [
                _RelacionamentoChip(
                    'seguidores do perfil',
                    _relacionamentoSelecionado == 'seguidores',
                    () => setState(
                        () => _relacionamentoSelecionado = 'seguidores')),
                const SizedBox(height: 8),
                _RelacionamentoChip(
                    'fez reserva nos últimos 30 dias',
                    _relacionamentoSelecionado == 'reserva30',
                    () => setState(
                        () => _relacionamentoSelecionado = 'reserva30')),
                const SizedBox(height: 8),
                _RelacionamentoChip(
                    'fez reserva nos últimos 60 dias',
                    _relacionamentoSelecionado == 'reserva60',
                    () => setState(
                        () => _relacionamentoSelecionado = 'reserva60')),
                const SizedBox(height: 8),
                _RelacionamentoChip(
                    'fez checkin nos últimos 30 dias',
                    _relacionamentoSelecionado == 'checkin30',
                    () => setState(
                        () => _relacionamentoSelecionado = 'checkin30')),
                const SizedBox(height: 8),
                _RelacionamentoChip(
                    'fez checkin nos últimos 60 dias',
                    _relacionamentoSelecionado == 'checkin60',
                    () => setState(
                        () => _relacionamentoSelecionado = 'checkin60')),
              ],
            ),
            const SizedBox(height: 24),

            // Mensagem informativa
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFB74D), width: 1),
              ),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF9800),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.warning,
                        size: 16, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'A promoção será aplicada aos utilizadores que cumpram os critérios selecionados.',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFFFF9800),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Botão próximo
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => NovoBeneficioEtapa2Page(
                        nivelSelecionado: _nivelSelecionado,
                        tituloSelecionado: _tituloSelecionado,
                        relacionamentoSelecionado: _relacionamentoSelecionado,
                      ),
                    ),
                  );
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
  final bool isActive;
  const _StepIndicator({required this.number, required this.isActive, Key? key})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFFFFD600) : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
            color: isActive ? const Color(0xFFFFD600) : Colors.grey[400]!,
            width: 2),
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

class _NivelChip extends StatelessWidget {
  final String texto;
  final bool selecionado;
  final VoidCallback onTap;
  const _NivelChip(this.texto, this.selecionado, this.onTap, {Key? key})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selecionado ? const Color(0xFFFFD600) : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFBDBDBD), width: 1),
          ),
          child: Text(
            texto,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: selecionado ? Colors.black : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }
}

class _TituloChip extends StatelessWidget {
  final String texto;
  final bool selecionado;
  final VoidCallback onTap;
  const _TituloChip(this.texto, this.selecionado, this.onTap, {Key? key})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selecionado ? const Color(0xFFFFD600) : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFBDBDBD), width: 1),
          ),
          child: Text(
            texto,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: selecionado ? Colors.black : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }
}

class _RelacionamentoChip extends StatelessWidget {
  final String texto;
  final bool selecionado;
  final VoidCallback onTap;
  const _RelacionamentoChip(this.texto, this.selecionado, this.onTap,
      {Key? key})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: selecionado ? const Color(0xFFFFD600) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFBDBDBD), width: 1),
        ),
        child: Text(
          texto,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: selecionado ? Colors.black : Colors.black87,
          ),
        ),
      ),
    );
  }
}
