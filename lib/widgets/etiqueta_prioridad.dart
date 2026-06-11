import 'package:flutter/material.dart';

import '../models/tarea.dart';

/// Etiqueta de color que representa la prioridad de una tarea.
///
/// Rojo = alta, ámbar = media, verde = baja (definido en [PrioridadX.color]).
class EtiquetaPrioridad extends StatelessWidget {
  const EtiquetaPrioridad({super.key, required this.prioridad});

  final Prioridad prioridad;

  @override
  Widget build(BuildContext context) {
    final color = prioridad.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 8,
            width: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            prioridad.etiqueta,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
