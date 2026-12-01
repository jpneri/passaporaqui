import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'dart:ui';
import 'dart:async';
import 'dart:io';
import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/utils/estabelecimento_validators.dart';
import 'package:carris_passageiro/home/pages/novo_horario_atendimento_page.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:image_picker/image_picker.dart';

class EdicaoEstabelecimentoPage extends StatefulWidget {
  /// ID do estabelecimento a editar (quando aberto a partir de "Os Meus Estabelecimentos").
  final int? estabelecimentoId;

  const EdicaoEstabelecimentoPage({
    Key? key,
    this.estabelecimentoId,
  }) : super(key: key);

  @override
  State<EdicaoEstabelecimentoPage> createState() =>
      _EdicaoEstabelecimentoPageState();
}

class _EdicaoEstabelecimentoPageState extends State<EdicaoEstabelecimentoPage> {
  int _abaSelecionada = 0;
  final _categorias = [
    'Culinária Oriental',
    'Culinária Italiana',
    'Culinária Mexicana'
  ];
  String? _categoriaSelecionada;
  int? _fotoSelecionada;
  Timer? _timerFoto;
  List<Map<String, String>> _horariosSalvos = [];

  /// Comodidades por grupo (chave = campo API). Valores selecionados para envio no PATCH.
  Set<String> _acessibilidade = {};
  Set<String> _opcoesServico = {};
  Set<String> _pagamentos = {};
  Set<String> _estacionamento = {};
  Set<String> _comodidades = {};
  Set<String> _animaisEstimacao = {};
  Set<String> _opcoesMenu = {};

  /// URLs de fotos do estabelecimento (vindas da API).
  List<Map<String, dynamic>> _fotos = [];

  /// Fotos escolhidas localmente (ainda não enviadas). Cada item: {'path': String, 'tipo_foto': String}.
  List<Map<String, dynamic>> _pendingFotos = [];

  /// Índices de fotos que falharam ao carregar (404 etc.) — não são exibidos.
  final Set<int> _fotosComErro = {};

  final ImagePicker _imagePicker = ImagePicker();

  bool _loading = false;
  bool _loadError = false;
  bool _uploadingFotos = false;
  Map<String, dynamic>? _dados;

  late final TextEditingController _nomeController;
  late final TextEditingController _emailController;
  late final TextEditingController _telefoneController;
  late final TextEditingController _moradaController;

  @override
  void initState() {
    super.initState();
    _nomeController = TextEditingController();
    _emailController = TextEditingController();
    _telefoneController = TextEditingController();
    _moradaController = TextEditingController();
    _categoriaSelecionada = _categorias[0];
    if (widget.estabelecimentoId != null) {
      _loading = true;
      _carregarDetalhe();
    } else {
      _horariosSalvos = _normalizarHorariosOitoDias([]);
    }
  }

  Future<void> _carregarDetalhe() async {
    final id = widget.estabelecimentoId;
    if (id == null) return;
    final prefs = PreferencesService();
    await prefs.init();
    final service = EstabelecimentosService(prefs);
    final map = await service.getDetalhe(id);
    if (!mounted) return;
    if (map == null) {
      setState(() {
        _loading = false;
        _loadError = true;
      });
      return;
    }
    setState(() {
      _dados = map;
      _loading = false;
      _loadError = false;
      _nomeController.text = map['nome']?.toString().trim() ?? '';
      _emailController.text = map['email']?.toString().trim() ?? '';
      final tel = map['telefone']?.toString().trim() ?? '';
      final digitos = tel.replaceAll(RegExp(r'[^0-9]'), '');
      // Se tem 351 no início, usar os 9 dígitos seguintes; caso contrário usar até 9 dígitos
      final noveDigitos = (digitos.length >= 12 && digitos.startsWith('351'))
          ? digitos.substring(3, 12)
          : digitos.length > 9
              ? digitos.substring(0, 9)
              : digitos;
      _telefoneController.text =
          EstabelecimentoValidators.formatarTelefone9Digitos(noveDigitos);
      _moradaController.text = map['morada']?.toString().trim() ??
          map['endereco']?.toString().trim() ??
          '';
      final cat = map['categoria']?.toString().trim();
      if (cat != null &&
          cat.isNotEmpty &&
          _categorias.any((c) => c.toLowerCase() == cat.toLowerCase())) {
        _categoriaSelecionada =
            _categorias.firstWhere((c) => c.toLowerCase() == cat.toLowerCase());
      } else if (map['categoria_id'] != null) {
        final idApi = map['categoria_id'] is int
            ? (map['categoria_id'] as int)
            : int.tryParse(map['categoria_id'].toString());
        // API/BD usam IDs 1-based; lista local é 0-based
        final idx = idApi != null ? idApi - 1 : null;
        if (idx != null && idx >= 0 && idx < _categorias.length) {
          _categoriaSelecionada = _categorias[idx];
        }
      }
      _horariosSalvos = _normalizarHorariosOitoDias(_parseHorariosFromApi(map));
      _acessibilidade = _parseComodidadesSet(map['acessibilidade']);
      _opcoesServico = _parseComodidadesSet(map['opcoes_servico']);
      _pagamentos = _parseComodidadesSet(map['pagamentos']);
      _estacionamento = _parseComodidadesSet(map['estacionamento']);
      _comodidades = _parseComodidadesSet(map['comodidades']);
      _animaisEstimacao = _parseComodidadesSet(map['animais_estimacao']);
      _opcoesMenu = _parseComodidadesSet(map['opcoes_menu']);
      _fotos = _parseFotosFromApi(map);
      _fotosComErro.clear();
    });
  }

