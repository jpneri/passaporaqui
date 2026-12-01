import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  static const String _isLoggedInKey = 'is_logged_in';
  static const String _tokenKey = 'token';
  static const String _userIdKey = 'user_id';
  static const String _hasSeenOnboardingKey = 'has_seen_onboarding';
  static const String _hasCompletedPersonalizationKey =
      'has_completed_personalization';
  static const String _hasSeenPersonalizationKey = 'has_seen_personalization';
  static const String _keyIsFirstAccess = 'is_first_access';
  static const String _keyShowUndergroundExplanation =
      'show_underground_explanation';
  static const String _keyQuadroSelecionado = 'quadro_selecionado';
  static const String _fluxoInicialFinalizadoKey = 'fluxo_inicial_finalizado';
  static const String _lastOnboardingStatusKey = 'last_onboarding_status';
  static const String _pendingVerifyTokenKey = 'pending_verify_token';
  static const String _userLatitudeKey = 'user_latitude';
  static const String _userLongitudeKey = 'user_longitude';
  static const String _userLocationUpdatedAtKey = 'user_location_updated_at';
  static const String _userNameKey = 'user_name';
  static const String _userEmailKey = 'user_email';
  static const String _userLevelLabelKey = 'user_level_label';
  static const String _keyIndicacoesEstabelecimentos = 'indicacoes_estabelecimentos';
  static const String _notificacoesTelaJaMostradaKey = 'notificacoes_tela_ja_mostrada';

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  Future<bool> getIsLoggedIn() async {
    return _prefs.getBool(_isLoggedInKey) ?? false;
  }

  Future<void> setIsLoggedIn(bool value) async {
    await _prefs.setBool(_isLoggedInKey, value);
  }

  /// Token JWT para chamadas à API. **Sempre** ler daqui (SharedPreferences) em cada
  /// pedido — não cachear. Ao logar, a API devolve o JWT e deve-se chamar [setToken]
  /// para o valor ficar atualizado; todas as rotas autenticadas usam este mesmo token.
  Future<String?> getToken() async {
    final raw = _prefs.getString(_tokenKey);
    final value = raw?.trim();
    // ignore: avoid_print
    print('[Preferences] getToken() — key: "$_tokenKey", tem valor: ${value != null && value.isNotEmpty ? "sim (${value.length} chars)" : "não"}');
    if (value != null && value.isNotEmpty && value.length > 50) {
      // ignore: avoid_print
      print('[Preferences] getToken() — últimos 50 chars: ...${value.substring(value.length - 50)}');
    }
    // NÃO apagar a sessão aqui — a verificação client-side pode dar falso positivo
    // (ex.: relógio do dispositivo adiantado). Deixar a API ser a autoridade:
    // se o token estiver expirado, a API devolve 401 e tratamos aí.
    if (value != null && value.isNotEmpty && _isJwtExpired(value)) {
      // ignore: avoid_print
      print('[Preferences] getToken() — token parece expirado no cliente; a enviar na mesma para a API validar');
    }
    return value;
  }

  /// Guarda o JWT recebido no login. Chamar **sempre** que a API de auth devolver token
  /// (checkValidated ou verifyToken). Todas as chamadas autenticadas usam [getToken].
  Future<void> setToken(String token) async {
    final value = token.trim();
    await _prefs.setString(_tokenKey, value);
    // ignore: avoid_print
    print('[Preferences] setToken() — key: "$_tokenKey", tamanho: ${value.length} chars');
    if (value.length > 50) {
      // ignore: avoid_print
      print('[Preferences] setToken() — últimos 50 chars: ...${value.substring(value.length - 50)}');
    }
  }

  Future<void> clearSession() async {
    await _prefs.setString(_tokenKey, '');
    await _prefs.setString(_userIdKey, '');
    await _prefs.remove(_userNameKey);
    await _prefs.remove(_userEmailKey);
    await _prefs.remove(_userLevelLabelKey);
    await _prefs.setBool(_isLoggedInKey, false);
  }

  bool _isJwtExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;
      final payload = parts[1];
      final padded = payload.length % 4 == 0
          ? payload
          : payload + ('=' * (4 - payload.length % 4));
      final decoded = utf8.decode(base64Url.decode(padded));
      final map = jsonDecode(decoded) as Map<String, dynamic>?;
      if (map == null) return false;
      final exp = map['exp'];
      if (exp is! num) return false;
      final expMs = exp.toInt() * 1000;
      // margem de 30s para evitar race
      return DateTime.now().millisecondsSinceEpoch >= (expMs - 30000);
    } catch (_) {
      return false;
    }
  }

  Future<String?> getUserId() async {
    return _prefs.getString(_userIdKey);
  }

  /// Obtém o userId: primeiro das preferências, depois extrai do JWT se não existir.
  Future<String?> getUserIdOrFromJwt() async {
    var userId = _prefs.getString(_userIdKey);
    if (userId != null && userId.trim().isNotEmpty) return userId.trim();
    final token = await getToken();
    if (token == null || token.isEmpty) return null;
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final payload = parts[1];
      final padded = payload.length % 4 == 0
          ? payload
          : payload + ('=' * (4 - payload.length % 4));
      final decoded = utf8.decode(base64Url.decode(padded));
      final map = jsonDecode(decoded) as Map<String, dynamic>?;
      if (map == null) return null;
      // Tentar várias chaves comuns do JWT (sub, user_id, id, userId, client_id)
      String? _strFromValue(dynamic v) {
        if (v == null) return null;
        if (v is num) return v.toInt().toString();
        final s = v.toString().trim();
        if (s.isEmpty || s == 'null') return null;
        return s;
      }
      const keys = ['sub', 'user_id', 'userId', 'id', 'client_id', 'uid'];
      for (final k in keys) {
        final s = _strFromValue(map[k]);
        if (s != null) {
          await setUserId(s);
          return s;
        }
      }
      // Busca case-insensitive nas chaves
      for (final entry in map.entries) {
        if (['sub', 'user_id', 'userid', 'id', 'client_id', 'uid']
            .contains(entry.key.toString().toLowerCase())) {
          final s = _strFromValue(entry.value);
          if (s != null) {
            await setUserId(s);
            return s;
          }
        }
      }
      // Fallback: user aninhado (user.id, data.user_id, etc.)
      final user = map['user'];
      if (user is Map) {
        final uid = user['id'] ?? user['user_id'] ?? user['userId'];
        final s = _strFromValue(uid);
        if (s != null) {
          await setUserId(s);
          return s;
        }
      }
      final data = map['data'];
      if (data is Map) {
        final uid = data['user_id'] ?? data['id'] ?? data['userId'];
        final s = _strFromValue(uid);
        if (s != null) {
          await setUserId(s);
          return s;
        }
      }
      // ignore: avoid_print
      print('[Preferences.getUserIdOrFromJwt] JWT payload keys: ${map.keys.toList()}');
    } catch (e) {
      // ignore: avoid_print
      print('[Preferences.getUserIdOrFromJwt] erro: $e');
    }
    return null;
  }

  Future<void> setUserId(String userId) async {
    await _prefs.setString(_userIdKey, userId);
  }

  Future<String?> getUserName() async {
    final value = _prefs.getString(_userNameKey)?.trim();
    return (value != null && value.isNotEmpty) ? value : null;
  }

  Future<void> setUserName(String? value) async {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      await _prefs.remove(_userNameKey);
      return;
    }
    await _prefs.setString(_userNameKey, trimmed);
  }

  Future<String?> getUserEmail() async {
    final value = _prefs.getString(_userEmailKey)?.trim();
    return (value != null && value.isNotEmpty) ? value : null;
  }

  Future<void> setUserEmail(String? value) async {
    final trimmed = value?.trim().toLowerCase();
    if (trimmed == null || trimmed.isEmpty) {
      await _prefs.remove(_userEmailKey);
      return;
    }
    await _prefs.setString(_userEmailKey, trimmed);
  }

  Future<String?> getUserLevelLabel() async {
    final value = _prefs.getString(_userLevelLabelKey)?.trim();
    return (value != null && value.isNotEmpty) ? value : null;
  }

  Future<void> setUserLevelLabel(String? value) async {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      await _prefs.remove(_userLevelLabelKey);
      return;
    }
    await _prefs.setString(_userLevelLabelKey, trimmed);
  }

  Future<void> saveUserDataFromMap(Map<String, dynamic>? user) async {
    if (user == null) return;
    await setUserName(_extractNameFromMap(user));
    await setUserEmail(_extractEmailFromMap(user));
    await setUserLevelLabel(_extractLevelLabelFromMap(user));
  }

  Future<String?> getUserNameOrFromJwt() async {
    final stored = await getUserName();
    if (stored != null) return stored;
    final storedEmail = await getUserEmail();
    final nameFromStoredEmail = _displayNameFromEmail(storedEmail);
    if (nameFromStoredEmail != null) {
      await setUserName(nameFromStoredEmail);
      return nameFromStoredEmail;
    }
    final payload = await _jwtPayload();
    final extracted = _extractNameFromMap(payload);
    if (extracted != null) {
      await setUserName(extracted);
    }
    return extracted;
  }

  Future<String?> getUserLevelLabelOrFromJwt() async {
    final stored = await getUserLevelLabel();
    if (stored != null) return stored;
    final payload = await _jwtPayload();
    final extracted = _extractLevelLabelFromMap(payload);
    if (extracted != null) {
      await setUserLevelLabel(extracted);
    }
    return extracted;
  }

  Future<Map<String, dynamic>?> _jwtPayload() async {
    final token = await getToken();
    if (token == null || token.isEmpty) return null;
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final payload = parts[1];
      final padded = payload.length % 4 == 0
          ? payload
          : payload + ('=' * (4 - payload.length % 4));
      final decoded = utf8.decode(base64Url.decode(padded));
      return jsonDecode(decoded) as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  String? _extractNameFromMap(Map<String, dynamic>? map) {
    if (map == null) return null;
    String? read(dynamic value) {
      final str = value?.toString().trim();
      if (str == null || str.isEmpty || str.toLowerCase() == 'null') return null;
      return str;
    }

    const keys = [
      'nome',
      'name',
      'full_name',
      'display_name',
      'user_name',
      'username',
    ];
    for (final key in keys) {
      final value = read(map[key]);
      if (value != null) return value;
    }

    const emailKeys = ['email', 'mail', 'user_email'];
    for (final key in emailKeys) {
      final email = read(map[key]);
      final pretty = _displayNameFromEmail(email);
      if (pretty != null) return pretty;
    }

    final user = map['user'];
    if (user is Map<String, dynamic>) {
      final nested = _extractNameFromMap(user);
      if (nested != null) return nested;
    }

    final data = map['data'];
    if (data is Map<String, dynamic>) {
      final nested = _extractNameFromMap(data);
      if (nested != null) return nested;
    }
    return null;
  }

  String? _extractEmailFromMap(Map<String, dynamic>? map) {
    if (map == null) return null;
    const emailKeys = ['email', 'mail', 'user_email'];
    for (final key in emailKeys) {
      final value = map[key]?.toString().trim();
      if (value != null && value.isNotEmpty && value.contains('@')) {
        return value;
      }
    }

    final user = map['user'];
    if (user is Map<String, dynamic>) {
      final nested = _extractEmailFromMap(user);
      if (nested != null) return nested;
    }

    final data = map['data'];
    if (data is Map<String, dynamic>) {
      final nested = _extractEmailFromMap(data);
      if (nested != null) return nested;
    }
    return null;
  }

  String? _displayNameFromEmail(String? email) {
    if (email == null || email.isEmpty || !email.contains('@')) return null;
    final local = email.split('@').first.trim();
    if (local.isEmpty) return null;
    final words = local
        .replaceAll(RegExp(r'[._-]+'), ' ')
        .split(RegExp(r'\s+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (words.isEmpty) return null;
    return words
        .map((word) =>
            word.substring(0, 1).toUpperCase() +
            (word.length > 1 ? word.substring(1).toLowerCase() : ''))
        .join(' ');
  }

  String? _extractLevelLabelFromMap(Map<String, dynamic>? map) {
    if (map == null) return null;
    String? readText(dynamic value) {
      final str = value?.toString().trim();
      if (str == null || str.isEmpty || str.toLowerCase() == 'null') return null;
      return str;
    }

    const textKeys = [
      'nivel_titulo',
      'nivelTitulo',
      'titulo',
      'rank',
      'level_label',
      'levelLabel',
    ];
    for (final key in textKeys) {
      final value = readText(map[key]);
      if (value != null) return value;
    }

    const numericKeys = ['nivel', 'level'];
    for (final key in numericKeys) {
      final value = map[key];
      if (value is num) return 'NIVEL ${value.toInt()}';
      final parsed = int.tryParse(value?.toString() ?? '');
      if (parsed != null) return 'NIVEL $parsed';
    }

    final user = map['user'];
    if (user is Map<String, dynamic>) {
      final nested = _extractLevelLabelFromMap(user);
      if (nested != null) return nested;
    }

    final data = map['data'];
    if (data is Map<String, dynamic>) {
      final nested = _extractLevelLabelFromMap(data);
      if (nested != null) return nested;
    }
    return null;
  }

  Future<bool> getHasSeenOnboarding() async {
    return _prefs.getBool(_hasSeenOnboardingKey) ?? false;
  }

  Future<void> setHasSeenOnboarding(bool value) async {
    await _prefs.setBool(_hasSeenOnboardingKey, value);
  }

  Future<bool> getHasCompletedPersonalization() async {
    return _prefs.getBool(_hasCompletedPersonalizationKey) ?? false;
  }

  Future<void> setHasCompletedPersonalization(bool value) async {
    await _prefs.setBool(_hasCompletedPersonalizationKey, value);
  }

  Future<bool> getHasSeenPersonalization() async {
    return _prefs.getBool(_hasSeenPersonalizationKey) ?? false;
  }

  Future<void> setHasSeenPersonalization(bool value) async {
    await _prefs.setBool(_hasSeenPersonalizationKey, value);
  }

  Future<bool> getFluxoInicialFinalizado() async {
    return _prefs.getBool(_fluxoInicialFinalizadoKey) ?? false;
  }

  Future<void> setFluxoInicialFinalizado(bool value) async {
    await _prefs.setBool(_fluxoInicialFinalizadoKey, value);
  }

  /// True se a tela de notificações já foi mostrada nesta instalação (evita pular no primeiro login em Android < 13).
  Future<bool> getNotificacoesTelaJaMostrada() async {
    return _prefs.getBool(_notificacoesTelaJaMostradaKey) ?? false;
  }

  Future<void> setNotificacoesTelaJaMostrada(bool value) async {
    await _prefs.setBool(_notificacoesTelaJaMostradaKey, value);
  }

  /// Último status de onboarding conhecido ("pulado" ou "completado"). Usado quando a API falha para não mostrar o fluxo "personalize a experiência".
  Future<String?> getLastOnboardingStatus() async {
    final v = _prefs.getString(_lastOnboardingStatusKey)?.trim().toLowerCase();
    return (v != null && v.isNotEmpty) ? v : null;
  }

  Future<void> setLastOnboardingStatus(String? value) async {
    if (value == null || value.isEmpty) {
      await _prefs.remove(_lastOnboardingStatusKey);
    } else {
      await _prefs.setString(_lastOnboardingStatusKey, value.trim().toLowerCase());
    }
  }

  /// Token do link de validação capturado no arranque (para processar no Splash).
  Future<String?> getPendingVerifyToken() async {
    return _prefs.getString(_pendingVerifyTokenKey);
  }

  Future<void> setPendingVerifyToken(String? token) async {
    if (token == null || token.isEmpty) {
      await _prefs.remove(_pendingVerifyTokenKey);
    } else {
      await _prefs.setString(_pendingVerifyTokenKey, token);
    }
  }

  Future<void> clearAll() async {
    // Salva o valor atual do fluxo_inicial_finalizado
    final fluxoFinalizado = await getFluxoInicialFinalizado();
    await _prefs.clear();
    // Restaura o valor do fluxo_inicial_finalizado
    await setFluxoInicialFinalizado(fluxoFinalizado);
  }

  static Future<bool> isFirstAccess() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsFirstAccess) ?? true;
  }

  static Future<void> setFirstAccess(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsFirstAccess, value);
  }

  static Future<bool> shouldShowUndergroundExplanation() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyShowUndergroundExplanation) ?? true;
  }

  static Future<void> setShowUndergroundExplanation(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyShowUndergroundExplanation, value);
  }

  /// Índice do quadro do perfil selecionado pelo utilizador (0 por defeito).
  static Future<int> getQuadroSelecionado() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyQuadroSelecionado) ?? 0;
  }

  static Future<void> setQuadroSelecionado(int index) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyQuadroSelecionado, index);
  }

  // --- Localização do utilizador (atualizada em tempo real quando há permissão) ---

  Future<double?> getUserLatitude() async {
    final v = _prefs.getString(_userLatitudeKey);
    if (v == null) return null;
    return double.tryParse(v);
  }

  Future<double?> getUserLongitude() async {
    final v = _prefs.getString(_userLongitudeKey);
    if (v == null) return null;
    return double.tryParse(v);
  }

  Future<DateTime?> getUserLocationUpdatedAt() async {
    final v = _prefs.getString(_userLocationUpdatedAtKey);
    if (v == null) return null;
    final ms = int.tryParse(v);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> setUserLocation(double latitude, double longitude) async {
    await _prefs.setString(_userLatitudeKey, latitude.toString());
    await _prefs.setString(_userLongitudeKey, longitude.toString());
    await _prefs.setString(
      _userLocationUpdatedAtKey,
      DateTime.now().millisecondsSinceEpoch.toString(),
    );
  }

  /// Guarda nome, morada e id (opcional) de um estabelecimento indicado na etapa (1, 2 ou 3).
  Future<void> setIndicacaoEstabelecimento(
    int etapa,
    String nome,
    String morada, {
    int? id,
  }) async {
    final key = '${_keyIndicacoesEstabelecimentos}_$etapa';
    final data = <String, dynamic>{
      'nome': nome.trim(),
      'morada': morada.trim(),
    };
    if (id != null && id > 0) data['id'] = id;
    await _prefs.setString(key, jsonEncode(data));
  }

  /// Retorna os 3 estabelecimentos indicados (por ordem 1, 2, 3) ou null se incompleto.
  /// Cada item tem nome, morada e opcionalmente id (para favoritar).
  Future<List<Map<String, dynamic>>?> getIndicacoesEstabelecimentos() async {
    final list = <Map<String, dynamic>>[];
    for (int i = 1; i <= 3; i++) {
      final key = '${_keyIndicacoesEstabelecimentos}_$i';
      final raw = _prefs.getString(key);
      if (raw == null || raw.isEmpty) return null;
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        final item = <String, dynamic>{
          'nome': (map['nome'] ?? '').toString(),
          'morada': (map['morada'] ?? '').toString(),
        };
        final rawId = map['id'];
        if (rawId != null) {
          final id = rawId is int ? rawId : int.tryParse(rawId.toString());
          if (id != null && id > 0) item['id'] = id;
        }
        list.add(item);
      } catch (_) {
        return null;
      }
    }
    return list;
  }
}
