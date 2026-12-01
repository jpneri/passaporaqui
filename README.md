# Carris Passageiro — aplicativo Flutter

## Visão geral

Aplicativo móvel para passageiros, desenvolvido em Flutter. O app oferece autenticação por link de acesso, onboarding com estabelecimentos, check-in, votação e favoritos, reservas, jogos, cartões de fidelidade e pontos de experiência. A configuração de ambiente é aplicada no build, permitindo apontar o mesmo código para diferentes servidores sem alterar o fonte.

## Principais funcionalidades

- Autenticação por link de acesso e validação de token.
- Onboarding com pesquisa de lugares e estabelecimentos.
- Mapa com estabelecimentos e check-in.
- Votação, favoritos e avaliação de estabelecimentos.
- Reservas e confirmação de presença.
- Jogos acessados por WebView.
- Cartões de fidelidade, tickets e pontos de experiência.
- Perfil, indicações e notificações.
- Abertura do aplicativo por deep link (scheme próprio).

## Stack tecnológico

| Camada | Tecnologia |
|---|---|
| Framework | Flutter 3 com Dart 3 |
| HTTP | Pacote `http` |
| Mapas | Tiles públicos de mapas e serviço de geocodificação |
| WebView | Componente de navegador embutido para jogos |
| Armazenamento local | Preferências do dispositivo |
| Plataformas | Android, iOS, Web, Linux, macOS e Windows |

## Arquitetura

O aplicativo é organizado por domínio em `lib/`. A configuração central da API fica em `lib/api/api_config.dart` e recebe os valores no build. Os serviços HTTP por domínio ficam em `lib/api/`, as telas principais em `lib/home/`, e os fluxos de votação e favoritos em `lib/vote_fav/`.

## Estrutura de diretórios

```text
android/        Projeto Android
ios/            Projeto iOS
web/ linux/ macos/ windows/  Plataformas adicionais
lib/api/        Configuração e serviços HTTP
lib/home/       Telas principais (mapa, jogos, perfil)
lib/vote_fav/   Votação e favoritos
lib/colaborador/ Fluxos de indicação
lib/widgets/    Componentes reutilizáveis
lib/theme/      Tema e estilos
assets/         Imagens e animações do produto
pubspec.yaml    Dependências e configuração do Flutter
```

## Requisitos

- Flutter 3.0 ou superior com Dart 3.
- Android Studio ou Xcode para compilar.
- Acesso à internet para mapas e geocodificação.

## Configuração de build

Os valores de ambiente são aplicados no build. Variáveis aceitas:

| Variável | Obrigatória | Descrição |
|---|---|---|
| `API_BASE_URL` | Sim | Endereço base da API. |
| `API_PATH` | Não | Prefixo das rotas da API (por omissão, o prefixo versionado do projeto). |
| `GAME_BASE_URL` | Não | Endereço base dos jogos abertos em WebView. |
| `NOMINATIM_URL` | Não | Endereço do serviço de pesquisa de endereços. |
| `TILE_URL` | Não | Modelo de endereço dos tiles do mapa. |
| `TILE_DARK_URL` | Não | Modelo de endereço dos tiles do mapa no tema escuro. |
| `USER_AGENT_PACKAGE` | Não | Identificador enviado aos serviços de mapa. |

Exemplo de compilação (substitua o valor entre parênteses pelo endereço do ambiente):

```bash
flutter build apk --release --dart-define=API_BASE_URL=(endereco-da-api)
```

Sem `API_BASE_URL`, o aplicativo falha de forma explícita na inicialização.

## Execução local

1. Instalar as dependências do Flutter.
2. Executar ou compilar informando `API_BASE_URL` para o ambiente local.
3. Configurar o host do App Link no manifesto Android para o domínio usado no ambiente.

## Build e distribuição

- O build de release deve informar `API_BASE_URL`.
- A assinatura Android (keystore e arquivo de propriedades) não é versionada.
- O deep link por App Link exige configuração do domínio e do arquivo de verificação no servidor.

## Observações

- O repositório contém apenas o código-fonte do aplicativo e os assets do produto.
- O iOS ainda não possui deep link configurado neste projeto; apenas o scheme próprio e o App Link Android estão previstos.
- Não há credenciais, chaves ou endereços de infraestrutura no repositório.

## Licença

Código proprietário. Todos os direitos reservados ao titular do projeto.
