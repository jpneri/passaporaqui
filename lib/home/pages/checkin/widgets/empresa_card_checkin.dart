import 'package:flutter/material.dart';

class EmpresaCardCheckin extends StatelessWidget {
  /// Imagem local (asset). Usado quando [imageUrl] é null.
  final String? image;
  /// Imagem de rede (URL). Se definido, usa [Image.network] em vez de asset.
  final String? imageUrl;
  final String nome;
  final String endereco;
  final double nota;
  final int reviews;
  /// true = online (bolinha verde), false = offline (bolinha vermelha), null = cinza.
  final bool? abertoAgora;
  /// Chamado ao premir "estou aqui" (fazer check-in).
  final VoidCallback? onEstouAquiPressed;
  /// Quando true, mostra "Aguarde..." e desativa o botão (simula envio).
  final bool isLoading;
  const EmpresaCardCheckin({
    this.image,
    this.imageUrl,
    required this.nome,
    required this.endereco,
    required this.nota,
    required this.reviews,
    this.abertoAgora,
    this.onEstouAquiPressed,
    this.isLoading = false,
    Key? key,
  }) : super(key: key);

  Widget _placeholderImage(double size) {
    return Container(
      width: size,
      height: size,
      color: const Color(0xFFE0E0E0),
      child: Icon(Icons.store, color: Colors.grey[600], size: 28),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxH = constraints.maxHeight;
        final hasBoundedHeight = maxH != double.infinity && maxH > 0;

        // Margem vertical: reserva espaço para não dar overflow
        final marginV = hasBoundedHeight ? 6.0 : 8.0;
        final contentMaxH = hasBoundedHeight ? (maxH - marginV * 2 - 4) : null;

        // Modo "grande" só com bastante espaço; normal e compacto um pouco mais baixos
        final isLarge = hasBoundedHeight && maxH >= 240;
        final padding = isLarge ? 12.0 : (hasBoundedHeight && maxH < 190 ? 9.0 : 11.0);
        final imageSize = isLarge ? 60.0 : (hasBoundedHeight && maxH < 190 ? 52.0 : 56.0);
        final titleSize = isLarge ? 17.0 : (hasBoundedHeight && maxH < 190 ? 15.0 : 16.0);
        final addressSize = isLarge ? 14.0 : (hasBoundedHeight && maxH < 190 ? 12.0 : 13.0);
        final ratingSize = isLarge ? 15.0 : (hasBoundedHeight && maxH < 190 ? 13.0 : 14.0);
        final starSize = isLarge ? 18.0 : (hasBoundedHeight && maxH < 190 ? 15.0 : 16.0);
        final spacing = isLarge ? 10.0 : (hasBoundedHeight && maxH < 190 ? 5.0 : 8.0);
        final buttonPadding = isLarge ? 10.0 : (hasBoundedHeight && maxH < 190 ? 7.0 : 9.0);

        Widget content = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: imageUrl != null && imageUrl!.isNotEmpty
                          ? Image.network(
                              imageUrl!,
                              width: imageSize,
                              height: imageSize,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _placeholderImage(imageSize),
                            )
                          : (image != null && image!.isNotEmpty
                              ? Image.asset(
                                  image!,
                                  width: imageSize,
                                  height: imageSize,
                                  fit: BoxFit.cover,
                                )
                              : _placeholderImage(imageSize)),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: abertoAgora == true
                              ? Colors.green
                              : (abertoAgora == false
                                  ? Colors.red
                                  : Colors.grey),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(width: isLarge ? 12 : 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        nome,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: titleSize,
                          fontFamily: 'Inter',
                          color: Colors.black,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        endereco,
                        style: TextStyle(
                          fontSize: addressSize,
                          color: const Color(0xFF444444),
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w400,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: isLarge ? 8 : 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            nota.toStringAsFixed(1),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: ratingSize,
                              color: Colors.black,
                              fontFamily: 'Inter',
                            ),
                          ),
                          SizedBox(width: isLarge ? 8 : 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(5, (index) {
                              return Icon(
                                index < nota.round()
                                    ? Icons.star
                                    : Icons.star_border,
                                size: starSize,
                                color: Colors.amber,
                              );
                            }),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '${reviews.toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (Match m) => "${m[1]}.")} Reviews',
                              style: TextStyle(
                                fontSize: addressSize - 1,
                                color: const Color(0xFF888888),
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w400,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: spacing),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: isLoading ? null : onEstouAquiPressed,
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  side: const BorderSide(color: Color(0xFFB0B0B0), width: 1),
                  padding: EdgeInsets.symmetric(vertical: buttonPadding),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  textStyle: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                    fontSize: ratingSize,
                  ),
                ),
                child: isLoading
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.grey[700],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text('Aguarde...', textAlign: TextAlign.center),
                        ],
                      )
                    : const Text('estou aqui', textAlign: TextAlign.center),
              ),
            ),
          ],
        );

        if (contentMaxH != null && contentMaxH > 0) {
          content = ConstrainedBox(
            constraints: BoxConstraints(maxHeight: contentMaxH),
            child: content,
          );
        }

        return Container(
          width: 340,
          margin: EdgeInsets.symmetric(horizontal: 8, vertical: marginV),
          padding: EdgeInsets.all(padding),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFB0B0B0),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: content,
        );
      },
    );
  }
}