  /// Parse campo texto da API (ex.: "wc, entrada") em set de valores (trim, minúscula para comparação).
  Set<String> _parseComodidadesSet(dynamic value) {
    if (value == null) return {};
    final s = value.toString().trim();
    if (s.isEmpty) return {};
    return s
        .split(RegExp(r'[,;]'))
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toSet();
  }

  /// Verifica se um chip está selecionado (compara texto em minúscula).
  bool _comodidadeSelecionada(Set<String> set, String texto) {
    return set.contains(texto.trim().toLowerCase());
  }

  void _toggleComodidade(
      Set<String> set, String texto, void Function(Set<String>) assign) {
    final key = texto.trim().toLowerCase();
    final next = Set<String>.from(set);
    if (next.contains(key)) {
      next.remove(key);
    } else {
      next.add(key);
    }
    setState(() => assign(next));
  }

  /// Parse da lista de fotos do GET detalhe. Inclui apenas itens do novo formato
  /// (com id ou tipo_foto, de fotos_estabelecimento), para não mostrar fotos legado.
  List<Map<String, dynamic>> _parseFotosFromApi(Map<String, dynamic> map) {
    final list = map['fotos'];
    if (list is! List) return [];
    return list
        .where((e) => e is Map<String, dynamic>)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .where((e) {
      final link = e['link']?.toString().trim();
      if (link == null || link.isEmpty) return false;
      final hasId = e['id'] != null;
      final hasTipoFoto = e['tipo_foto']?.toString().trim().isNotEmpty == true;
      return hasId || hasTipoFoto;
    }).toList();
  }

  /// Retorna fotos (da API + pendentes) para um tipo: principal, exterior, interior, cardapio, pratos_bebidas, clientes.
  /// Para tipo 'principal' mostra só uma: se houver pendente, só a pendente (substitui); senão a da API.
  List<Map<String, dynamic>> _fotosPorTipo(String tipo) {
    final fromApi = _fotos.where((f) {
      if (_fotosComErro.contains(_fotos.indexOf(f))) return false;
      final t = (f['tipo_foto'] ?? '').toString().trim().toLowerCase();
      return t == tipo.toLowerCase();
    }).toList();
    final fromPending = _pendingFotos
        .where((f) =>
            (f['tipo_foto'] ?? '').toString().trim().toLowerCase() ==
            tipo.toLowerCase())
        .toList();
    if (tipo.toLowerCase() == 'principal') {
      if (fromPending.isNotEmpty) return fromPending;
      return fromApi.take(1).toList();
    }
    return [...fromApi, ...fromPending];
  }

  /// Mescla a resposta da API com as fotos atuais: evita perder fotos antigas se a API devolver só as recém-enviadas.
  List<Map<String, dynamic>> _mergeFotosResposta(
    List<Map<String, dynamic>> atuais,
    List<Map<String, dynamic>> resposta,
  ) {
    if (resposta.isEmpty) return atuais;
    if (atuais.isEmpty) return resposta.map((e) => Map<String, dynamic>.from(e)).toList();
    final idsNaResposta = <Object>{};
    for (final f in resposta) {
      final id = f['id'];
      if (id != null) idsNaResposta.add(id is int ? id : id.toString());
    }
    final mantidos = atuais.where((e) {
      final id = e['id'];
      if (id == null) return true;
      return !idsNaResposta.contains(id is int ? id : id.toString());
    }).map((e) => Map<String, dynamic>.from(e)).toList();
    final novas = resposta.map((e) => Map<String, dynamic>.from(e)).toList();
    return [...mantidos, ...novas];
  }

  /// Envia as fotos pendentes para a API e, em sucesso, atualiza _fotos e limpa _pendingFotos.
  Future<void> _onConfirmarFotos(BuildContext context) async {
    final id = widget.estabelecimentoId;
    if (id == null) {
      Navigator.of(context).pop();
      return;
    }
    if (_pendingFotos.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _uploadingFotos = true);
    final prefs = PreferencesService();
    await prefs.init();
    final service = EstabelecimentosService(prefs);
    final (fotos, errorMessage) = await service.enviarFotos(id, _pendingFotos);
    if (!mounted) return;
    setState(() => _uploadingFotos = false);
    if (fotos != null) {
      final tiposNaResposta = <String>{
        for (final f in fotos) (f['tipo_foto']?.toString().trim().toLowerCase() ?? ''),
      }..remove('');
      final pendentesNaoGuardadas =
          _pendingFotos.where((pf) => !tiposNaResposta.contains((pf['tipo_foto'] ?? '').toString().trim().toLowerCase())).toList();
      setState(() {
        _fotos = _mergeFotosResposta(_fotos, fotos);
        _pendingFotos = List<Map<String, dynamic>>.from(pendentesNaoGuardadas);
        _fotosComErro.clear();
      });
      if (pendentesNaoGuardadas.isNotEmpty) {
        final tipos = pendentesNaoGuardadas.map((e) => (e['tipo_foto'] ?? '').toString()).where((s) => s.isNotEmpty).toSet().join(', ');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Fotos guardadas. Algumas não foram guardadas ($tipos). Tente novamente.'),
            backgroundColor: Colors.orange,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fotos guardadas.')),
        );
      }
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage ?? 'Não foi possível enviar as fotos.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Mostra diálogo para escolher câmera/galeria e adiciona a foto à secção indicada.
  Future<void> _pickImage(String tipoFoto) async {
    TapFeedback.tap();
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Adicionar foto'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Câmera'),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeria'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    try {
      final XFile? file =
          await _imagePicker.pickImage(source: source, imageQuality: 85);
      if (file != null && mounted) {
        setState(() {
          if (tipoFoto.toLowerCase() == 'principal') {
            _pendingFotos.removeWhere((f) =>
                (f['tipo_foto'] ?? '').toString().trim().toLowerCase() ==
                'principal');
          }
          _pendingFotos.add({'path': file.path, 'tipo_foto': tipoFoto});
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Foto adicionada. Será enviada ao confirmar.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao selecionar imagem: $e')),
        );
      }
    }
  }

