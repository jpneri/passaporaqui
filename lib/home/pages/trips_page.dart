import 'package:flutter/material.dart';
import 'package:carris_passageiro/theme/colors.dart';

class TripsPage extends StatefulWidget {
  const TripsPage({super.key});

  @override
  State<TripsPage> createState() => _TripsPageState();
}

class _TripsPageState extends State<TripsPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Minhas Viagens',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.secondary,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildTripCard(
            'Linha 728',
            'Campo Grande → Sete Rios',
            '10:30',
            'Concluída',
            Colors.green,
          ),
          const SizedBox(height: 12),
          _buildTripCard(
            'Linha 736',
            'Campo Grande → Entrecampos',
            '10:45',
            'Em andamento',
            Colors.orange,
          ),
          const SizedBox(height: 12),
          _buildTripCard(
            'Linha 728',
            'Campo Grande → Sete Rios',
            '09:15',
            'Concluída',
            Colors.green,
          ),
          const SizedBox(height: 12),
          _buildTripCard(
            'Linha 736',
            'Campo Grande → Entrecampos',
            '08:30',
            'Concluída',
            Colors.green,
          ),
        ],
      ),
    );
  }

  Widget _buildTripCard(
    String line,
    String route,
    String time,
    String status,
    Color statusColor,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    line,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        route,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Partida: $time',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: () {},
                  icon: SizedBox(
                    width: 18,
                    height: 18,
                    child: Image.asset(
                      'assets/icons/minha_conta_gerente.png',
                      width: 18,
                      height: 18,
                      color: AppColors.primary,
                    ),
                  ),
                  label: const Text('Ver detalhes'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                  ),
                ),
                TextButton.icon(
                  onPressed: () {},
                  icon: SizedBox(
                    width: 18,
                    height: 18,
                    child: Image.asset(
                      'assets/icons/votar_em_estabelecimentos.png',
                      width: 18,
                      height: 18,
                      color: AppColors.primary,
                    ),
                  ),
                  label: const Text('Repetir viagem'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
