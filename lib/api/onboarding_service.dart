import 'dart:convert';

import 'package:carris_passageiro/api/api_config.dart';
import 'package:carris_passageiro/session_helper.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';

/// Valores aceites pela API para frequência de uso.
/// A API exige exatamente: "Option A", "Option B", "Option C".
enum FrequenciaUso {
  optionA,
  optionB,
  optionC;

  /// Valor a enviar no PATCH (igual ao que a API aceita).
  String get apiValue => switch (this) {
        FrequenciaUso.optionA => 'Option A',
        FrequenciaUso.optionB => 'Option B',
        FrequenciaUso.optionC => 'Option C',
      };

  /// Label para mostrar na UI.
  String get displayLabel => apiValue;

  /// Converte o valor devolvido pela API (ou guardado) para o enum.
  static FrequenciaUso? fromApi(String? value) {
    if (value == null || value.isEmpty) return null;
    final v = value.trim();
    if (v == 'Option A') return FrequenciaUso.optionA;
    if (v == 'Option B') return FrequenciaUso.optionB;
    if (v == 'Option C') return FrequenciaUso.optionC;
    final lower = v.toLowerCase();
    if (lower == 'option a') return FrequenciaUso.optionA;
    if (lower == 'option b') return FrequenciaUso.optionB;
    if (lower == 'option c') return FrequenciaUso.optionC;
    return null;
  }
}

/// Destino após login: para onde navegar com base em permissões e API de onboarding.
enum PostLoginDestinationType {
  notifications,
  location,
  experiencia,
  etapas,
  colaboradorWelcome,
  colaboradorIndicacao,
  main,
}

/// Dados para retomar o fluxo (etapas dos municípios ou indicação).
class PostLoginDestination {
  final PostLoginDestinationType type;
  final int? etapasInitialStep; // 0, 1 ou 2 (índice do passo 1/3, 2/3, 3/3)
  final Set<String>? frequenta;
  final Set<String>? visitara;
  final String? frequencia;
  final int? indicacaoEtapa; // 1, 2 ou 3

  const PostLoginDestination({
    required this.type,
    this.etapasInitialStep,
    this.frequenta,
    this.visitara,
    this.frequencia,
    this.indicacaoEtapa,
  });
}

/// Preferências do utilizador devolvidas pela API de onboarding.
/// [onboardingStep]: 0 ou null = não está nos 3 passos (igual significado). 1, 2, 3 = ordem do passo (1.º, 2.º, 3.º ecrã).
class UserPreferences {
  final List<int>? municipiosFrequentes;
  final List<int>? municipiosInteresse;
  final String? frequenciaUso;
  final int onboardingStep;
  final String? onboardingCompletedAt;

  const UserPreferences({
    this.municipiosFrequentes,
    this.municipiosInteresse,
    this.frequenciaUso,
    this.onboardingStep = 0,
    this.onboardingCompletedAt,
  });

  /// Step 0 é tratado como null (não está no fluxo dos 3 passos). Só 1, 2, 3 indicam passo atual.
  bool get isInEtapasFlow => onboardingStep >= 1 && onboardingStep <= 3;

  /// Só considerado concluído quando explicitamente "Completado".
  bool get isOnboardingCompleted {
    if (onboardingCompletedAt == null || onboardingCompletedAt!.isEmpty) return false;
    return onboardingCompletedAt!.trim().toLowerCase() == 'completado';
  }

  /// True se concluiu ou pulou: não mostrar os 3 passos de municípios (tratar igual para destino).
  bool get isPuladoOrCompletado {
    if (onboardingCompletedAt == null || onboardingCompletedAt!.isEmpty) return false;
    final v = onboardingCompletedAt!.trim().toLowerCase();
    return v == 'completado' || v == 'pulado';
  }

  factory UserPreferences.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const UserPreferences(onboardingStep: 0);
    final step = json['onboarding_step'];
    final list = json['municipios_frequentes'];
    final listInteresse = json['municipios_interesse'];
    // 0 e null = mesmo significado (não está nos 3 passos). Ordem dos passos = 1, 2, 3.
    int stepValue = 0;
    if (step is int) {
      stepValue = step;
    } else if (step != null) {
      final parsed = int.tryParse(step.toString());
      stepValue = (parsed != null && parsed >= 1 && parsed <= 3) ? parsed : 0;
    }
    return UserPreferences(
      municipiosFrequentes: list is List
          ? list.map((e) => (e is int) ? e : int.tryParse(e.toString()) ?? 0).toList()
          : null,
      municipiosInteresse: listInteresse is List
          ? listInteresse
              .map((e) => (e is int) ? e : int.tryParse(e.toString()) ?? 0)
              .toList()
          : null,
      frequenciaUso: json['frequencia_uso'] as String?,
      onboardingStep: stepValue,
      // Aceitar onboarding_completed_at ou onboarding_status (API pode usar um ou outro).
      onboardingCompletedAt: (json['onboarding_completed_at'] ?? json['onboarding_status']) as String?,
    );
  }
}

