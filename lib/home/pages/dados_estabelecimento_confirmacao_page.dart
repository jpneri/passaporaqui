import 'package:flutter/material.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';

class DadosEstabelecimentoConfirmacaoPage extends StatelessWidget {
  final Map<String, dynamic>? estabelecimento;

  const DadosEstabelecimentoConfirmacaoPage({
    Key? key,
    this.estabelecimento,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final est = estabelecimento ?? {};
    final nome = (est['nome'] ?? '').toString().trim().isNotEmpty
        ? est['nome'].toString()
        : 'Estabelecimento';
    final morada = (est['morada'] ?? '').toString().trim().isNotEmpty
        ? est['morada'].toString()
        : 'Morada indisponível';
    String? fotoPrincipalUrl = est['foto_principal']?.toString();
    if (fotoPrincipalUrl == null || !fotoPrincipalUrl.startsWith('http')) {
      final fotos = est['fotos'];
      if (fotos is List && fotos.isNotEmpty) {
        for (final f in fotos) {
          if (f is Map) {
            final link = f['link']?.toString();
            if (link != null && link.startsWith('http')) {
              final tipo = f['tipo_foto']?.toString() ?? '';
              if (tipo == 'principal') {
                fotoPrincipalUrl = link;
                break;
              }
              fotoPrincipalUrl ??= link;
            }
          }
        }
      }
    }

    return Scaffold(
      backgroundColor: Color(0xFFD8DCD8),
      body: Column(
        children: [
          // Topo com imagem de fundo
          SizedBox(
            width: double.infinity,
            height: 350,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: -50, // aumenta o valor negativo para descer mais a imagem
                  child: Image.asset(
                    'assets/images/img_gerente.png',
                    width: double.infinity,
                    height: 380,
                    fit: BoxFit.contain,
                  ),
                ),
              ],
            ),
          ),

          // Parte branca com bordas arredondadas no topo
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(60),
                topRight: Radius.circular(60),
              ),
              child: Container(
                width: double.infinity,
                color: Colors.white,
                child: Column(
                  children: [
          // Indicador de progresso
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Column(
              children: [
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
                          child: Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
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
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Card do estabelecimento
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFCCCCCC),
                        width: 1.5,
                      ),
        
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: fotoPrincipalUrl != null
                              ? Image.network(
                                  fotoPrincipalUrl,
                                  width: 60,
                                  height: 60,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _buildPlaceholderFoto(),
                                )
                              : _buildPlaceholderFoto(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                nome,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                morada,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  color: Color(0xFF666666),
                                  height: 1.3,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Texto principal
                  RichText(
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 32,
                        color: Colors.black,
                        height: 1.2,
                      ),
                      children: [
                        TextSpan(
                          text: 'lorem ipsum dolor\n',
                          style: TextStyle(
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        TextSpan(
                          text: 'sit amet, ',
                          style: TextStyle(
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        TextSpan(
                          text: 'consec!',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Parágrafo
                  const Text(
                    'Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaeca.',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: Colors.black,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Botão "a minha conta"
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        TapFeedback.tap();
                        Navigator.of(context)
                            .popUntil((route) => route.isFirst);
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
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Text(
                            'a minha conta',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 24,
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
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderFoto() {
    return Container(
      width: 60,
      height: 60,
      color: const Color(0xFFEDEDED),
      child: const Icon(
        Icons.storefront,
        color: Color(0xFF9E9E9E),
        size: 28,
      ),
    );
  }
}
