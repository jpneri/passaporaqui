import 'package:flutter/material.dart';
import 'package:carris_passageiro/home/pages/favoritos/widgets/favoritos_content.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/widgets/top_profile_header.dart';

class FavoritosPage extends StatelessWidget {
  final VoidCallback? onOpenProfile;
  final bool isSelected;
  final PreferencesService? preferencesService;

  const FavoritosPage({
    Key? key,
    this.onOpenProfile,
    this.isSelected = false,
    this.preferencesService,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TopProfileHeader(
          onTap: onOpenProfile,
          height: 140,
          preferencesService: preferencesService,
        ),
        Expanded(
          child: FavoritosContent(isSelected: isSelected),
        ),
      ],
    );
  }
}