/// Uma indicação do utilizador (fluxo colaborador).
/// Suporta formato antigo (uma linha por passo) e novo (uma linha por user com local_id_1/2/3, status_1/2/3).
class UserIndication {
  final int id;
  final int userId;
  final int? localId;
  final int ordemFluxo;
  final String? status;
  final String? createdAt;

  const UserIndication({
    required this.id,
    required this.userId,
    this.localId,
    required this.ordemFluxo,
    this.status,
    this.createdAt,
  });

  factory UserIndication.fromJson(Map<String, dynamic> json) {
    final userId = (json['user_id'] is int) ? json['user_id'] as int : int.tryParse(json['user_id']?.toString() ?? '') ?? 0;
    final ordemFluxo = (json['ordem_fluxo'] is int) ? json['ordem_fluxo'] as int : int.tryParse(json['ordem_fluxo']?.toString() ?? '') ?? 0;
    final localId = json['local_id'];
    final id = (json['id'] is int) ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '') ?? (userId * 10 + ordemFluxo);
    return UserIndication(
      id: id,
      userId: userId,
      localId: localId is int ? localId : (localId != null ? int.tryParse(localId.toString()) : null),
      ordemFluxo: ordemFluxo,
      status: json['status'] as String?,
      createdAt: json['created_at'] as String?,
    );
  }

  /// Constrói uma lista de 3 UserIndication a partir do formato "uma linha por user" (local_id_1/2/3, status_1/2/3).
  static List<UserIndication> listFromRow(Map<String, dynamic> row) {
    final userId = (row['user_id'] is int) ? row['user_id'] as int : int.tryParse(row['user_id']?.toString() ?? '') ?? 0;
    final createdAt = row['created_at'] as String?;
    final list = <UserIndication>[];
    for (var ordem = 1; ordem <= 3; ordem++) {
      final localIdKey = 'local_id_$ordem';
      final statusKey = 'status_$ordem';
      final localIdVal = row[localIdKey];
      final statusVal = row[statusKey] as String?;
      list.add(UserIndication(
        id: userId * 10 + ordem,
        userId: userId,
        localId: localIdVal is int ? localIdVal : (localIdVal != null ? int.tryParse(localIdVal.toString()) : null),
        ordemFluxo: ordem,
        status: statusVal,
        createdAt: createdAt,
      ));
    }
    return list;
  }
}

/// Resposta da API GET /api/v1/onboarding/dados.
class OnboardingDados {
  final UserPreferences userPreferences;
  final List<UserIndication> userIndications;

  const OnboardingDados({
    required this.userPreferences,
    this.userIndications = const [],
  });

  bool get isOnboardingCompleted => userPreferences.isOnboardingCompleted;

  /// Número de indicações consideradas concluídas (status "Completo").
  static const int requiredIndicationsCount = 3;

  /// True se o status da indicação é "Completo" (aceita também "Completado" por compatibilidade).
  static bool _isStatusCompleto(String? status) {
    if (status == null || status.trim().isEmpty) return false;
    final s = status.trim().toLowerCase();
    return s == 'completo' || s == 'completado';
  }

  /// True se o utilizador já completou o fluxo de indicação (3 indicações com status Completo e dados preenchidos).
  bool get hasCompletedIndicationFlow {
    final completed = userIndications.where((e) => _isStatusCompleto(e.status)).length;
    return completed >= requiredIndicationsCount;
  }

  /// Primeiro passo (1, 2 ou 3) que está incompleto ou em falta — para saber qual página mostrar ao retomar.
  /// Null se os 3 passos estão completos.
  int? get firstIncompleteIndicationStep {
    for (var ordem = 1; ordem <= 3; ordem++) {
      final list = userIndications.where((e) => e.ordemFluxo == ordem).toList();
      if (list.isEmpty || !_isStatusCompleto(list.first.status)) return ordem;
    }
    return null;
  }

