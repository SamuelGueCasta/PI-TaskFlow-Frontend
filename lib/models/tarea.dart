import 'package:flutter/material.dart';

import '../utils/constants.dart';

/// Nivel de prioridad de una tarea.
enum Prioridad { alta, media, baja }

/// Helpers de presentación para [Prioridad].
extension PrioridadX on Prioridad {
  /// Texto mostrado en la etiqueta de prioridad.
  String get etiqueta {
    switch (this) {
      case Prioridad.alta:
        return 'Alta';
      case Prioridad.media:
        return 'Media';
      case Prioridad.baja:
        return 'Baja';
    }
  }

  /// Color asociado a la prioridad.
  Color get color {
    switch (this) {
      case Prioridad.alta:
        return AppColors.error;
      case Prioridad.media:
        return AppColors.warning;
      case Prioridad.baja:
        return AppColors.success;
    }
  }
}

/// Estado del ciclo de vida de una tarea.
enum Estado { pendiente, enProceso, finalizada }

/// Helpers de presentación y serialización para [Estado].
extension EstadoX on Estado {
  /// Texto mostrado en la etiqueta de estado.
  String get etiqueta {
    switch (this) {
      case Estado.pendiente:
        return 'Pendiente';
      case Estado.enProceso:
        return 'En proceso';
      case Estado.finalizada:
        return 'Finalizada';
    }
  }

  /// Color asociado al estado (coherente con las tarjetas de resumen).
  Color get color {
    switch (this) {
      case Estado.pendiente:
        return AppColors.warning;
      case Estado.enProceso:
        return AppColors.medium;
      case Estado.finalizada:
        return AppColors.success;
    }
  }

  /// Serializa el estado al valor que espera el backend.
  ///
  /// Nótese que [Estado.enProceso] se serializa como `en_proceso` (con guión
  /// bajo), no como `enProceso`.
  String toJson() {
    switch (this) {
      case Estado.pendiente:
        return 'pendiente';
      case Estado.enProceso:
        return 'en_proceso';
      case Estado.finalizada:
        return 'finalizada';
    }
  }

  /// Mapeo inverso de [toJson]: convierte el valor del backend en un [Estado].
  ///
  /// `en_proceso` → [Estado.enProceso]. Si el valor es desconocido, devuelve
  /// [Estado.pendiente] como valor por defecto seguro.
  static Estado fromJson(String value) {
    switch (value) {
      case 'pendiente':
        return Estado.pendiente;
      case 'en_proceso':
        return Estado.enProceso;
      case 'finalizada':
        return Estado.finalizada;
      default:
        return Estado.pendiente;
    }
  }
}

/// Modelo de datos de una tarea, alineado con el contrato del backend FastAPI.
class Tarea {
  const Tarea({
    required this.idTarea,
    required this.tituloTarea,
    this.descripcionTarea,
    required this.fechaCreacionTarea,
    required this.estadoTarea,
    required this.prioridadTarea,
    this.fechaLimiteTarea,
    required this.idProyectoFK,
    required this.idUsuarioFK,
    required this.nombreProyecto,
    required this.usuariosAsignados,
  });

  final int idTarea;
  final String tituloTarea;

  /// Descripción detallada de la tarea. Opcional.
  final String? descripcionTarea;

  /// Fecha de creación en formato ISO `yyyy-MM-dd`.
  final String fechaCreacionTarea;

  final Estado estadoTarea;
  final Prioridad prioridadTarea;

  /// Fecha límite en formato ISO `yyyy-MM-dd`. Opcional.
  final String? fechaLimiteTarea;

  final int idProyectoFK;
  final int idUsuarioFK;
  final String nombreProyecto;

  /// Ids de los usuarios asignados a la tarea.
  final List<int> usuariosAsignados;

  /// Crea una [Tarea] a partir del JSON que envía el backend.
  factory Tarea.fromJson(Map<String, dynamic> json) {
    return Tarea(
      idTarea: json['idTarea'] as int,
      tituloTarea: json['tituloTarea'] as String,
      descripcionTarea: json['descripcionTarea'] as String?,
      fechaCreacionTarea: json['fecha_creacionTarea'] as String,
      estadoTarea: EstadoX.fromJson(json['estadoTarea'] as String),
      prioridadTarea: Prioridad.values.byName(json['prioridadTarea'] as String),
      fechaLimiteTarea: json['fecha_limiteTarea'] as String?,
      idProyectoFK: json['idProyectoFK'] as int,
      idUsuarioFK: json['idUsuarioFK'] as int,
      nombreProyecto: json['nombreProyecto'] as String,
      usuariosAsignados:
          (json['usuarios_asignados'] as List).map((e) => e as int).toList(),
    );
  }

  /// Serializa la tarea al formato que espera el backend.
  Map<String, dynamic> toJson() {
    return {
      'idTarea': idTarea,
      'tituloTarea': tituloTarea,
      'descripcionTarea': descripcionTarea,
      'fecha_creacionTarea': fechaCreacionTarea,
      'estadoTarea': estadoTarea.toJson(),
      'prioridadTarea': prioridadTarea.name,
      'fecha_limiteTarea': fechaLimiteTarea,
      'idProyectoFK': idProyectoFK,
      'idUsuarioFK': idUsuarioFK,
      'nombreProyecto': nombreProyecto,
      'usuarios_asignados': usuariosAsignados,
    };
  }
}
