import 'package:flutter/material.dart';

import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/services/preferences_service.dart';

/// Página para editar uma publicação existente (PATCH).
class EditarPublicacaoPage extends StatefulWidget {
  final int estabelecimentoId;
  final int postId;
  final Map<String, dynamic> post;

  const EditarPublicacaoPage({
    Key? key,
    required this.estabelecimentoId,
    required this.postId,
    required this.post,
  }) : super(key: key);

  @override
  State<EditarPublicacaoPage> createState() => _EditarPublicacaoPageState();
}

class _EditarPublicacaoPageState extends State<EditarPublicacaoPage> {
  late final TextEditingController _descricaoController;
  int _tipo = 1;
  String _categoria = 'todas';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final desc = widget.post['descricao']?.toString() ?? '';
    final t = widget.post['tipo'];
    if (t is int) {
      _tipo = t.clamp(1, 3);
    } else {
      _tipo = int.tryParse(t?.toString() ?? '1') ?? 1;
      if (_tipo < 1 || _tipo > 3) _tipo = 1;
    }
    final cat = widget.post['categoria']?.toString() ?? 'todas';
    _categoria = cat == 'benefícios' || cat == 'eventos' ? cat : 'todas';
    _descricaoController = TextEditingController(text: desc);
  }

  @override
  void dispose() {
    _descricaoController.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final texto = _descricaoController.text.trim();
    if (texto.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escreva uma descrição.')),
      );
      return;
    }
    setState(() => _isSaving = true);
    final prefs = PreferencesService();
    await prefs.init();
    final result = await EstabelecimentosService(prefs).atualizarPost(
      widget.estabelecimentoId,
      widget.postId,
      <String, dynamic>{
        'descricao': texto,
        'tipo': _tipo,
        'categoria': _categoria,
      },
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Publicação atualizada.')),
      );
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.errorMessage ?? 'Erro ao guardar.')),
      );
    }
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
          'Editar publicação',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!, width: 1),
              ),
              child: TextField(
                controller: _descricaoController,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Descrição da publicação',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                style: const TextStyle(
                  color: Color(0xFF666666),
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Tipo',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildTipoChip(1, 'Foto'),
                _buildTipoChip(2, 'Foto + promoção'),
                _buildTipoChip(3, 'Texto/evento'),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Categoria',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildCategoriaChip('todas'),
                _buildCategoriaChip('benefícios'),
                _buildCategoriaChip('eventos'),
              ],
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isSaving ? null : _guardar,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFD600),
                foregroundColor: Colors.black,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _isSaving
                  ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      'Guardar',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTipoChip(int value, String label) {
    final selected = _tipo == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (v) => setState(() => _tipo = value),
      selectedColor: const Color(0xFFFFD600),
      labelStyle: TextStyle(
        color: selected ? Colors.black : const Color(0xFF666666),
        fontSize: 12,
      ),
    );
  }

  Widget _buildCategoriaChip(String value) {
    final selected = _categoria == value;
    return ChoiceChip(
      label: Text(value == 'todas' ? 'Todas' : value),
      selected: selected,
      onSelected: (v) => setState(() => _categoria = value),
      selectedColor: const Color(0xFFFFD600),
      labelStyle: TextStyle(
        color: selected ? Colors.black : const Color(0xFF666666),
        fontSize: 12,
      ),
    );
  }
}
