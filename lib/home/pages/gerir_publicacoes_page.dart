import 'dart:io';
import 'package:flutter/material.dart';
import 'dart:ui';

import 'package:image_picker/image_picker.dart';
import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/home/pages/editar_publicacao_page.dart';
import 'package:carris_passageiro/services/preferences_service.dart';

class GerirPublicacoesPage extends StatefulWidget {
  const GerirPublicacoesPage({Key? key}) : super(key: key);

  @override
  State<GerirPublicacoesPage> createState() => _GerirPublicacoesPageState();
}

class _GerirPublicacoesPageState extends State<GerirPublicacoesPage>
    with TickerProviderStateMixin {
  final TextEditingController _novaPublicacaoController =
      TextEditingController();
  bool _showPlaceholder = true;

  // Sistema de curtidas (sincronizado com API: likes_count, user_has_liked)
  final Map<String, bool> _curtidas = {};
  final Map<String, int> _contadorCurtidas = {};

  // Dados da API (gerir publicações dinâmico)
  List<Map<String, dynamic>>? _posts;
  String? _error;
  int? _estabelecimentoId;
  String? _estabelecimentoNome;
  bool _isLoading = true;
  bool _isPublishing = false;

  // Controladores de animação
  final Map<String, AnimationController> _animationControllers = {};
  final Map<String, Animation<double>> _scaleAnimations = {};

  // Menu personalizar expandido
  bool _showExpandedMenu = false;
  bool _showImagePreview = false;
  bool _showCalendarPreview = false;
  bool _showDiscountPreview = false;
  bool _showImageDeleteIcon = false;

  /// Caminho da imagem escolhida para anexar ao post (modo imagem).
  String? _imagemPostPath;
  final ImagePicker _imagePicker = ImagePicker();

  /// Controlador do carrossel de promoções (quando filtro promoção ativo).
  PageController? _promoPageController;

  /// Índice atual do carrossel de promoções (para indicadores e publicação).
  int _promoCarouselIndex = 0;
  AnimationController? _menuAnimationController;
  Animation<double>? _menuScaleAnimation;
  Animation<double>? _menuOpacityAnimation;
  Animation<double>? _iconTransformAnimation;

  @override
  void initState() {
    super.initState();
    _promoPageController = PageController(initialPage: 0);
    _carregarPublicacoes();
    _novaPublicacaoController.addListener(() {
      setState(() {
        _showPlaceholder = _novaPublicacaoController.text.isEmpty;
      });
    });

    // Inicializar animações do menu
    _menuAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _menuScaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _menuAnimationController!,
      curve: Curves.easeOutBack,
    ));

    _menuOpacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _menuAnimationController!,
      curve: Curves.easeInOut,
    ));

    _iconTransformAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _menuAnimationController!,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _novaPublicacaoController.dispose();
    _promoPageController?.dispose();
    for (var controller in _animationControllers.values) {
      controller.dispose();
    }
    _menuAnimationController?.dispose();
    super.dispose();
  }

  /// Lista de posts do tipo promoção (tipo == 2) para o carrossel quando filtro ativo.
  List<Map<String, dynamic>> get _promocoes {
    if (_posts == null) return [];
    return _posts!.where((p) {
      final t = p['tipo'];
      if (t == null) return false;
      if (t is int) return t == 2;
      return t.toString() == '2';
    }).toList();
  }

  static String _hashtagsFromPost(Map<String, dynamic> p) {
    final rawHashtags = p['hashtags'];
    if (rawHashtags is List) {
      return (rawHashtags)
          .map((e) => (e?.toString() ?? '').trim())
          .where((s) => s.isNotEmpty)
          .join(' ');
    }
    return rawHashtags?.toString() ?? '';
  }

  // Método para obter ou criar animações para um post
  void _ensureAnimations(String postId) {
    if (!_animationControllers.containsKey(postId)) {
      final controller = AnimationController(
        duration: const Duration(milliseconds: 300),
        vsync: this,
      );

      final scaleAnimation = Tween<double>(
        begin: 1.0,
        end: 1.3,
      ).animate(CurvedAnimation(
        parent: controller,
        curve: Curves.elasticOut,
      ));

      _animationControllers[postId] = controller;
      _scaleAnimations[postId] = scaleAnimation;
    }
  }

  Future<void> _toggleCurtida(String postId) async {
    _ensureAnimations(postId);
    _animationControllers[postId]!.forward().then((_) {
      _animationControllers[postId]!.reverse();
    });

    final list = _posts?.where((p) => p['id']?.toString() == postId).toList();
    final post = list != null && list.isNotEmpty ? list.first : null;
    final estabId = post != null
        ? (post['estabelecimento_id'] is int
            ? post['estabelecimento_id'] as int
            : int.tryParse(post['estabelecimento_id']?.toString() ?? ''))
        : null;
    if (estabId == null) return;
    final postIdInt = _postIdNumericoFromApiId(postId);
    if (postIdInt == null) return;

    final prefs = PreferencesService();
    await prefs.init();
    final result =
        await EstabelecimentosService(prefs).toggleLikePost(estabId, postIdInt);
    if (!mounted) return;
    if (result.success) {
      setState(() {
        _curtidas[postId] = result.liked;
        _contadorCurtidas[postId] = result.likesCount;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                result.errorMessage ?? 'Não foi possível atualizar o like.')),
      );
    }
  }

  void _abrirMenuLateral() {
    showDialog(
      context: context,
      barrierColor: Colors.black26,
      builder: (context) => _MenuLateralGerirPublicacoes(
        menuTop: 5,
        onSelect: (index) {
          print('Menu selecionado: $index'); // Debug
          Navigator.of(context).pop();
          if (index != null) {
            print('Ação selecionada: $index'); // Debug
            // Aqui você pode adicionar as ações específicas para cada item do menu
          }
        },
      ),
    );
  }

  void _toggleExpandedMenu() {
    setState(() {
      _showExpandedMenu = !_showExpandedMenu;
    });

    if (_showExpandedMenu) {
      _menuAnimationController?.forward();
    } else {
      _menuAnimationController?.reverse();
    }
  }

  void _activateImageMode() {
    setState(() {
      _showImagePreview = true;
      _showDiscountPreview = false;
      _showExpandedMenu = false;
    });
    _menuAnimationController?.reverse();
  }

  void _activateCalendarMode() {
    setState(() {
      _showCalendarPreview = true;
      _showDiscountPreview = false;
      _showExpandedMenu = false;
    });
    _menuAnimationController?.reverse();
  }

  void _activateDiscountMode() {
    setState(() {
      _showDiscountPreview = true;
      _showImagePreview = false;
      _showCalendarPreview = false;
      _showExpandedMenu = false;
      _promoCarouselIndex = 0;
    });
    _menuAnimationController?.reverse();
  }

  void _deactivateCurrentMode() {
    setState(() {
      _showImagePreview = false;
      _showCalendarPreview = false;
      _showDiscountPreview = false;
      _showImageDeleteIcon = false;
      _imagemPostPath = null;
    });
  }

  /// Abre seletor de origem (galeria/câmara) e define a imagem para o post.
  Future<void> _pickPostImage() async {
    if (!mounted) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeria'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Câmara'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (picked != null && mounted) {
        setState(() {
          _imagemPostPath = picked.path;
          _showImageDeleteIcon = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao escolher imagem: $e')),
        );
      }
    }
  }

  void _toggleImageDeleteIcon() {
    setState(() {
      _showImageDeleteIcon = !_showImageDeleteIcon;
    });
  }

  /// Carrega estabelecimentos do gerente e depois os posts de todos, numa única lista ordenada por data.
  Future<void> _carregarPublicacoes() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _posts = null;
    });
    final prefs = PreferencesService();
    await prefs.init();
    final estabService = EstabelecimentosService(prefs);
    final meusEstab = await estabService.getMeusEstabelecimentos();
    if (!mounted) return;
    if (meusEstab.isEmpty) {
      setState(() {
        _isLoading = false;
        _error = 'Nenhum estabelecimento associado.';
        _posts = [];
      });
      return;
    }
    final List<Map<String, dynamic>> combined = [];
    for (final e in meusEstab) {
      final id = e['id'];
      final idInt = id is int ? id : int.tryParse(id?.toString() ?? '');
      if (idInt == null) continue;
      final nome = e['nome']?.toString() ?? 'Estabelecimento';
      final list = await estabService.listarPostsDoEstabelecimento(idInt);
      if (!mounted) return;
      if (list != null) {
        for (final p in list) {
          final post = Map<String, dynamic>.from(p);
          post['estabelecimento_id'] = idInt;
          post['estabelecimento_nome'] = nome;
          combined.add(post);
        }
      }
    }
    combined.sort((a, b) {
      final aAt = a['created_at']?.toString() ?? '';
      final bAt = b['created_at']?.toString() ?? '';
      return bAt.compareTo(aAt);
    });
    final primeiro = meusEstab.first;
    final firstId = primeiro['id'];
    final firstIdInt =
        firstId is int ? firstId : int.tryParse(firstId?.toString() ?? '');
    final curtidas = <String, bool>{};
    final contadorCurtidas = <String, int>{};
    for (final p in combined) {
      final id = p['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      curtidas[id] = p['user_has_liked'] == true;
      final c = p['likes_count'];
      contadorCurtidas[id] =
          c is int ? c : int.tryParse(c?.toString() ?? '0') ?? 0;
    }
    setState(() {
      _isLoading = false;
      _estabelecimentoId = firstIdInt;
      _estabelecimentoNome = primeiro['nome']?.toString() ?? 'Estabelecimento';
      _posts = combined;
      _curtidas.clear();
      _curtidas.addAll(curtidas);
      _contadorCurtidas.clear();
      _contadorCurtidas.addAll(contadorCurtidas);
      _error = null;
    });
  }

  /// Extrai o id numérico do post a partir do id devolvido pela API.
  /// A API pode devolver id composto (ex.: "estab_12_post345") ou já numérico; o path PATCH/DELETE usa o número (ex.: 345).
  static int? _postIdNumericoFromApiId(dynamic id) {
    if (id == null) return null;
    if (id is int) return id;
    final s = id.toString().trim();
    if (s.isEmpty) return null;
    final direct = int.tryParse(s);
    if (direct != null) return direct;
    if (s.contains('_post')) {
      final afterPost = s.split('_post').last;
      return int.tryParse(afterPost);
    }
    return null;
  }

  /// Retorna texto de tempo relativo a partir de ISO ou timestamp (ex.: "há 1h", "há 2 dias").
  static String _tempoRelativo(String? createdAt) {
    if (createdAt == null || createdAt.isEmpty) return '—';
    // Normaliza "YYYY-MM-DD HH:mm:ss" para ISO com T (para parse correto)
    String normalized = createdAt;
    if (createdAt.contains('-') &&
        createdAt.contains(' ') &&
        !createdAt.contains('T')) {
      normalized = createdAt.replaceFirst(' ', 'T');
    }
    DateTime? dt;
    if (normalized.contains('-') && normalized.contains('T')) {
      dt = DateTime.tryParse(normalized);
    }
    if (dt == null) {
      final ms = int.tryParse(createdAt);
      if (ms != null) dt = DateTime.fromMillisecondsSinceEpoch(ms);
    }
    if (dt == null) return createdAt;
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'agora';
    if (diff.inMinutes < 60) return 'há ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'há ${diff.inHours}h';
    if (diff.inDays < 7) return 'há ${diff.inDays} dias';
    return 'há ${(diff.inDays / 7).floor()} sem';
  }

  /// Publica nova publicação via API e atualiza a lista.
  /// Com filtro de promoção ativo: publica a promoção selecionada no carrossel (sem texto).
  /// Sem filtro: publica o texto escrito.
  Future<void> _publicar() async {
    if (_estabelecimentoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhum estabelecimento selecionado.')),
      );
      return;
    }

    if (_showDiscountPreview && _promocoes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Não há promoções para publicar. Crie publicações do tipo promoção primeiro.')),
      );
      return;
    }

    Map<String, dynamic> body;
    if (_showDiscountPreview && _promocoes.isNotEmpty) {
      final idx = _promoCarouselIndex.clamp(0, _promocoes.length - 1);
      final p = _promocoes[idx];
      final hashtags = p['hashtags'];
      body = <String, dynamic>{
        'descricao': p['descricao']?.toString() ?? '',
        'tipo': 2,
        'categoria': p['categoria']?.toString() ?? 'todas',
      };
      if (hashtags != null) body['hashtags'] = hashtags;
      final img1 = p['imagem_url_1']?.toString();
      if (img1 != null && img1.isNotEmpty) body['imagem_url_1'] = img1;
      for (int i = 2; i <= 5; i++) {
        final k = 'imagem_url_$i';
        final v = p[k]?.toString();
        if (v != null && v.isNotEmpty) body[k] = v;
      }
    } else {
      final texto = _novaPublicacaoController.text.trim();
      if (texto.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Escreva algo para publicar.')),
        );
        return;
      }
      // Padrão: 1ª linha = título, 2ª linha = texto ou hashtag
      final linhas = texto.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
      final titulo = linhas.isNotEmpty ? linhas.first : '';
      final linha2 = linhas.length > 1 ? linhas[1] : '';
      final descricao = linha2.isEmpty ? titulo : '$titulo\n$linha2';
      // Extrair hashtags (palavras que começam por #)
      final hashtagMatches = RegExp(r'#\w+').allMatches(texto);
      final hashtagsList = hashtagMatches.map((m) => m.group(0) ?? '').where((s) => s.isNotEmpty).toSet().toList();
      final hasImage = _imagemPostPath != null && _imagemPostPath!.isNotEmpty;
      body = <String, dynamic>{
        'descricao': descricao,
        'tipo': hasImage ? 1 : 3,
        'categoria': _showCalendarPreview ? 'eventos' : 'todas',
      };
      if (titulo.isNotEmpty) body['titulo'] = titulo;
      if (hashtagsList.isNotEmpty) body['hashtags'] = hashtagsList;
      // Só fazer upload e enviar imagem se o utilizador tiver escolhido uma
      if (hasImage) {
        setState(() => _isPublishing = true);
        final prefs = PreferencesService();
        await prefs.init();
        final estabService = EstabelecimentosService(prefs);
        final (url, uploadError) = await estabService.uploadPostImage(
          _estabelecimentoId!,
          _imagemPostPath!,
        );
        if (!mounted) return;
        if (uploadError != null || url == null) {
          setState(() => _isPublishing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(uploadError ?? 'Falha ao enviar imagem.')),
          );
          return;
        }
        body['imagem_url_1'] = url;
      }
    }

    setState(() => _isPublishing = true);
    final prefs = PreferencesService();
    await prefs.init();
    final estabService = EstabelecimentosService(prefs);
    final result = await estabService.criarPost(_estabelecimentoId!, body);
    if (!mounted) return;
    setState(() => _isPublishing = false);
    if (result.success) {
      _novaPublicacaoController.clear();
      _deactivateCurrentMode();
      await _carregarPublicacoes();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Publicação criada.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.errorMessage ?? 'Erro ao publicar.')),
      );
    }
  }

  /// Chamado pelo card ao confirmar eliminação. Retorna true se eliminado com sucesso.
  /// [postId] é o id do post (composto "estab_12_post345" ou numérico); extraímos o número para a API.
  Future<bool> _confirmarEliminarPost(String postId) async {
    final list = _posts?.where((p) => p['id']?.toString() == postId).toList();
    final post = list != null && list.isNotEmpty ? list.first : null;
    final estabId = post != null
        ? (post['estabelecimento_id'] is int
            ? post['estabelecimento_id'] as int
            : int.tryParse(post['estabelecimento_id']?.toString() ?? ''))
        : null;
    if (estabId == null) return false;
    final postIdInt = _postIdNumericoFromApiId(postId);
    if (postIdInt == null) return false;
    final prefs = PreferencesService();
    await prefs.init();
    final result =
        await EstabelecimentosService(prefs).eliminarPost(estabId, postIdInt);
    if (!mounted) return false;
    if (result.success) {
      setState(() {
        _posts =
            _posts?.where((p) => p['id']?.toString() != postId).toList() ?? [];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Publicação eliminada.')),
      );
      return true;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.errorMessage ?? 'Erro ao eliminar.')),
    );
    return false;
  }

  /// Abre a página de edição do post e refresca a lista ao voltar com sucesso.
  Future<void> _abrirEditarPost(Map<String, dynamic> post) async {
    final estabId = post['estabelecimento_id'] is int
        ? post['estabelecimento_id'] as int
        : int.tryParse(post['estabelecimento_id']?.toString() ?? '');
    if (estabId == null) return;
    final postId = _postIdNumericoFromApiId(post['id']);
    if (postId == null) return;
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => EditarPublicacaoPage(
          estabelecimentoId: estabId,
          postId: postId,
          post: post,
        ),
      ),
    );
    if (!mounted) return;
    if (updated == true) await _carregarPublicacoes();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: const Text(
          'Gerir Publicações',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: Image.asset(
              'assets/images/ondas.png',
              width: 24,
              height: 24,
              color: Colors.black,
            ),
            onPressed: () {
              _abrirMenuLateral();
            },
          ),
        ],
      ),
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Campo de nova publicação — fixo; teclado cobre o fundo da ecrã sem redimensionar
            Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[300]!, width: 1),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_showDiscountPreview) ...[
                          const Text(
                            'Deslize entre as promoções e toque em publicar.',
                            style: TextStyle(
                              color: Color(0xFF666666),
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _promocoes.isEmpty
                              ? Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.05),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: const Center(
                                    child: Text(
                                      'Sem promoções. Crie publicações do tipo promoção para publicar aqui.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Color(0xFF666666),
                                      ),
                                    ),
                                  ),
                                )
                              : SizedBox(
                                  height: 200,
                                  child: Column(
                                    children: [
                                      Expanded(
                                        child: PageView.builder(
                                          controller: _promoPageController,
                                          onPageChanged: (index) {
                                            setState(() =>
                                                _promoCarouselIndex = index);
                                          },
                                          itemCount: _promocoes.length,
                                          itemBuilder: (context, index) {
                                            final p = _promocoes[index];
                                            final hashtagsStr =
                                                _hashtagsFromPost(p);
                                            final descricao =
                                                p['descricao']?.toString() ??
                                                    '';
                                            final img1 =
                                                p['imagem_url_1']?.toString();
                                            final imagemPost = (img1 != null &&
                                                    img1.isNotEmpty)
                                                ? img1
                                                : 'assets/images/post1.jpg';
                                            return Container(
                                              margin: const EdgeInsets.only(
                                                  right: 4, left: 4),
                                              padding: const EdgeInsets.all(20),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withOpacity(0.05),
                                                    blurRadius: 8,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                              child: Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        if (hashtagsStr
                                                            .isNotEmpty) ...[
                                                          Text(
                                                            hashtagsStr,
                                                            style:
                                                                const TextStyle(
                                                              color: Color(
                                                                  0xFF666666),
                                                              fontSize: 12,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w500,
                                                            ),
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                          const SizedBox(
                                                              height: 6),
                                                        ],
                                                        Expanded(
                                                          child:
                                                              SingleChildScrollView(
                                                            child: Text(
                                                              descricao,
                                                              style:
                                                                  const TextStyle(
                                                                fontSize: 14,
                                                                color: Color(
                                                                    0xFF333333),
                                                                height: 1.4,
                                                              ),
                                                              maxLines: 5,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(width: 16),
                                                  ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                    child: _PublicacaoCard
                                                        ._buildPostImage(
                                                            imagemPost, 72, 72),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: List.generate(
                                          _promocoes.length,
                                          (i) {
                                            final selected = i ==
                                                _promoCarouselIndex.clamp(
                                                    0, _promocoes.length - 1);
                                            return Container(
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 3),
                                              width: selected ? 8 : 6,
                                              height: 6,
                                              decoration: BoxDecoration(
                                                color: selected
                                                    ? Colors.grey[600]
                                                    : Colors.grey[400],
                                                shape: BoxShape.circle,
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                          const SizedBox(height: 12),
                        ] else ...[
                          // Sempre o mesmo layout: campo não comprime; com teclado aberto o utilizador faz scroll
                          Stack(
                            children: [
                              TextField(
                                controller: _novaPublicacaoController,
                                maxLines: 4,
                                decoration: const InputDecoration(
                                  hintText: '',
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                ),
                                style: const TextStyle(
                                  color: Color(0xFF666666),
                                  fontSize: 16,
                                ),
                              ),
                              if (_showPlaceholder)
                                Positioned(
                                  top: 0,
                                  left: 0,
                                  child: RichText(
                                    text: const TextSpan(
                                      style: TextStyle(
                                        color: Color(0xFF666666),
                                        fontSize: 16,
                                      ),
                                      children: [
                                        TextSpan(text: '1ª linha: título\n'),
                                        TextSpan(
                                          text: '2ª linha: texto ou #hashtag',
                                          style: TextStyle(
                                              fontWeight: FontWeight.w500),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          if (_showImagePreview) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      // Imagem escolhida ou placeholder para adicionar
                                      GestureDetector(
                                        onTap: () {
                                          if (_imagemPostPath != null) {
                                            if (_showImageDeleteIcon) {
                                              setState(() {
                                                _imagemPostPath = null;
                                                _showImageDeleteIcon = false;
                                              });
                                            } else {
                                              _toggleImageDeleteIcon();
                                            }
                                          } else {
                                            _pickPostImage();
                                          }
                                        },
                                        child: Stack(
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: ImageFiltered(
                                                imageFilter:
                                                    _showImageDeleteIcon
                                                        ? ImageFilter.blur(
                                                            sigmaX: 3,
                                                            sigmaY: 3)
                                                        : ImageFilter.blur(
                                                            sigmaX: 0,
                                                            sigmaY: 0),
                                                child: _imagemPostPath != null
                                                    ? Image.file(
                                                        File(_imagemPostPath!),
                                                        width: 80,
                                                        height: 80,
                                                        fit: BoxFit.cover,
                                                      )
                                                    : Container(
                                                        width: 80,
                                                        height: 80,
                                                        color: Colors.grey[200],
                                                        child: const Center(
                                                          child: Icon(
                                                            Icons
                                                                .add_photo_alternate,
                                                            size: 32,
                                                            color: Color(
                                                                0xFF666666),
                                                          ),
                                                        ),
                                                      ),
                                              ),
                                            ),
                                            if (_imagemPostPath != null &&
                                                _showImageDeleteIcon)
                                              Positioned.fill(
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    color: Colors.black
                                                        .withOpacity(0.3),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                  child: Center(
                                                    child: Container(
                                                      width: 32,
                                                      height: 32,
                                                      decoration: BoxDecoration(
                                                        color: Colors.grey[300],
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(6),
                                                      ),
                                                      child: const Icon(
                                                        Icons.delete,
                                                        color: Colors.black,
                                                        size: 18,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      // Botão adicionar imagem
                                      GestureDetector(
                                        onTap: _pickPostImage,
                                        child: Container(
                                          width: 80,
                                          height: 80,
                                          decoration: BoxDecoration(
                                            color: Colors.grey[200],
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                              color: Colors.grey[400]!,
                                              width: 2,
                                              style: BorderStyle.solid,
                                            ),
                                          ),
                                          child: const Center(
                                            child: Icon(
                                              Icons.add,
                                              size: 32,
                                              color: Color(0xFF666666),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                  const SizedBox(height: 8),
                                ],
                          Row(
                            children: [
                              // Sistema de ícones com animação
                              Row(
                                children: [
                                  // Ícone principal que se transforma
                                  AnimatedBuilder(
                                    animation: _menuAnimationController!,
                                    builder: (context, child) {
                                      return Transform.scale(
                                        scale: 1.0 -
                                            (_iconTransformAnimation!.value *
                                                0.1),
                                        child: GestureDetector(
                                          onTap: _toggleExpandedMenu,
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                                milliseconds: 300),
                                            width: 32,
                                            height: 32,
                                            decoration: BoxDecoration(
                                              color: _showExpandedMenu
                                                  ? const Color(0xFF666666)
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: _showExpandedMenu
                                                ? const Icon(
                                                    Icons.arrow_back_ios,
                                                    color: Colors.white,
                                                    size: 16,
                                                  )
                                                : Image.asset(
                                                    'assets/images/personalizar.png',
                                                    width: 32,
                                                    height: 32,
                                                  ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),

                                  // Ícones amarelos que aparecem quando ativados (apenas quando menu fechado)
                                  if (_showImagePreview &&
                                      !_showExpandedMenu) ...[
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: _deactivateCurrentMode,
                                      child: Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          border: Border.all(
                                            color: const Color(0xFFFFD600),
                                            width: 1.5,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: const Icon(
                                          Icons.image_not_supported,
                                          color: Color(0xFFFFD600),
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (_showCalendarPreview &&
                                      !_showExpandedMenu) ...[
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: _deactivateCurrentMode,
                                      child: Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          border: Border.all(
                                            color: const Color(0xFFFFD600),
                                            width: 1.5,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: const Icon(
                                          Icons.calendar_today,
                                          color: Color(0xFFFFD600),
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (_showDiscountPreview &&
                                      !_showExpandedMenu) ...[
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: _deactivateCurrentMode,
                                      child: Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          border: Border.all(
                                            color: const Color(0xFFFFD600),
                                            width: 1.5,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: const Center(
                                          child: Text(
                                            '%',
                                            style: TextStyle(
                                              color: Color(0xFFFFD600),
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],

                                  // Ícones adicionais que aparecem à direita
                                  if (_showExpandedMenu) ...[
                                    const SizedBox(width: 8),
                                    AnimatedBuilder(
                                      animation: _menuAnimationController!,
                                      builder: (context, child) {
                                        return Transform.scale(
                                          scale: _menuScaleAnimation!.value,
                                          child: Opacity(
                                            opacity:
                                                _menuOpacityAnimation!.value,
                                            child: Row(
                                              children: [
                                                // Ícone 2: Imagem com +
                                                _CustomIconButton(
                                                  onTap: _activateImageMode,
                                                  child: Container(
                                                    width: 32,
                                                    height: 32,
                                                    decoration: BoxDecoration(
                                                      color: _showImagePreview
                                                          ? Colors.white
                                                          : Colors.transparent,
                                                      border: Border.all(
                                                          color: _showImagePreview
                                                              ? const Color(
                                                                  0xFFFFD600)
                                                              : const Color(
                                                                  0xFF666666),
                                                          width: 1.5),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              6),
                                                    ),
                                                    child: _showImagePreview
                                                        ? const Icon(
                                                            Icons
                                                                .image_not_supported,
                                                            color: Color(
                                                                0xFFFFD600),
                                                            size: 16,
                                                          )
                                                        : Stack(
                                                            children: [
                                                              // Ícone de imagem (paisagem)
                                                              const Positioned(
                                                                left: 6,
                                                                top: 8,
                                                                child: Icon(
                                                                  Icons.image,
                                                                  color: Color(
                                                                      0xFF666666),
                                                                  size: 12,
                                                                ),
                                                              ),
                                                              // Ponto (sol) no canto superior direito
                                                              Positioned(
                                                                right: 6,
                                                                top: 6,
                                                                child:
                                                                    Container(
                                                                  width: 4,
                                                                  height: 4,
                                                                  decoration:
                                                                      BoxDecoration(
                                                                    color: const Color(
                                                                        0xFF666666),
                                                                    shape: BoxShape
                                                                        .circle,
                                                                  ),
                                                                ),
                                                              ),
                                                              // Sinal de + no canto inferior direito
                                                              const Positioned(
                                                                right: 4,
                                                                bottom: 4,
                                                                child: Text(
                                                                  '+',
                                                                  style:
                                                                      TextStyle(
                                                                    color: Color(
                                                                        0xFF666666),
                                                                    fontSize:
                                                                        10,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                // Ícone 3: Calendário com +
                                                _CustomIconButton(
                                                  onTap: _activateCalendarMode,
                                                  child: Container(
                                                    width: 32,
                                                    height: 32,
                                                    decoration: BoxDecoration(
                                                      color:
                                                          _showCalendarPreview
                                                              ? Colors.white
                                                              : Colors
                                                                  .transparent,
                                                      border: Border.all(
                                                          color: _showCalendarPreview
                                                              ? const Color(
                                                                  0xFFFFD600)
                                                              : const Color(
                                                                  0xFF666666),
                                                          width: 1.5),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              6),
                                                    ),
                                                    child: Stack(
                                                      children: [
                                                        // Calendário
                                                        Positioned(
                                                          left: 6,
                                                          top: 6,
                                                          child: Icon(
                                                            Icons
                                                                .calendar_today,
                                                            color: _showCalendarPreview
                                                                ? const Color(
                                                                    0xFFFFD600)
                                                                : const Color(
                                                                    0xFF666666),
                                                            size: 14,
                                                          ),
                                                        ),
                                                        // Sinal de + no canto inferior direito
                                                        Positioned(
                                                          right: 4,
                                                          bottom: 4,
                                                          child: Text(
                                                            '+',
                                                            style: TextStyle(
                                                              color: _showCalendarPreview
                                                                  ? const Color(
                                                                      0xFFFFD600)
                                                                  : const Color(
                                                                      0xFF666666),
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                // Ícone 4: Badge com %
                                                _CustomIconButton(
                                                  onTap: _activateDiscountMode,
                                                  child: Container(
                                                    width: 32,
                                                    height: 32,
                                                    decoration: BoxDecoration(
                                                      color:
                                                          _showDiscountPreview
                                                              ? Colors.white
                                                              : Colors
                                                                  .transparent,
                                                      border: Border.all(
                                                          color: _showDiscountPreview
                                                              ? const Color(
                                                                  0xFFFFD600)
                                                              : const Color(
                                                                  0xFF666666),
                                                          width: 1.5),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              6),
                                                    ),
                                                    child: Center(
                                                      child: Text(
                                                        '%',
                                                        style: TextStyle(
                                                          color: _showDiscountPreview
                                                              ? const Color(
                                                                  0xFFFFD600)
                                                              : const Color(
                                                                  0xFF666666),
                                                          fontSize: 14,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ],
                              ),
                              const Spacer(),
                              ElevatedButton(
                                onPressed: _isPublishing ? null : _publicar,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFFD600),
                                  foregroundColor: Colors.black,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 24, vertical: 12),
                                ),
                                child: _isPublishing
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2),
                                      )
                                    : const Text(
                                        'publicar',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 16,
                                        ),
                                      ),
                              ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Lista de publicações (API)
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: Color(0xFF666666), fontSize: 14),
                                ),
                                const SizedBox(height: 16),
                                TextButton(
                                  onPressed: _carregarPublicacoes,
                                  child: const Text('Tentar novamente'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView(
                          children: [
                            if (_posts != null && _posts!.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(24),
                                child: Center(
                                  child: Text(
                                    'Ainda não há publicações.',
                                    style: TextStyle(
                                        color: Color(0xFF888888), fontSize: 14),
                                  ),
                                ),
                              )
                            else if (_posts != null)
                              ..._posts!.map((p) {
                                final postId = p['id']?.toString() ?? '';
                                final conteudo =
                                    p['descricao']?.toString() ?? '';
                                final rawHashtags = p['hashtags'];
                                final hashtags = rawHashtags is List
                                    ? (rawHashtags)
                                        .map(
                                            (e) => (e?.toString() ?? '').trim())
                                        .where((s) => s.isNotEmpty)
                                        .join(' ')
                                    : rawHashtags?.toString() ?? '';
                                final tempo =
                                    _tempoRelativo(p['created_at']?.toString());
                                final nome =
                                    p['estabelecimento_nome']?.toString() ??
                                        _estabelecimentoNome ??
                                        'Estabelecimento';
                                final avatar = p['avatar_url']?.toString();
                                final img1 = p['imagem_url_1']?.toString();
                                final imagemAvatar =
                                    (avatar != null && avatar.isNotEmpty)
                                        ? avatar
                                        : 'assets/images/izakaya.png';
                                final imagemPost =
                                    (img1 != null && img1.isNotEmpty)
                                        ? img1
                                        : 'assets/images/post1.jpg';
                                final viewsCount = p['views_count'];
                                final visualizacoes = viewsCount is int
                                    ? viewsCount
                                    : int.tryParse(
                                            viewsCount?.toString() ?? '0') ??
                                        0;
                                return _PublicacaoCard(
                                  nome: nome,
                                  tempo: tempo,
                                  hashtags: hashtags,
                                  conteudo: conteudo,
                                  imagem: imagemAvatar,
                                  imagemPost: imagemPost,
                                  postId: postId,
                                  curtido: _curtidas[postId] ?? false,
                                  likes: _contadorCurtidas[postId] ?? 0,
                                  visualizacoes: visualizacoes,
                                  onCurtir: () => _toggleCurtida(postId),
                                  postData: p,
                                  onConfirmarEliminar: _confirmarEliminarPost,
                                  onEditar: _abrirEditarPost,
                                );
                              }),
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

// Widget personalizado para os ícones
class _CustomIconButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;

  const _CustomIconButton({
    required this.onTap,
    required this.child,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: child,
    );
  }
}

class _PublicacaoCard extends StatelessWidget {
  final String nome;
  final String tempo;
  final String hashtags;
  final String conteudo;
  final String imagem;
  final String imagemPost;
  final String postId;
  final bool curtido;
  final int likes;
  final int visualizacoes;
  final VoidCallback onCurtir;
  final Map<String, dynamic>? postData;
  final Future<bool> Function(String postId)? onConfirmarEliminar;
  final void Function(Map<String, dynamic> post)? onEditar;

  /// Exibe imagem a partir de URL (http) ou asset path.
  static Widget _buildPostImage(
      String urlOrAsset, double width, double height) {
    if (urlOrAsset.isEmpty) {
      return Container(
        width: width,
        height: height,
        color: Colors.grey[300],
        child: const Icon(Icons.image_not_supported, color: Colors.grey),
      );
    }
    if (urlOrAsset.startsWith('http')) {
      return Image.network(
        urlOrAsset,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: width,
          height: height,
          color: Colors.grey[300],
          child: const Icon(Icons.broken_image, color: Colors.grey),
        ),
      );
    }
    return Image.asset(
      urlOrAsset,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        width: width,
        height: height,
        color: Colors.grey[300],
        child: const Icon(Icons.broken_image, color: Colors.grey),
      ),
    );
  }

  const _PublicacaoCard({
    required this.nome,
    required this.tempo,
    required this.hashtags,
    required this.conteudo,
    required this.imagem,
    required this.imagemPost,
    required this.postId,
    required this.curtido,
    required this.likes,
    required this.visualizacoes,
    required this.onCurtir,
    this.postData,
    this.onConfirmarEliminar,
    this.onEditar,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabeçalho com perfil
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _buildPostImage(imagem, 40, 40),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          nome,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFF333333),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 12,
                          height: 12,
                          decoration: const BoxDecoration(
                            color: Color(0xFF4CAF50),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      tempo == 'agora' ? 'agora' : '- $tempo',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF888888),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Conteúdo
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...() {
                      final parts = conteudo.split('\n\n');
                      if (parts.length >= 2) {
                        return [
                          Text(
                            parts[0].trim(),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF333333),
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            parts.sublist(1).join('\n\n').trim(),
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF333333),
                              height: 1.4,
                            ),
                          ),
                        ];
                      }
                      return [
                        Text(
                          conteudo,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF333333),
                            height: 1.4,
                          ),
                        ),
                      ];
                    }(),
                    if (hashtags.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        hashtags,
                        style: const TextStyle(
                          color: Color(0xFF888888),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _buildPostImage(imagemPost, 80, 80),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Métricas
          Row(
            children: [
              GestureDetector(
                onTap: onCurtir,
                child: Row(
                  children: [
                    Icon(
                      curtido ? Icons.thumb_up : Icons.thumb_up_outlined,
                      size: 16,
                      color: curtido
                          ? const Color(0xFFFFD600)
                          : const Color(0xFFCCCCCC),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      likes.toString(),
                      style: TextStyle(
                        fontSize: 14,
                        color: curtido
                            ? const Color(0xFFFFD600)
                            : const Color(0xFF888888),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Row(
                children: [
                  const Icon(Icons.visibility,
                      size: 16, color: Color(0xFFCCCCCC)),
                  const SizedBox(width: 4),
                  Text(
                    visualizacoes.toString(),
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF888888),
                    ),
                  ),
                  if (onEditar != null && postData != null) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      onPressed: () => onEditar!(postData!),
                      icon: const Icon(Icons.edit_outlined,
                          size: 20, color: Color(0xFF666666)),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: onConfirmarEliminar == null
                        ? null
                        : () {
                            showDialog(
                              context: context,
                              builder: (dialogContext) => AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                title: const Text(
                                  'Deseja mesmo eliminar?',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                                content: const Text(
                                  'Esta ação não pode ser desfeita',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 14),
                                ),
                                actionsAlignment:
                                    MainAxisAlignment.spaceBetween,
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(),
                                    child: const Text(
                                      'Voltar',
                                      style: TextStyle(
                                        color: Colors.blue,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () async {
                                      final ok =
                                          await onConfirmarEliminar!(postId);
                                      if (dialogContext.mounted && ok) {
                                        Navigator.of(dialogContext).pop();
                                      }
                                    },
                                    child: const Text(
                                      'Sim',
                                      style: TextStyle(
                                        color: Colors.blue,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                    icon: const Icon(Icons.delete_outline,
                        size: 20, color: Colors.red),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const Spacer(),
            ],
          ),
        ],
      ),
    );
  }
}

class _MenuLateralGerirPublicacoes extends StatelessWidget {
  final double menuTop;
  final void Function(int?)? onSelect;
  const _MenuLateralGerirPublicacoes({this.menuTop = 40, this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: EdgeInsets.only(top: menuTop),
        child: FractionallySizedBox(
          widthFactor: 0.22,
          child: Material(
            color: Colors.transparent,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 12,
                    offset: Offset(-2, 0),
                  ),
                ],
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 16),
                    // Ícone ondas no topo
                    GestureDetector(
                      onTap: () => onSelect?.call(0),
                      child: Center(
                          child: Image.asset('assets/images/ondas.png',
                              height: 28)),
                    ),
                    const SizedBox(height: 12),

                    // Primeiro estabelecimento - Izakaya Cascais
                    GestureDetector(
                      onTap: () => onSelect?.call(1),
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.asset(
                                    'assets/images/izakaya.png',
                                    width: 38,
                                    height: 38,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: Color(0xFF1DBA4C),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: Colors.white, width: 2),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 2.0),
                              child: Text(
                                'izakaya cascais',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 13),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Separador
                    Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      height: 1,
                      color: Colors.grey[300],
                    ),

                    // Segundo estabelecimento - Pizzaria Lisboa
                    GestureDetector(
                      onTap: () => onSelect?.call(2),
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.asset(
                                    'assets/images/comercio.png',
                                    width: 38,
                                    height: 38,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: Color(0xFF1DBA4C),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: Colors.white, width: 2),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 2.0),
                              child: Text(
                                'pizzaria lisboa',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 13),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