  /// Remove uma foto: se for pendente, remove de _pendingFotos; se veio da API, remove de _fotos (só local até haver rota de exclusão no servidor).
  void _removerFoto(Map<String, dynamic> f, String tipoFoto) {
    final path = f['path']?.toString();
    final isPending = path != null && path.isNotEmpty;
    setState(() {
      if (isPending) {
        _pendingFotos.removeWhere((e) =>
            e['path'] == path &&
            (e['tipo_foto']?.toString().trim().toLowerCase() ==
                tipoFoto.trim().toLowerCase()));
      } else {
        final link = f['link']?.toString().trim();
        final id = f['id'];
        _fotos.removeWhere((e) {
          if (id != null && e['id'] != null) return e['id'] == id;
          return (e['link']?.toString().trim() == link) &&
              ((e['tipo_foto']?.toString().trim().toLowerCase() ?? '') ==
                  tipoFoto.trim().toLowerCase());
        });
        _fotosComErro.clear();
      }
      _fotoSelecionada = null;
    });
  }

  /// Constrói uma secção da aba fotos: título + linha horizontal de thumbs (API + pendentes) + botão adicionar.
  Widget _buildSecaoFotos(String titulo, String tipoFoto, int sectionIndex) {
    final lista = _fotosPorTipo(tipoFoto);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ...lista.asMap().entries.map((entry) {
                final i = entry.key;
                final f = entry.value;
                final link = f['link']?.toString().trim();
                final path = f['path']?.toString();
                final isPending = path != null && path.isNotEmpty;
                return Padding(
                  padding:
                      i > 0 ? const EdgeInsets.only(left: 12) : EdgeInsets.zero,
                  child: _FotoThumb(
                    'assets/images/pizza.jpg',
                    imageUrl: isPending ? null : link,
                    localFilePath: isPending ? path : null,
                    selecionada: _fotoSelecionada == sectionIndex * 100 + i,
                    onTap: () => _onFotoTap(sectionIndex * 100 + i),
                    onDelete: () => _removerFoto(f, tipoFoto),
                    onLoadError: isPending
                        ? null
                        : () {
                            final idx = _fotos.indexOf(f);
                            if (idx >= 0 && mounted) {
                              setState(() => _fotosComErro.add(idx));
                            }
                          },
                  ),
                );
              }),
              const SizedBox(width: 12),
              _FotoAdd(onTap: () => _pickImage(tipoFoto)),
            ],
          ),
        ),
      ],
    );
  }

  /// Inclui campos de comodidades no body do PATCH.
  void _addComodidadesToBody(Map<String, dynamic> body) {
    body['acessibilidade'] =
        _acessibilidade.isNotEmpty ? _acessibilidade.join(', ') : '';
    body['opcoes_servico'] =
        _opcoesServico.isNotEmpty ? _opcoesServico.join(', ') : '';
    body['pagamentos'] = _pagamentos.isNotEmpty ? _pagamentos.join(', ') : '';
    body['estacionamento'] =
        _estacionamento.isNotEmpty ? _estacionamento.join(', ') : '';
    body['comodidades'] =
        _comodidades.isNotEmpty ? _comodidades.join(', ') : '';
    body['animais_estimacao'] =
        _animaisEstimacao.isNotEmpty ? _animaisEstimacao.join(', ') : '';
    body['opcoes_menu'] = _opcoesMenu.isNotEmpty ? _opcoesMenu.join(', ') : '';
  }

  Future<void> _onConfirmarComodidades(BuildContext context) async {
    TapFeedback.tap();
    final id = widget.estabelecimentoId;
    if (id == null) return;
    final body = <String, dynamic>{};
    _addComodidadesToBody(body);
    final prefs = PreferencesService();
    await prefs.init();
    final service = EstabelecimentosService(prefs);
    final ok = await service.atualizar(id, body);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Comodidades guardadas.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível guardar. Tente novamente.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _onConfirmarDados(BuildContext context) async {
    TapFeedback.tap();
    final id = widget.estabelecimentoId;
    if (id == null) {
      Navigator.of(context).pop();
      return;
    }
    final tel = _telefoneController.text.trim();
    final body = <String, dynamic>{
      'nome': _nomeController.text.trim(),
      'morada': _moradaController.text.trim(),
      'email': _emailController.text.trim(),
      'telefone':
          tel.isNotEmpty ? EstabelecimentoValidators.telefonePrefixo + tel : '',
      'categoria_id': (_categorias
              .indexOf(_categoriaSelecionada ?? _categorias[0])
              .clamp(0, _categorias.length - 1) +
          1),
    };
    for (var i = 0; i < _keysHorario.length; i++) {
      final list =
          _horariosSalvos.where((e) => e['dia'] == _diasHorario[i]).toList();
      if (list.isNotEmpty) {
        final h = list.first;
        final inicio = (h['inicio'] ?? '').trim();
        final fim = (h['fim'] ?? '').trim();
        if (_isEncerrado(inicio, fim)) {
          body[_keysHorario[i]] = inicio.isEmpty ? 'Encerrado' : inicio;
        } else if (fim.isNotEmpty) {
          body[_keysHorario[i]] = '$inicio - $fim';
        } else if (inicio.isNotEmpty) {
          body[_keysHorario[i]] = inicio;
        } else {
          // Dia excluído / sem horário: enviar null para a API limpar
          body[_keysHorario[i]] = null;
        }
      } else {
        body[_keysHorario[i]] = null;
      }
    }
    _addComodidadesToBody(body);
    if (kDebugMode) {
      debugPrint(
          '[EdicaoEstabelecimento] _onConfirmarDados — id=$id body=$body');
    }
    final prefs = PreferencesService();
    await prefs.init();
    final service = EstabelecimentosService(prefs);
    final ok = await service.atualizar(id, body);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alterações guardadas.')),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível guardar. Tente novamente.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  static const List<String> _diasHorario = [
    'Segunda',
    'Terça',
    'Quarta',
    'Quinta',
    'Sexta',
    'Sábado',
    'Domingo',
    'Feriados'
  ];

  /// Nomes dos dias para o diálogo (NovoHorarioAtendimentoPage usa "Segunda-Feira", etc.).
  static const Map<String, String> _diaParaDialog = {
    'Segunda': 'Segunda-Feira',
    'Terça': 'Terça-Feira',
    'Quarta': 'Quarta-Feira',
    'Quinta': 'Quinta-Feira',
    'Sexta': 'Sexta-Feira',
    'Sábado': 'Sábado',
    'Domingo': 'Domingo',
    'Feriados': 'Feriados',
  };
  static const Map<String, String> _dialogDiaParaNos = {
    'Segunda-Feira': 'Segunda',
    'Terça-Feira': 'Terça',
    'Quarta-Feira': 'Quarta',
    'Quinta-Feira': 'Quinta',
    'Sexta-Feira': 'Sexta',
    'Sábado': 'Sábado',
    'Domingo': 'Domingo',
    'Feriados': 'Feriados',
  };
  static const List<String> _keysHorario = [
    'horario_segunda',
    'horario_terca',
    'horario_quarta',
    'horario_quinta',
    'horario_sexta',
    'horario_sabado',
    'horario_domingo',
    'horario_feriados'
  ];

  bool _isEncerrado(String? inicio, String? fim) {
    final i = (inicio ?? '').trim().toLowerCase();
    final f = (fim ?? '').trim();
    if (i == 'encerrado' || i == 'fechado' || i == 'closed') return true;
    if (f.isEmpty && (i == 'encerrado' || i == 'fechado')) return true;
    return false;
  }

  String _formatarLinhaHorario(Map<String, String> h) {
    final dia = h['dia'] ?? '';
    final inicio = (h['inicio'] ?? '').trim();
    final fim = (h['fim'] ?? '').trim();
    if (inicio.isEmpty && fim.isEmpty) return '';
    if (_isEncerrado(inicio, fim)) return '$dia - Encerrado';
    if (fim.isEmpty) return '$dia, $inicio';
    return '$dia, das $inicio às $fim';
  }

  /// True se o horário tem algo a mostrar (não vazio ou Encerrado).
  bool _horarioTemDados(Map<String, String> h) {
    final inicio = (h['inicio'] ?? '').trim();
    final fim = (h['fim'] ?? '').trim();
    return inicio.isNotEmpty || fim.isNotEmpty || _isEncerrado(inicio, fim);
  }

  List<Map<String, String>> _parseHorariosFromApi(Map<String, dynamic> map) {
    final result = <Map<String, String>>[];
    for (var i = 0; i < _keysHorario.length; i++) {
      var val = map[_keysHorario[i]]?.toString().trim();
      // Fallback para Feriados: API pode usar outro nome de chave
      if ((val == null || val.isEmpty) && i == _keysHorario.length - 1) {
        val = map['horario_feriado']?.toString().trim() ??
            map['feriados']?.toString().trim();
      }
      if (val == null || val.isEmpty) continue;
      String inicio = '';
      String fim = '';
      final valLower = val.toLowerCase();
      if (valLower == 'encerrado' ||
          valLower == 'fechado' ||
          valLower == 'closed') {
        inicio = val.trim();
      } else if (val.contains(' às ') || val.contains('-')) {
        final parts = val.split(RegExp(r'\s*às\s*|\s*-\s*'));
        if (parts.length >= 2) {
          inicio = parts[0].trim();
          fim = parts[1].trim();
        } else {
          inicio = val;
        }
      } else {
        inicio = val;
      }
      result.add({
        'dia': _diasHorario[i],
        'inicio': inicio,
        'fim': fim,
      });
    }
    return result;
  }

  /// Garante lista com 8 itens (um por dia + Feriados); dias sem dados ficam com inicio/fim vazios (exibidos como "-").
  List<Map<String, String>> _normalizarHorariosOitoDias(
      List<Map<String, String>> lista) {
    final result = <Map<String, String>>[];
    for (final dia in _diasHorario) {
      final existing = lista.where((e) => e['dia'] == dia).toList();
      if (existing.isNotEmpty) {
        result.add(Map<String, String>.from(existing.first));
      } else {
        result.add({'dia': dia, 'inicio': '', 'fim': ''});
      }
    }
    return result;
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _emailController.dispose();
    _telefoneController.dispose();
    _moradaController.dispose();
    _timerFoto?.cancel();
    super.dispose();
  }

  void _onFotoTap(int index) {
    if (_fotoSelecionada != index) {
      setState(() {
        _fotoSelecionada = index;
      });
      _timerFoto?.cancel();
      _timerFoto = Timer(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _fotoSelecionada = null;
          });
        }
      });
    } else {
      setState(() {
        _fotoSelecionada = null;
      });
      _timerFoto?.cancel();
    }
  }

  void _adicionarHorario() async {
    final resultado = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const NovoHorarioAtendimentoPage(),
      ),
    );
    if (resultado != null && resultado is Map) {
      setState(() {
        _horariosSalvos = _normalizarHorariosOitoDias(_horariosSalvos);
        final diaDialog = resultado['dia']?.toString().trim() ?? '';
        final diaNos = _dialogDiaParaNos[diaDialog] ?? diaDialog;
        final idx = _diasHorario.indexOf(diaNos);
        if (idx >= 0 && idx < _horariosSalvos.length) {
          _horariosSalvos[idx] = {
            'dia': _diasHorario[idx],
            'inicio': resultado['inicio']?.toString().trim() ?? '',
            'fim': resultado['fim']?.toString().trim() ?? '',
          };
        }
      });
    }
  }

  void _editarHorario(int index) async {
    final h = index < _horariosSalvos.length ? _horariosSalvos[index] : null;
    final horarioParaDialog = h != null
        ? <String, String>{
            'dia': _diaParaDialog[h['dia']] ?? h['dia'] ?? '',
            'inicio': h['inicio'] ?? '',
            'fim': h['fim'] ?? '',
          }
        : null;
    final resultado = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NovoHorarioAtendimentoPage(
          horarioParaEditar: horarioParaDialog,
          indexParaEditar: index,
        ),
      ),
    );
    if (resultado != null && resultado is Map) {
      if (resultado['acao'] == 'excluir') {
        setState(() {
          _horariosSalvos = _normalizarHorariosOitoDias(_horariosSalvos);
          if (index < _horariosSalvos.length) {
            _horariosSalvos[index] = {
              'dia': _diasHorario[index],
              'inicio': '',
              'fim': '',
            };
          }
        });
      } else {
        setState(() {
          _horariosSalvos = _normalizarHorariosOitoDias(_horariosSalvos);
          if (index < _horariosSalvos.length) {
            _horariosSalvos[index] = {
              'dia': _diasHorario[index],
              'inicio': resultado['inicio']?.toString().trim() ?? '',
              'fim': resultado['fim']?.toString().trim() ?? '',
            };
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8F8F8),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
            onPressed: () => Navigator.of(context).pop(),
          ),
          centerTitle: true,
          title: const Text(
            'Edição',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_loadError) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8F8F8),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
            onPressed: () => Navigator.of(context).pop(),
          ),
          centerTitle: true,
          title: const Text(
            'Edição',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Não foi possível carregar os dados do estabelecimento.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Color(0xFF444444)),
                ),
                const SizedBox(height: 24),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _loading = true;
                      _loadError = false;
                    });
                    _carregarDetalhe();
                  },
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final nomeExibir = _dados?['nome']?.toString().trim();
    final titulo = _dados != null
        ? 'Edição de ${(nomeExibir != null && nomeExibir.isNotEmpty) ? nomeExibir : 'estabelecimento'}'
        : (widget.estabelecimentoId != null
            ? 'Edição'
            : 'Edição de Izakaya Cascais');
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: Text(
          titulo,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      backgroundColor: const Color(0xFFF8F8F8),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Abas
              Row(
                children: [
                  _AbaTopo(
                    texto: 'dados',
                    selecionada: _abaSelecionada == 0,
                    onTap: () => setState(() => _abaSelecionada = 0),
                  ),
                  _AbaTopo(
                    texto: 'comodidades',
                    selecionada: _abaSelecionada == 1,
                    onTap: () => setState(() => _abaSelecionada = 1),
                  ),
                  _AbaTopo(
                    texto: 'fotos',
                    selecionada: _abaSelecionada == 2,
                    onTap: () => setState(() => _abaSelecionada = 2),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (_abaSelecionada == 0) ...[
                // Formulário de dados
                const Text('Nome *',
                    style:
                        TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                const SizedBox(height: 4),
                TextFormField(
                  controller: _nomeController,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Categoria',
                    style:
                        TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  value: _categoriaSelecionada,
                  items: _categorias
                      .map((cat) =>
                          DropdownMenuItem(value: cat, child: Text(cat)))
                      .toList(),
                  onChanged: (v) => setState(() => _categoriaSelecionada = v),
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('E-mail *',
                    style:
                        TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                const SizedBox(height: 4),
                TextFormField(
                  controller: _emailController,
                  decoration: InputDecoration(
                    hintText: 'E-mail do estabelecimento',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    suffixIcon: const Icon(Icons.email_outlined, size: 20),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Telefone',
                    style:
                        TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                const SizedBox(height: 4),
                TextFormField(
                  controller: _telefoneController,
                  keyboardType: TextInputType.phone,
                  inputFormatters:
                      EstabelecimentoValidators.telefoneInputFormatters,
                  decoration: InputDecoration(
                    prefixText: EstabelecimentoValidators.telefonePrefixo,
                    prefixStyle: const TextStyle(
                      fontSize: 14,
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                    ),
                    hintText: 'XXX XXX XXX',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Morada',
                    style:
                        TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                const SizedBox(height: 4),
                TextFormField(
                  controller: _moradaController,
                  decoration: InputDecoration(
                    hintText: 'Morada do estabelecimento',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 18),
                const Text('horário de funcionamento',
                    style:
                        TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                const SizedBox(height: 8),
                ...() {
                  final children = <Widget>[];
                  for (var i = 0; i < _diasHorario.length; i++) {
                    final horario = i < _horariosSalvos.length
                        ? _horariosSalvos[i]
                        : <String, String>{
                            'dia': _diasHorario[i],
                            'inicio': '',
                            'fim': ''
                          };
                    if (!_horarioTemDados(horario)) continue;
                    final texto = _formatarLinhaHorario(horario);
                    if (texto.isEmpty) continue;
                    children.add(
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                texto,
                                style: const TextStyle(
                                    fontSize: 15, color: Colors.black),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => _editarHorario(i),
                              child: const Icon(Icons.edit,
                                  size: 20, color: Colors.black54),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return children;
                }(),
                OutlinedButton.icon(
                  onPressed: _adicionarHorario,
                  icon: const Icon(Icons.add, color: Colors.black),
                  label: const Text('novo horário',
                      style: TextStyle(color: Colors.black)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFBDBDBD)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(
                        vertical: 10, horizontal: 12),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _onConfirmarDados(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD600),
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('confirmar',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 16)),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward, size: 20),
                      ],
                    ),
                  ),
                ),
              ],
              if (_abaSelecionada == 1) ...[
                const SizedBox(height: 12),
                const Text('acessibilidade',
                    style:
                        TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _ChipComodidade(
                        texto: 'entrada',
                        selecionado:
                            _comodidadeSelecionada(_acessibilidade, 'entrada'),
                        onTap: () => _toggleComodidade(_acessibilidade,
                            'entrada', (s) => _acessibilidade = s)),
                    _ChipComodidade(
                        texto: 'wc',
                        selecionado:
                            _comodidadeSelecionada(_acessibilidade, 'wc'),
                        onTap: () => _toggleComodidade(
                            _acessibilidade, 'wc', (s) => _acessibilidade = s)),
                    _ChipComodidade(
                        texto: 'assento',
                        selecionado:
                            _comodidadeSelecionada(_acessibilidade, 'assento'),
                        onTap: () => _toggleComodidade(_acessibilidade,
                            'assento', (s) => _acessibilidade = s)),
                    _ChipComodidade(
                        texto: 'estacionamento',
                        selecionado: _comodidadeSelecionada(
                            _acessibilidade, 'estacionamento'),
                        onTap: () => _toggleComodidade(_acessibilidade,
                            'estacionamento', (s) => _acessibilidade = s)),
                    _ChipComodidade(
                        texto: 'elevador',
                        selecionado:
                            _comodidadeSelecionada(_acessibilidade, 'elevador'),
                        onTap: () => _toggleComodidade(_acessibilidade,
                            'elevador', (s) => _acessibilidade = s)),
                  ],
                ),
                const SizedBox(height: 22),
                const Text('opções de serviço',
                    style:
                        TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _ChipComodidade(
                        texto: 'aceita reservas',
                        selecionado: _comodidadeSelecionada(
                            _opcoesServico, 'aceita reservas'),
                        onTap: () => _toggleComodidade(_opcoesServico,
                            'aceita reservas', (s) => _opcoesServico = s)),
                    _ChipComodidade(
                        texto: 'refeição no local',
                        selecionado: _comodidadeSelecionada(
                            _opcoesServico, 'refeição no local'),
                        onTap: () => _toggleComodidade(_opcoesServico,
                            'refeição no local', (s) => _opcoesServico = s)),
                    _ChipComodidade(
                        texto: 'mesas externas',
                        selecionado: _comodidadeSelecionada(
                            _opcoesServico, 'mesas externas'),
                        onTap: () => _toggleComodidade(_opcoesServico,
                            'mesas externas', (s) => _opcoesServico = s)),
                    _ChipComodidade(
                        texto: 'entrega',
                        selecionado:
                            _comodidadeSelecionada(_opcoesServico, 'entrega'),
                        onTap: () => _toggleComodidade(_opcoesServico,
                            'entrega', (s) => _opcoesServico = s)),
                    _ChipComodidade(
                        texto: 'para viagem',
                        selecionado: _comodidadeSelecionada(
                            _opcoesServico, 'para viagem'),
                        onTap: () => _toggleComodidade(_opcoesServico,
                            'para viagem', (s) => _opcoesServico = s)),
                    _ChipComodidade(
                        texto: 'drive-through',
                        selecionado: _comodidadeSelecionada(
                            _opcoesServico, 'drive-through'),
                        onTap: () => _toggleComodidade(_opcoesServico,
                            'drive-through', (s) => _opcoesServico = s)),
                  ],
                ),
                const SizedBox(height: 22),
                const Text('pagamentos',
                    style:
                        TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _ChipComodidade(
                        texto: 'cartões de crédito',
                        selecionado: _comodidadeSelecionada(
                            _pagamentos, 'cartões de crédito'),
                        onTap: () => _toggleComodidade(_pagamentos,
                            'cartões de crédito', (s) => _pagamentos = s)),
                    _ChipComodidade(
                        texto: 'cartões de débito',
                        selecionado: _comodidadeSelecionada(
                            _pagamentos, 'cartões de débito'),
                        onTap: () => _toggleComodidade(_pagamentos,
                            'cartões de débito', (s) => _pagamentos = s)),
                    _ChipComodidade(
                        texto: 'pagamentos contactless',
                        selecionado: _comodidadeSelecionada(
                            _pagamentos, 'pagamentos contactless'),
                        onTap: () => _toggleComodidade(_pagamentos,
                            'pagamentos contactless', (s) => _pagamentos = s)),
                    _ChipComodidade(
                        texto: 'cartões de alimentação',
                        selecionado: _comodidadeSelecionada(
                            _pagamentos, 'cartões de alimentação'),
                        onTap: () => _toggleComodidade(_pagamentos,
                            'cartões de alimentação', (s) => _pagamentos = s)),
                    _ChipComodidade(
                        texto: 'dinheiro',
                        selecionado:
                            _comodidadeSelecionada(_pagamentos, 'dinheiro'),
                        onTap: () => _toggleComodidade(
                            _pagamentos, 'dinheiro', (s) => _pagamentos = s)),
                  ],
                ),
                const SizedBox(height: 22),
                const Text('estacionamento',
                    style:
                        TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _ChipComodidade(
                        texto: 'coberto gratuito',
                        selecionado: _comodidadeSelecionada(
                            _estacionamento, 'coberto gratuito'),
                        onTap: () => _toggleComodidade(_estacionamento,
                            'coberto gratuito', (s) => _estacionamento = s)),
                    _ChipComodidade(
                        texto: 'descoberto gratuito',
                        selecionado: _comodidadeSelecionada(
                            _estacionamento, 'descoberto gratuito'),
                        onTap: () => _toggleComodidade(_estacionamento,
                            'descoberto gratuito', (s) => _estacionamento = s)),
                    _ChipComodidade(
                        texto: 'na rua',
                        selecionado:
                            _comodidadeSelecionada(_estacionamento, 'na rua'),
                        onTap: () => _toggleComodidade(_estacionamento,
                            'na rua', (s) => _estacionamento = s)),
                  ],
                ),
                const SizedBox(height: 22),
                const Text('comodidades',
                    style:
                        TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _ChipComodidade(
                        texto: 'banheiro',
                        selecionado:
                            _comodidadeSelecionada(_comodidades, 'banheiro'),
                        onTap: () => _toggleComodidade(
                            _comodidades, 'banheiro', (s) => _comodidades = s)),
                    _ChipComodidade(
                        texto: 'wifi gratuito',
                        selecionado: _comodidadeSelecionada(
                            _comodidades, 'wifi gratuito'),
                        onTap: () => _toggleComodidade(_comodidades,
                            'wifi gratuito', (s) => _comodidades = s)),
                    _ChipComodidade(
                        texto: 'cadeiras altas',
                        selecionado: _comodidadeSelecionada(
                            _comodidades, 'cadeiras altas'),
                        onTap: () => _toggleComodidade(_comodidades,
                            'cadeiras altas', (s) => _comodidades = s)),
                  ],
                ),
                const SizedBox(height: 22),
                const Text('animais de estimação',
                    style:
                        TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _ChipComodidade(
                        texto: 'cães e gatos podem ficar na área externa',
                        selecionado: _comodidadeSelecionada(_animaisEstimacao,
                            'cães e gatos podem ficar na área externa'),
                        onTap: () => _toggleComodidade(
                            _animaisEstimacao,
                            'cães e gatos podem ficar na área externa',
                            (s) => _animaisEstimacao = s)),
                    _ChipComodidade(
                        texto: 'a presença de cães e gatos é permitida',
                        selecionado: _comodidadeSelecionada(_animaisEstimacao,
                            'a presença de cães e gatos é permitida'),
                        onTap: () => _toggleComodidade(
                            _animaisEstimacao,
                            'a presença de cães e gatos é permitida',
                            (s) => _animaisEstimacao = s)),
                  ],
                ),
                const SizedBox(height: 22),
                const Text('opções no menu',
                    style:
                        TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _ChipComodidade(
                        texto: 'opções veganas',
                        selecionado: _comodidadeSelecionada(
                            _opcoesMenu, 'opções veganas'),
                        onTap: () => _toggleComodidade(_opcoesMenu,
                            'opções veganas', (s) => _opcoesMenu = s)),
                    _ChipComodidade(
                        texto: 'bebidas alcoólicas',
                        selecionado: _comodidadeSelecionada(
                            _opcoesMenu, 'bebidas alcoólicas'),
                        onTap: () => _toggleComodidade(_opcoesMenu,
                            'bebidas alcoólicas', (s) => _opcoesMenu = s)),
                    _ChipComodidade(
                        texto: 'opções vegetarianas',
                        selecionado: _comodidadeSelecionada(
                            _opcoesMenu, 'opções vegetarianas'),
                        onTap: () => _toggleComodidade(_opcoesMenu,
                            'opções vegetarianas', (s) => _opcoesMenu = s)),
                    _ChipComodidade(
                        texto: 'opções sem glúten',
                        selecionado: _comodidadeSelecionada(
                            _opcoesMenu, 'opções sem glúten'),
                        onTap: () => _toggleComodidade(_opcoesMenu,
                            'opções sem glúten', (s) => _opcoesMenu = s)),
                    _ChipComodidade(
                        texto: 'opções sem lactose',
                        selecionado: _comodidadeSelecionada(
                            _opcoesMenu, 'opções sem lactose'),
                        onTap: () => _toggleComodidade(_opcoesMenu,
                            'opções sem lactose', (s) => _opcoesMenu = s)),
                    _ChipComodidade(
                        texto: 'sobremesas',
                        selecionado:
                            _comodidadeSelecionada(_opcoesMenu, 'sobremesas'),
                        onTap: () => _toggleComodidade(
                            _opcoesMenu, 'sobremesas', (s) => _opcoesMenu = s)),
                    _ChipComodidade(
                        texto: 'vinhos',
                        selecionado:
                            _comodidadeSelecionada(_opcoesMenu, 'vinhos'),
                        onTap: () => _toggleComodidade(
                            _opcoesMenu, 'vinhos', (s) => _opcoesMenu = s)),
                  ],
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _onConfirmarComodidades(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD600),
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('confirmar',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 16)),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward, size: 20),
                      ],
                    ),
                  ),
                ),
              ],
              if (_abaSelecionada == 2) ...[
                const SizedBox(height: 12),
                _buildSecaoFotos('foto do perfil', 'principal', 0),
                const SizedBox(height: 22),
                _buildSecaoFotos('exterior', 'exterior', 1),
                const SizedBox(height: 22),
                _buildSecaoFotos('interior', 'interior', 2),
                const SizedBox(height: 22),
                _buildSecaoFotos('cardápio', 'cardapio', 3),
                const SizedBox(height: 22),
                _buildSecaoFotos('pratos e bebidas', 'pratos_bebidas', 4),
                const SizedBox(height: 22),
                _buildSecaoFotos('clientes', 'clientes', 5),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _uploadingFotos
                        ? null
                        : () {
                            TapFeedback.tap();
                            _onConfirmarFotos(context);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD600),
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _uploadingFotos
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('confirmar',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16)),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward, size: 20),
                            ],
                          ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AbaTopo extends StatelessWidget {
  final String texto;
  final bool selecionada;
  final VoidCallback onTap;
  const _AbaTopo(
      {required this.texto,
      required this.selecionada,
      required this.onTap,
      Key? key})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 38,
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(
            color:
                selecionada ? const Color(0xFFFFD600) : const Color(0xFFEFEFEF),
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              texto,
              style: TextStyle(
                color: selecionada ? Colors.black : Colors.grey[700],
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
              maxLines: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChipComodidade extends StatelessWidget {
  final String texto;
  final bool selecionado;
  final VoidCallback? onTap;
  const _ChipComodidade({
    required this.texto,
    this.selecionado = false,
    this.onTap,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: selecionado ? const Color(0xFFFFD600) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
            color:
                selecionado ? const Color(0xFFFFD600) : const Color(0xFFBDBDBD),
            width: 1.2),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.w500,
          fontSize: 15,
        ),
      ),
    );
    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: child);
    }
    return child;
  }
}