  factory OnboardingDados.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const OnboardingDados(userPreferences: UserPreferences(onboardingStep: 0));
    }
    final prefs = json['user_preferences'];
    final indications = json['user_indications'];
    final List<UserIndication> list;
    if (indications is Map<String, dynamic> && (indications.containsKey('local_id_1') || indications.containsKey('status_1'))) {
      // Formato "uma linha por user": colunas local_id_1/2/3, status_1/2/3
      list = UserIndication.listFromRow(indications);
    } else if (indications is List && indications.isNotEmpty) {
      final first = indications.first;
      if (first is Map<String, dynamic> && (first.containsKey('local_id_1') || first.containsKey('status_1'))) {
        // API devolveu array com um objeto (uma linha por user)
        list = UserIndication.listFromRow(first);
      } else {
        // Formato antigo: array de linhas (uma por passo)
        list = indications
            .map((e) => UserIndication.fromJson(
                e is Map<String, dynamic> ? e : <String, dynamic>{}))
            .toList();
      }
    } else {
      list = const [];
    }
    return OnboardingDados(
      userPreferences: UserPreferences.fromJson(
        prefs is Map<String, dynamic> ? prefs : null,
      ),
      userIndications: list,
    );
  }
}

/// Resultado da chamada à API de onboarding (sucesso ou falha).
class OnboardingApiResult {
  final bool success;
  final OnboardingDados? dados;
  final int? statusCode;

  const OnboardingApiResult({
    required this.success,
    this.dados,
    this.statusCode,
  });
}

/// Município devolvido por GET /api/v1/onboarding/options (id é o da base de dados).
class MunicipioOption {
  final int id;
  final String nome;

  const MunicipioOption({required this.id, required this.nome});

  factory MunicipioOption.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final nome = json['nome']?.toString() ?? '';
    return MunicipioOption(
      id: id is int ? id : int.tryParse(id.toString()) ?? 0,
      nome: nome,
    );
  }
}

/// Resposta de GET /api/v1/onboarding/options (lista de municípios e opções para o onboarding).
class OnboardingOptions {
  final List<MunicipioOption> municipios;

  const OnboardingOptions({this.municipios = const []});

  factory OnboardingOptions.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const OnboardingOptions();
    final list = json['municipios'];
    if (list is! List || list.isEmpty) return const OnboardingOptions();
    final municipios = list
        .map((e) => MunicipioOption.fromJson(
            e is Map<String, dynamic> ? e : <String, dynamic>{}))
        .where((m) => m.id >= 1 && m.nome.isNotEmpty)
        .toList();
    return OnboardingOptions(municipios: municipios);
  }
}

/// Serviço que obtém o estado do onboarding/indicações na API (persistido no servidor).
class OnboardingService {
  final PreferencesService _preferencesService;

  OnboardingService(this._preferencesService);

  /// Obtém os dados de onboarding do utilizador (requer token).
  /// Em caso de erro (sem token, 401, rede) retorna [OnboardingApiResult.success] false.
  Future<OnboardingApiResult> getDados() async {
    final raw = await _preferencesService.getToken();
    if (raw == null || raw.isEmpty) {
      return const OnboardingApiResult(success: false);
    }
    final token = raw.trim();

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/onboarding/dados');
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
      }
      if (response.statusCode == 200) {
        Map<String, dynamic>? body;
        if (response.body.isNotEmpty) {
          try {
            final decoded = jsonDecode(response.body);
            body = decoded is Map<String, dynamic> ? decoded : null;
          } catch (_) {}
        }
        final dados = OnboardingDados.fromJson(body);
        return OnboardingApiResult(success: true, dados: dados, statusCode: 200);
      }

