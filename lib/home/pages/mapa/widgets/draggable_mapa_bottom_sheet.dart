import 'package:flutter/material.dart';
import 'package:carris_passageiro/home/pages/mapa/widgets/mapa_bottom_sheet_content.dart';

class DraggableMapaBottomSheet extends StatefulWidget {
  final bool isDarkMap;
  final String searchTerm;
  final bool isBottomSheetMinimized;
  final VoidCallback onResetMinimization;
  final List<Map<String, dynamic>> estabelecimentosProximos;
  final bool loadingProximos;
  final void Function(Set<String>)? onApplyFilters;
  final Set<String> initialFiltrosLabels;

  const DraggableMapaBottomSheet({
    required this.isDarkMap,
    required this.searchTerm,
    required this.isBottomSheetMinimized,
    required this.onResetMinimization,
    required this.estabelecimentosProximos,
    required this.loadingProximos,
    this.onApplyFilters,
    this.initialFiltrosLabels = const {},
    Key? key,
  }) : super(key: key);

  @override
  State<DraggableMapaBottomSheet> createState() =>
      _DraggableMapaBottomSheetState();
}

class _DraggableMapaBottomSheetState extends State<DraggableMapaBottomSheet> {
  double get _minSheet =>
      (widget.isDarkMap && widget.isBottomSheetMinimized) ? 0.08 : 0.18;
  final double _maxSheet = 0.46;
  double _sheetExtent = 0.60;
  bool _isExpanded = true;

  @override
  void initState() {
    super.initState();
    _sheetExtent = widget.isBottomSheetMinimized ? _minSheet : _maxSheet;
    _isExpanded = !widget.isBottomSheetMinimized;
    print(
        'initState - isBottomSheetMinimized: ${widget.isBottomSheetMinimized}'); // Debug
  }

  @override
  void didUpdateWidget(DraggableMapaBottomSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    print(
        'didUpdateWidget - isBottomSheetMinimized: ${widget.isBottomSheetMinimized}'); // Debug
    if (widget.isBottomSheetMinimized && !oldWidget.isBottomSheetMinimized) {
      print('Minimizando bottom sheet via didUpdateWidget'); // Debug
      setState(() {
        _sheetExtent = _minSheet;
        _isExpanded = false; // Força o estado para false
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        children: [
          // Só mostra o overlay se não estiver minimizado
          if (!widget.isBottomSheetMinimized && _isExpanded)
            GestureDetector(
              onTap: () {
                setState(() {
                  _sheetExtent = _minSheet;
                  _isExpanded = false;
                });
              },
              behavior: HitTestBehavior.opaque,
              child: Container(
                color: Colors.black.withOpacity(0.25),
              ),
            ),
          Align(
            alignment: Alignment.bottomCenter,
            child: NotificationListener<DraggableScrollableNotification>(
              onNotification: (notification) {
                // Só atualiza o estado se não estiver sendo minimizado programaticamente
                if (!widget.isBottomSheetMinimized) {
                  setState(() {
                    _sheetExtent = notification.extent;
                    _isExpanded = _sheetExtent > _minSheet;
                  });
                }

                // Reset da minimização quando expandir
                if (_sheetExtent > _minSheet && widget.isBottomSheetMinimized) {
                  widget.onResetMinimization();
                }

                return true;
              },
              child: DraggableScrollableSheet(
                key: ValueKey(
                    widget.isBottomSheetMinimized), // Força reconstrução
                initialChildSize:
                    widget.isBottomSheetMinimized ? _minSheet : _maxSheet,
                minChildSize: _minSheet,
                maxChildSize: _maxSheet,
                builder: (context, scrollController) {
                  return Container(
                    decoration: BoxDecoration(
                      color: widget.isDarkMap
                          ? const Color(0xFF23232A)
                          : Colors.white,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(18),
                        topRight: Radius.circular(18),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 12,
                          offset: const Offset(0, -2),
                        ),
                      ],
                    ),
                    child: ListView(
                      controller: scrollController,
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(context).padding.bottom + 16,
                      ),
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 5,
                            margin: const EdgeInsets.only(top: 8, bottom: 8),
                            decoration: BoxDecoration(
                              color: widget.isDarkMap
                                  ? Colors.grey[700]
                                  : Colors.grey[300],
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        MapaBottomSheetContent(
                          isDarkMap: widget.isDarkMap,
                          searchTerm: widget.searchTerm,
                          estabelecimentosProximos: widget.estabelecimentosProximos,
                          loadingProximos: widget.loadingProximos,
                          onApplyFilters: widget.onApplyFilters,
                          initialFiltrosLabels: widget.initialFiltrosLabels,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