// Adicionar widgets auxiliares para as fotos

class _FotoThumb extends StatefulWidget {
  final String asset;

  /// URL da imagem (da API). Se não null, usa Image.network; senão usa Image.asset(asset) ou Image.file se localFilePath estiver definido.
  final String? imageUrl;

  /// Caminho local (ficheiro). Quando definido, usa Image.file em vez de network/asset.
  final String? localFilePath;
  final bool selecionada;
  final VoidCallback onTap;

  /// Chamado quando o utilizador toca no ícone de lixeira para excluir a foto.
  final VoidCallback? onDelete;

  /// Chamado quando Image.network falha (404 etc.); a foto deixa de ser exibida.
  final VoidCallback? onLoadError;
  const _FotoThumb(
    this.asset, {
    this.imageUrl,
    this.localFilePath,
    required this.selecionada,
    required this.onTap,
    this.onDelete,
    this.onLoadError,
    Key? key,
  }) : super(key: key);

  @override
  State<_FotoThumb> createState() => _FotoThumbState();
}

class _FotoThumbState extends State<_FotoThumb>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeBlur;
  late Animation<Offset> _slideTrash;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeBlur = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _slideTrash =
        Tween<Offset>(begin: const Offset(0, 0.7), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    if (widget.selecionada) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant _FotoThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selecionada && !oldWidget.selecionada) {
      _controller.forward();
    } else if (!widget.selecionada && oldWidget.selecionada) {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildThumbImage() {
    const w = 140.0;
    const h = 110.0;
    if (widget.localFilePath != null && widget.localFilePath!.isNotEmpty) {
      return Image.file(
        File(widget.localFilePath!),
        width: w,
        height: h,
        fit: BoxFit.cover,
      );
    }
    if (widget.imageUrl != null && widget.imageUrl!.isNotEmpty) {
      return Image.network(
        widget.imageUrl!,
        width: w,
        height: h,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            width: w,
            height: h,
            decoration: BoxDecoration(
              color: const Color(0xFFE0E0E0),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        },
        errorBuilder: (_, __, ___) {
          if (widget.onLoadError != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              widget.onLoadError!();
            });
            return const SizedBox.shrink();
          }
          return Image.asset(
            widget.asset,
            width: w,
            height: h,
            fit: BoxFit.cover,
          );
        },
      );
    }
    return Image.asset(
      widget.asset,
      width: w,
      height: h,
      fit: BoxFit.cover,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: _buildThumbImage(),
          ),
          // Blur animado
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: AnimatedBuilder(
                animation: _fadeBlur,
                builder: (context, child) {
                  return Opacity(
                    opacity: _fadeBlur.value,
                    child: _fadeBlur.value > 0
                        ? Stack(
                            children: [
                              BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                                child: Container(
                                  color: Colors.black.withOpacity(0.08),
                                ),
                              ),
                            ],
                          )
                        : const SizedBox.shrink(),
                  );
                },
              ),
            ),
          ),
          // Lixeira animada
          AnimatedBuilder(
            animation: _slideTrash,
            builder: (context, child) {
              return SlideTransition(
                position: _slideTrash,
                child: Opacity(
                  opacity: _fadeBlur.value,
                  child: GestureDetector(
                    onTap: () {
                      if (widget.onDelete != null) {
                        widget.onDelete!();
                      } else {
                        widget.onTap();
                      }
                    },
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.75),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.delete_outline,
                          size: 30, color: Colors.black),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _FotoAdd extends StatelessWidget {
  final VoidCallback? onTap;
  const _FotoAdd({this.onTap, Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    final child = Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: const Color(0xFFD1D5DB), width: 2, style: BorderStyle.solid),
      ),
      child: const Center(
        child: Icon(Icons.add, size: 32, color: Color(0xFFD1D5DB)),
      ),
    );
    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: child);
    }
    return child;
  }
}
