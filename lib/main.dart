import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:carris_passageiro/api/api_config.dart';
import 'package:carris_passageiro/api/auth_service.dart';
import 'package:carris_passageiro/api/onboarding_service.dart';
import 'package:carris_passageiro/login/login_page.dart';
import 'package:carris_passageiro/navigation/post_login_navigation.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/session_helper.dart';
import 'package:carris_passageiro/splash_screen.dart';
import 'package:carris_passageiro/theme/colors.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Extrai token do URI (query ?token=xxx ou path /verify/TOKEN).
String? _tokenFromUri(Uri? uri) {
  if (uri == null) return null;
  final fromQuery = uri.queryParameters['token'];
  if (fromQuery != null && fromQuery.isNotEmpty) return fromQuery;
  final path = uri.pathSegments;
  if (path.length >= 2 && path[0] == 'verify' && path[1].isNotEmpty) return path[1];
  return null;
}

void main() async {
  ApiConfig.validate();
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );
  final preferencesService = PreferencesService();
  await preferencesService.init();
  SessionHelper.preferencesService = preferencesService;
  SessionHelper.onSessionExpired = () {
    final ctx = navigatorKey.currentContext;
    if (ctx == null) return;
    Navigator.of(ctx).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginPage(preferencesService: preferencesService),
      ),
      (route) => false,
    );
  };

  // Capturar link do email o mais cedo possível (antes da UI), para cold start
  try {
    final appLinks = AppLinks();
    Uri? uri = await appLinks.getInitialLink();
    String? token = uri != null ? _tokenFromUri(uri) : null;
    if (token == null || token.isEmpty) {
      final linkStr = await appLinks.getInitialLinkString();
      if (linkStr != null && linkStr.isNotEmpty) {
        try {
          token = _tokenFromUri(Uri.parse(linkStr));
        } catch (_) {}
      }
    }
    if (token != null && token.isNotEmpty) {
      await preferencesService.setPendingVerifyToken(token);
    }
  } catch (_) {}

  runApp(MyApp(preferencesService: preferencesService));
}

class MyApp extends StatefulWidget {
  final PreferencesService preferencesService;

  const MyApp({super.key, required this.preferencesService});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  StreamSubscription<Uri>? _linkSubscription;
  final AppLinks _appLinks = AppLinks();

  @override
  void initState() {
    super.initState();
    _listenToIncomingLinks();
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  /// Quando o utilizador clica no link do email com o app já aberto (ex: na tela de login).
  void _listenToIncomingLinks() {
    _linkSubscription = _appLinks.uriLinkStream.listen((Uri uri) {
      _onLinkReceived(uri);
    });
  }

  String? _tokenFromUri(Uri uri) {
    final fromQuery = uri.queryParameters['token'];
    if (fromQuery != null && fromQuery.isNotEmpty) return fromQuery;
    final path = uri.pathSegments;
    if (path.length >= 2 && path[0] == 'verify' && path[1].isNotEmpty) return path[1];
    return null;
  }

  Future<void> _onLinkReceived(Uri uri) async {
    final token = _tokenFromUri(uri);
    if (token == null || token.isEmpty) return;

    final authService = AuthService(widget.preferencesService);
    final result = await authService.verifyToken(token);

    if (!result.success) return;

    if (navigatorKey.currentState?.mounted != true) return;

    final onboardingService = OnboardingService(widget.preferencesService);
    final dest = await onboardingService.resolvePostLoginDestination();

    if (navigatorKey.currentState?.mounted != true) return;

    navigateToPostLoginDestination(
      navigatorKey.currentContext!,
      dest,
      widget.preferencesService,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Carris Passageiro',
      debugShowCheckedModeBanner: false,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.stylus},
      ),
      theme: ThemeData(
        primaryColor: AppColors.primary,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          secondary: AppColors.secondary,
        ),
        fontFamily: 'Inter',
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          systemOverlayStyle: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          ),
        ),
      ),
      home: SplashScreen(preferencesService: widget.preferencesService),
    );
  }
}
