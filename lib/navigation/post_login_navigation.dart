import 'package:flutter/material.dart';
import 'package:carris_passageiro/api/onboarding_service.dart';
import 'package:carris_passageiro/colaborador/colaborador_indicacao_page.dart';
import 'package:carris_passageiro/colaborador/colaborador_welcome_page.dart';
import 'package:carris_passageiro/home/main_navigation.dart';
import 'package:carris_passageiro/home/personalizar_etapas_screen.dart';
import 'package:carris_passageiro/home/personalizar_experiencia_screen.dart';
import 'package:carris_passageiro/home/personalizar_localizacao_screen.dart';
import 'package:carris_passageiro/home/personalizar_notificacoes_screen.dart';
import 'package:carris_passageiro/services/preferences_service.dart';

/// Navega para o ecrã correto após login com base em [dest].
void navigateToPostLoginDestination(
  BuildContext context,
  PostLoginDestination dest,
  PreferencesService prefs,
) {
  switch (dest.type) {
    case PostLoginDestinationType.notifications:
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => PersonalizarNotificacoesScreen(
            preferencesService: prefs,
          ),
        ),
      );
      break;
    case PostLoginDestinationType.location:
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => PersonalizarLocalizacaoScreen(
            preferencesService: prefs,
          ),
        ),
      );
      break;
    case PostLoginDestinationType.experiencia:
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => PersonalizarExperienciaScreen(
            preferencesService: prefs,
            onNext: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => PersonalizarEtapasScreen(
                    preferencesService: prefs,
                    desativarVideo: false,
                  ),
                ),
              );
            },
          ),
        ),
      );
      break;
    case PostLoginDestinationType.etapas:
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => PersonalizarEtapasScreen(
            preferencesService: prefs,
            desativarVideo: false,
            initialStep: dest.etapasInitialStep ?? 0,
            initialFrequenta: dest.frequenta,
            initialVisitara: dest.visitara,
            initialFrequencia: dest.frequencia,
          ),
        ),
      );
      break;
    case PostLoginDestinationType.colaboradorWelcome:
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const ColaboradorWelcomePage(),
        ),
      );
      break;
    case PostLoginDestinationType.colaboradorIndicacao:
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ColaboradorIndicacaoPage(
            etapa: dest.indicacaoEtapa ?? 1,
          ),
        ),
      );
      break;
    case PostLoginDestinationType.main:
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => MainNavigation(
            preferencesService: prefs,
          ),
        ),
      );
      break;
  }
}
