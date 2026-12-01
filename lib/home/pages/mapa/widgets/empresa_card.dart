import 'package:flutter/material.dart';

/// Largura fixa do card para a lista horizontal "Por perto" (menor para texto mais organizado).
const double _kEmpresaCardWidth = 280.0;

/// Tamanho da thumbnail (quadrada) à esquerda do card.
const double _kThumbSize = 72.0;

/// Margem vertical do card.
const double _kEmpresaCardVerticalMargin = 6.0;

class EmpresaCard extends StatelessWidget {
  /// Imagem local (asset path). Usado quando [imageUrl] é null.
  final String? image;
  /// Imagem de rede (URL). Se definido, usa [Image.network] em vez de asset.
  final String? imageUrl;
  final String nome;
  final String endereco;
  /// Opcional: se null, a secção de avaliação não é mostrada.
  final double? nota;
  final int? reviews;
  /// true = aberto agora (bolinha verde), false = fechado (bolinha vermelha), null = cinza.
  final bool? abertoAgora;
  final bool isDarkMode;

  const EmpresaCard({
    this.image,
    this.imageUrl,
    required this.nome,
    required this.endereco,
    this.nota,
    this.reviews,
    this.abertoAgora,
    required this.isDarkMode,
    Key? key,
  }) : super(key: key);

  bool get _hasAvaliacoes =>
      (nota != null && nota! > 0) || (reviews != null && reviews! > 0);

  Widget _placeholderImage() {
    return Container(
      width: _kThumbSize,
      height: _kThumbSize,
      color: isDarkMode ? const Color(0xFF3A3A3A) : Colors.grey[300] ?? const Color(0xFFE0E0E0),
      child: Icon(
        Icons.store,
        color: isDarkMode ? Colors.grey[500] : Colors.grey[600],
        size: 28,
      ),
    );
  }

  String _formatReviews(int n) {
    return n.toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _kEmpresaCardWidth,
      margin: const EdgeInsets.symmetric(
          horizontal: 8, vertical: _kEmpresaCardVerticalMargin),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF2A2A2E) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDarkMode ? const Color(0xFF444444) : const Color(0xFF9E9E9E),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDarkMode ? 0.2 : 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Seção superior: foto + nome e endereço
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: imageUrl != null && imageUrl!.isNotEmpty
                        ? Image.network(
                            imageUrl!,
                            width: _kThumbSize,
                            height: _kThumbSize,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _placeholderImage(),
                          )
                        : (image != null && image!.isNotEmpty
                            ? Image.asset(
                                image!,
                                width: _kThumbSize,
                                height: _kThumbSize,
                                fit: BoxFit.cover,
                              )
                            : _placeholderImage()),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: abertoAgora == true
                            ? Colors.green
                            : (abertoAgora == false
                                ? Colors.red
                                : Colors.grey),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.5),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      nome,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        fontFamily: 'Inter',
                        color: isDarkMode ? Colors.white : Colors.black,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      endereco,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDarkMode ? Colors.white70 : const Color(0xFF1F252C),
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w400,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Seção inferior: avaliação ou "Seja o primeiro a avaliar"
          const SizedBox(height: 8),
          _hasAvaliacoes
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (nota != null)
                      Text(
                        nota!.toStringAsFixed(1),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: isDarkMode ? Colors.white : Colors.black,
                          fontFamily: 'Inter',
                        ),
                      ),
                    if (nota != null) const SizedBox(width: 6),
                    if (nota != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(5, (index) {
                          double diff = (nota ?? 0) - index;
                          return Icon(
                            diff >= 1
                                ? Icons.star
                                : (diff >= 0.5
                                    ? Icons.star_half
                                    : Icons.star_border),
                            size: 16,
                            color: const Color(0xFFFFC107),
                          );
                        }),
                      ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        reviews != null && reviews! > 0
                            ? '${_formatReviews(reviews!)} Reviews'
                            : '',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDarkMode ? Colors.white70 : const Color(0xFF1F252C),
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w400,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                )
              : Text(
                  'Seja o primeiro a avaliar',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDarkMode ? Colors.white70 : const Color(0xFF1F252C),
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
        ],
      ),
    );
  }
}
