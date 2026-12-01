import 'package:flutter/material.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/widgets/top_profile_header.dart';

class CheckinPage extends StatelessWidget {
  final VoidCallback? onOpenProfile;
  final PreferencesService? preferencesService;
  const CheckinPage({
    Key? key,
    this.onOpenProfile,
    this.preferencesService,
  }) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TopProfileHeader(
          onTap: onOpenProfile,
          preferencesService: preferencesService,
        ),
        const Expanded(child: Center(child: Text('Checkin'))),
      ],
    );
  }
}
