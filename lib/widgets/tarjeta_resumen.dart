import 'package:flutter/material.dart';

import '../utils/constants.dart';

/// Tarjeta compacta que muestra un contador con su etiqueta.
///
/// Se usa en las pantallas de inicio para resumir el estado de las tareas
/// (pendientes, en proceso, finalizadas).
class TarjetaResumen extends StatelessWidget {
  const TarjetaResumen({
    super.key,
    required this.cantidad,
    required this.etiqueta,
    required this.icono,
    required this.color,
  });

  final int cantidad;
  final String etiqueta;
  final IconData icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.light.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icono, color: color, size: 22),
          ),
          const SizedBox(height: 10),
          Text(
            '$cantidad',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.dark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            etiqueta,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
