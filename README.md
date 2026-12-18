# Carris Passageiro — aplicativo Flutter

## Visão geral

Aplicativo móvel para passageiros, desenvolvido em Flutter. O app oferece autenticação por link de acesso, onboarding com estabelecimentos, check-in, votação e favoritos, reservas, jogos, cartões de fidelidade e pontos de experiência. A configuração de ambiente é aplicada no build, permitindo apontar o mesmo código para diferentes servidores sem alterar o fonte.

## Principais funcionalidades

- Autenticação por link de acesso (magic link) e validação de token.
- Onboarding com pesquisa de lugares e estabelecimentos.
- Mapa com estabelecimentos, check-in e geocodificação.
- Votação, favoritos e avaliação de estabelecimentos.
- Reservas e confirmação de presença.
- Jogos acessados por WebView (servidos pelo painel Motoristas).
- Cartões de fidelidade, tickets e pontos de experiência.
- Perfil, indicações e notificações.
- Abertura do aplicativo por deep link (App Link Android + scheme passaporaqui).

## Stack tecnológico

| Camada | Tecnologia |
|---|---|
| Framework | Flutter 3.35.x (pin 3.35.7) / Dart 3 |
| HTTP | Pacote http |
| Mapas | flutter_map + tiles configuráveis + Nominatim configurável |
| WebView | webview_flutter (jogos) |
| Armazenamento local | Preferências do dispositivo e armazenamento seguro |
| Deep links | app_links + App Link Android + scheme passaporaqui (iOS/Android) |

## Arquitetura

O aplicativo é organizado por domínio em lib/. A configuração central fica em lib/api/api_config.dart e recebe os valores no build. Os serviços HTTP por domínio ficam em lib/api/, as telas principais em lib/home/, e os fluxos de votação e favoritos em lib/vote_fav/.

## Requisitos

- Flutter 3.35.x (pin 3.35.7; ver .fvmrc; AGP 8.9.1 / Gradle 8.11.1 / Kotlin 2.1.0). **Não usar Flutter 3.50+ sem atualizar o projeto**: o Flutter 3.50 exige Gradle >= 9.3.1 e AGP >= 9.3.1, incompatíveis com o build atual.
- Android Studio/JDK 17+ e Android SDK/NDK para Android.
- Xcode e CocoaPods para iOS.
- Acesso à internet para mapas, geocodificação e jogos.

## Configuração de build (dart-define)

| Variável | Obrigatória | Descrição |
|---|---|---|
| API_BASE_URL | Sim | Endereço base da API PPA (ex.: https://ppa.exemplo.pt). |
| API_PATH | Não | Prefixo da API (por omissão /api/v1). |
| GAME_BASE_URL | Não | Endereço base dos jogos servidos pelo painel Motoristas (ex.: https://motoristas.exemplo.pt). Se vazio, os jogos não são mostrados. |
| NOMINATIM_URL | Não | Serviço de geocodificação (por omissão Nominatim público). |
| TILE_URL | Não | Modelo de tiles do mapa (claro). |
| TILE_DARK_URL | Não | Modelo de tiles do mapa (escuro). |
| USER_AGENT_PACKAGE | Não | Identificador enviado a serviços de mapa. |

Sem API_BASE_URL, o aplicativo falha de forma explícita na inicialização.

### Configuração Android (Gradle)

Em android/gradle.properties (ou via -PAPP_ID=... -PAPP_LINK_HOST=...):

| Propriedade | Descrição |
|---|---|
| APP_ID | applicationId Android final (ex.: pt.carrismetropolitana.passageiro). |
| APP_LINK_HOST | Host HTTPS do App Link (ex.: ppa.<dominio-TML>), sem https://. Deve coincidir com o host da API e com o assetlinks.json. |

### Assinatura Android

1. Copiar android/key.properties.example para android/key.properties (não versionar) e preencher com a keystore da TML.
2. Sem key.properties, o build de release usa a chave de debug (apenas para validação local; não publicar).
3. Para Play Console: usar Play App Signing e o AAB.

### iOS

- Bundle ID: ajustar PRODUCT_BUNDLE_IDENTIFIER em ios/Runner.xcodeproj (atual: com.example.carrisPassageiro).
- Assinatura/Team: configurar no Xcode com a conta Apple da TML.
- O Info.plist já inclui o scheme passaporaqui e as descrições de uso de câmara/fotos.

## Build

~~~bash
flutter pub get
flutter analyze

flutter build appbundle --release \
  --dart-define=API_BASE_URL=https://ppa.exemplo.pt \
  --dart-define=GAME_BASE_URL=https://motoristas.exemplo.pt \
  --dart-define=TILE_URL=https://tiles.exemplo.pt/{z}/{x}/{y}.png \
  --dart-define=TILE_DARK_URL=https://tiles.exemplo.pt/dark/{z}/{x}/{y}.png \
  --dart-define=NOMINATIM_URL=https://geocoder.exemplo.pt
~~~

Para Android com APP_ID/APP_LINK_HOST diferentes:
~~~bash
flutter build appbundle --release \
  --dart-define=API_BASE_URL=https://ppa.exemplo.pt \
  -PAPP_ID=pt.carrismetropolitana.passageiro \
  -PAPP_LINK_HOST=ppa.exemplo.pt
~~~

Nota: o Flutter pode não repassar -P ao Gradle em todas as versões; nesse caso editar android/gradle.properties antes do build.

Para iOS:
~~~bash
flutter build ipa --release --dart-define=API_BASE_URL=https://ppa.exemplo.pt --dart-define=GAME_BASE_URL=https://motoristas.exemplo.pt
~~~

## Login e deep links

1. O app solicita o link (POST /api/v1/auth/login); o e-mail contém https://<host>/verify?token=<magic token>.
2. Android: o App Link abre a app; a app chama GET /api/v1/auth/verify?token=... e recebe o JWT.
3. iOS: o browser abre /verify; com AUTH_AFTER_VERIFY_REDIRECT_URL=passaporaqui://verify no servidor, a página redireciona para o scheme; a app chama /api/v1/auth/verify e inicia sessão.
4. Publicar https://<host>/.well-known/assetlinks.json com o package name (APP_ID) e o SHA-256 da chave de assinatura (Play App Signing ou keystore).
5. Universal Links iOS não são necessários para este fluxo (é usado o scheme + redirect do servidor).

## Testes mínimos

- flutter analyze: 0 erros (avisos de lint não bloqueiam).
- Instalar em Android e iOS; abrir a app; login por link; onboarding; mapa/check-in; jogos; favoritos; reservas; logout.
- Testar App Link Android (link /verify abre a app) e redirect iOS (passaporaqui://).
- Com GAME_BASE_URL vazio, confirmar que a secção de jogos não é apresentada.

## Observações

- O repositório contém apenas o código-fonte do aplicativo e os assets do produto; não contém credenciais, keystores nem configurações Firebase.
- Backend, SQL e configuração de servidor estão no projeto da API PPA e no pacote de entrega.
- A assinatura de loja e os IDs finais são fornecidos pela TML.

## Licença

Código proprietário. Todos os direitos reservados ao titular do projeto.