      return OnboardingApiResult(success: false, statusCode: response.statusCode);
    } catch (_) {
      return const OnboardingApiResult(success: false);
    }
  }

  /// Obtém as opções de onboarding (municípios com id+nome). IDs devolvidos são os únicos válidos para PATCH.
  /// Requer token. Retorna null em caso de erro ou resposta inválida.
  Future<OnboardingOptions?> getOnboardingOptions() async {
    final raw = await _preferencesService.getToken();
    if (raw == null || raw.isEmpty) return null;
    final token = raw.trim();

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/onboarding/options');
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
      }
      if (response.statusCode != 200 || response.body.isEmpty) return null;
      final decoded = jsonDecode(response.body);
      final body = decoded is Map<String, dynamic> ? decoded : null;
      if (body == null) return null;
      final options = OnboardingOptions.fromJson(body);
      return options.municipios.isEmpty ? null : options;
    } catch (_) {
      return null;
    }
  }

  /// Sincroniza o estado da API para as preferências locais (cache/offline).
  /// Completado ou Pulado = fluxo dos 3 passos não se mostra (marcar como concluído localmente).
  Future<void> syncToLocal(OnboardingDados dados) async {
    final completed = dados.userPreferences.isPuladoOrCompletado;
    await _preferencesService.setFluxoInicialFinalizado(completed);
    await _preferencesService.setHasCompletedPersonalization(completed);
    if (completed && dados.userPreferences.onboardingCompletedAt != null) {
      final status = dados.userPreferences.onboardingCompletedAt!.trim().toLowerCase();
      if (status.isNotEmpty) {
        await _preferencesService.setLastOnboardingStatus(status);
      }
    }
  }

  /// Ordem dos municípios (igual a PersonalizarEtapasScreen) para mapear ID → nome.
  static const List<String> _municipiosOrder = [
    'Amadora', 'Oeiras', 'Sintra', 'Cascais', 'Lisboa', 'Mafra',
    'Vila Franca de Xira', 'Odivelas', 'Loures', 'Almada', 'Seixal', 'Sesimbra',
    'Alcochete', 'Moita', 'Monjito', 'Palmela', 'Setúbal', 'Barreiro',
  ];

  /// Converte IDs da API em nomes. Se [municipiosFromApi] for fornecido, usa id→nome da API; senão usa lista fixa (fallback).
  static Set<String> _idsToNames(
    List<int>? ids, [
    List<MunicipioOption>? municipiosFromApi,
  ]) {
    if (ids == null || ids.isEmpty) return {};
    final set = <String>{};
    if (municipiosFromApi != null && municipiosFromApi.isNotEmpty) {
      final byId = {for (final m in municipiosFromApi) m.id: m.nome};
      for (final id in ids) {
        final nome = byId[id];
        if (nome != null && nome.isNotEmpty) set.add(nome);
      }
    } else {
      for (final id in ids) {
        if (id >= 1 && id <= _municipiosOrder.length) {
          set.add(_municipiosOrder[id - 1]);
        }
      }
    }
    return set;
  }

  /// Converte nomes selecionados em IDs da API usando a lista de [municipios] (GET options). Só deve ser usado com lista da API.
  static List<int> idsFromNames(List<String> names, List<MunicipioOption> municipios) {
    if (names.isEmpty || municipios.isEmpty) return [];
    final byNome = {for (final m in municipios) m.nome: m.id};
    return names
        .map((name) => byNome[name])
        .where((id) => id != null)
        .cast<int>()
        .toList();
  }

  /// Verifica se notificação está concedida.
  static Future<bool> _isNotificationGranted() async {
    try {
      final s = await Permission.notification.status.timeout(
        const Duration(seconds: 2),
        onTimeout: () => PermissionStatus.denied,
      );
      return s.isGranted;
    } catch (_) {
      return false;
    }
  }

  /// Verifica se localização está concedida.
  static Future<bool> _isLocationGranted() async {
    try {
      final s1 = await Permission.locationWhenInUse.status.timeout(
        const Duration(seconds: 2),
        onTimeout: () => PermissionStatus.denied,
      );
      if (s1.isGranted) return true;
      final s2 = await Permission.location.status.timeout(
        const Duration(seconds: 2),
        onTimeout: () => PermissionStatus.denied,
      );
      return s2.isGranted;
    } catch (_) {
      return false;
    }
  }

  /// Resolve para onde navegar após login.
  ///
  /// Regra para notificações e localização (sempre aplicada ao fazer login):
  /// - Mostrar tela de notificações **apenas** se o utilizador ainda **não** tiver concedido.
  /// - Mostrar tela de localização **apenas** se o utilizador ainda **não** tiver concedido.
  /// - Se ambas estiverem concedidas, **não** mostrar essas telas e decidir o destino pela API (experiencia, etapas, colaborador, main).
  /// Assim, as duas telas aparecem sempre que forem necessárias (ex.: após reinstalar o app) e nunca quando já permitido.
  Future<PostLoginDestination> resolvePostLoginDestination() async {
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return const PostLoginDestination(type: PostLoginDestinationType.notifications);
    }

    // Mostrar notificações se ainda não permitido OU se a tela nunca foi mostrada (evita pular no primeiro login em Android < 13, onde o status pode vir granted por padrão).
    final notifOk = await _isNotificationGranted();
    final notificacoesTelaJaMostrada = await _preferencesService.getNotificacoesTelaJaMostrada();
    if (!notifOk || !notificacoesTelaJaMostrada) {
      return const PostLoginDestination(type: PostLoginDestinationType.notifications);
    }
    // Só mostrar localização se ainda não permitido; caso contrário não mostrar.
    final locationOk = await _isLocationGranted();
    if (!locationOk) {
      return const PostLoginDestination(type: PostLoginDestinationType.location);
    }

    // Ambas concedidas: não mostrar essas telas; usar API para destino (experiencia, etapas, main, etc.).
    var result = await getDados();
    if (!result.success || result.dados == null) {
      // Retry uma vez (falha transitória de rede).
      result = await getDados();
    }
    if (!result.success || result.dados == null) {
      // Se já tínhamos fluxo completado ou status "Pulado"/"Completado" em cache local, não mostrar o fluxo "personalize a experiência".
      final fluxoFinalizado = await _preferencesService.getFluxoInicialFinalizado();
      if (fluxoFinalizado) {
        return const PostLoginDestination(type: PostLoginDestinationType.main);
      }
      final lastStatus = await _preferencesService.getLastOnboardingStatus();
      if (lastStatus == 'pulado' || lastStatus == 'completado') {
        return const PostLoginDestination(type: PostLoginDestinationType.main);
      }
      return const PostLoginDestination(type: PostLoginDestinationType.experiencia);
    }

    final dados = result.dados!;
    await syncToLocal(dados);
    final prefs = dados.userPreferences;

    // Se onboarding está Completado ou Pulado, nunca mostrar o fluxo experiência/etapas.
    if (prefs.isPuladoOrCompletado) {
      if (dados.hasCompletedIndicationFlow) {
        return const PostLoginDestination(type: PostLoginDestinationType.main);
      }
      // Nenhum registo em user_indications → mostrar welcome. Caso contrário, primeiro passo incompleto.
      if (dados.userIndications.isEmpty) {
        return const PostLoginDestination(type: PostLoginDestinationType.colaboradorWelcome);
      }
      final step = dados.firstIncompleteIndicationStep;
      return PostLoginDestination(
        type: PostLoginDestinationType.colaboradorIndicacao,
        indicacaoEtapa: step ?? 1,
      );
    }

    // Só 1, 2, 3 indicam passo no fluxo
    //; 0 = igual null → experiencia
    if (prefs.isInEtapasFlow) {
      final step = prefs.onboardingStep;
      final initialStep = step - 1;
      final options = await getOnboardingOptions();
      final municipios = options?.municipios;
      final frequenta = _idsToNames(prefs.municipiosFrequentes, municipios);
      final visitara = _idsToNames(prefs.municipiosInteresse, municipios);
      final frequencia = prefs.frequenciaUso;
      return PostLoginDestination(
        type: PostLoginDestinationType.etapas,
        etapasInitialStep: initialStep.clamp(0, 2),
        frequenta: frequenta.isNotEmpty ? frequenta : null,
        visitara: visitara.isNotEmpty ? visitara : null,
        frequencia: frequencia,
      );
    }

    return const PostLoginDestination(type: PostLoginDestinationType.experiencia);
  }

  /// Resolve para onde navegar após login com base na API (ou preferências locais se a API falhar).
  /// Retorna true = ir para MainNavigation, false = ir para PersonalizarNotificacoesScreen.
  /// Mantido para compatibilidade; preferir [resolvePostLoginDestination].
  Future<bool> resolvePostLoginGoToMain() async {
    final dest = await resolvePostLoginDestination();
    return dest.type == PostLoginDestinationType.main;
  }

  /// Converte nomes de municípios (ordem igual a [ _municipiosOrder ]) em IDs 1-based para a API.
  static List<int> municipioNamesToIds(List<String> names) {
    if (names.isEmpty) return [];
    return names
        .map((name) => _municipiosOrder.indexOf(name) + 1)
        .where((id) => id >= 1)
        .toList();
  }

  /// Atualiza o estado de onboarding no servidor (PATCH /api/v1/onboarding/status).
  /// [onboardingStep]: 0 = apenas para "Pulado" (saltou). 1, 2, 3 = passo em que o utilizador está (1.º, 2.º, 3.º ecrã).
  /// [onboardingStatus] opcional: "Pulado" ou "Completado".
  /// [municipiosFrequentes] / [municipiosInteresse] IDs (1-based) ou nomes (convertidos com [municipioNamesToIds]); [frequenciaUso] string para a API.
  /// [indicationStepEntered] ordem_fluxo 1, 2 ou 3 ao entrar na página — regista no servidor com status "Incompleto".
  /// [indicationCompleted] ordem_fluxo 1, 2 ou 3 da indicação concluída (envia user_indications com status "Completo").
  /// Retorna true se a API respondeu 200.
  Future<bool> patchStatus({
    int? onboardingStep,
    String? onboardingStatus,
    List<int>? municipiosFrequentes,
    List<int>? municipiosInteresse,
    List<String>? municipiosFrequentesNames,
    List<String>? municipiosInteresseNames,
    String? frequenciaUso,
    int? indicationStepEntered,
    int? indicationCompleted,
  }) async {
    final rawToken = await _preferencesService.getToken();
    if (rawToken == null || rawToken.isEmpty) return false;
    final token = rawToken.trim();

    final idsFrequentes = municipiosFrequentes ?? (municipiosFrequentesNames != null && municipiosFrequentesNames.isNotEmpty ? municipioNamesToIds(municipiosFrequentesNames) : null);
    final idsInteresse = municipiosInteresse ?? (municipiosInteresseNames != null && municipiosInteresseNames.isNotEmpty ? municipioNamesToIds(municipiosInteresseNames) : null);

    final Map<String, dynamic> body = {};
    // 0 = Pulado; 1, 2, 3 = passo atual (utilizador está neste passo)
    if (onboardingStep != null) {
      body['user_preferences'] = {
        'onboarding_step': onboardingStep.clamp(0, 3),
        if (onboardingStatus != null && onboardingStatus.isNotEmpty) 'onboarding_status': onboardingStatus,
        if (idsFrequentes != null && idsFrequentes.isNotEmpty) 'municipios_frequentes': idsFrequentes,
        if (idsInteresse != null && idsInteresse.isNotEmpty) 'municipios_interesse': idsInteresse,
        if (frequenciaUso != null && frequenciaUso.isNotEmpty) 'frequencia_uso': frequenciaUso,
      };
    }
    final List<Map<String, dynamic>> indicationUpdates = [];
    if (indicationStepEntered != null && indicationStepEntered >= 1 && indicationStepEntered <= 3) {
      indicationUpdates.add({'ordem_fluxo': indicationStepEntered, 'status': 'Incompleto'});
    }
    if (indicationCompleted != null && indicationCompleted >= 1 && indicationCompleted <= 3) {
      indicationUpdates.add({'ordem_fluxo': indicationCompleted, 'status': 'Completado'});
    }
    if (indicationUpdates.isNotEmpty) {
      body['user_indications'] = indicationUpdates;
    }
    if (body.isEmpty) return false;

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/onboarding/status');
    final bodyJson = jsonEncode(body);
    print('[PATCH onboarding] URL: $uri');
    print('[PATCH onboarding] BODY enviado para a API: $bodyJson');

    try {
      final response = await http.patch(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: bodyJson,
      );
      print('[PATCH onboarding] Status HTTP: ${response.statusCode}');
      print('[PATCH onboarding] Resposta da API: ${response.body}');
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
      }
      if (response.statusCode == 200 &&
          onboardingStatus != null &&
          onboardingStatus.trim().isNotEmpty) {
        final v = onboardingStatus.trim().toLowerCase();
        if (v == 'pulado' || v == 'completado') {
          await _preferencesService.setLastOnboardingStatus(v);
        }
      }
      if (response.statusCode != 200) {
        print('[PATCH onboarding] ERRO: API não retornou 200');
      }
      return response.statusCode == 200;
    } catch (e, stack) {
      print('[PATCH onboarding] Exceção: $e');
      print('[PATCH onboarding] Stack: $stack');
      return false;
    }
  }

  /// Confirma uma indicação do onboarding (POST /api/v1/onboarding/confirm-indication).
  /// [localId] id do estabelecimento escolhido, [ordem] 1..3.
  Future<bool> confirmIndication({
    required int localId,
    required int ordem,
  }) async {
    final raw = await _preferencesService.getToken();
    if (raw == null || raw.isEmpty) return false;
    final token = raw.trim();

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/onboarding/confirm-indication');
    final body = {
      'local_id': localId,
      'ordem': ordem,
    };
    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
      }
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
