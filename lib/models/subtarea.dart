/// Modelo de datos de una subtarea dentro de una tarea.
///
/// El estado [completadoSubtarea] es mutable porque cambia al marcar/desmarcar
/// el checkbox en la pantalla de detalle.
class Subtarea {
  Subtarea({
    required this.idSubtarea,
    required this.tituloSubtarea,
    this.completadoSubtarea = false,
    required this.idTareaFK,
  });

  final int idSubtarea;
  final String tituloSubtarea;
  bool completadoSubtarea;
  final int idTareaFK;

  /// Crea una [Subtarea] a partir del JSON que envía el backend.
  factory Subtarea.fromJson(Map<String, dynamic> json) {
    return Subtarea(
      idSubtarea: json['idSubtarea'] as int,
      tituloSubtarea: json['tituloSubtarea'] as String,
      completadoSubtarea: json['completadoSubtarea'] as bool,
      idTareaFK: json['idTareaFK'] as int,
    );
  }

  /// Serializa la subtarea al formato que espera el backend.
  Map<String, dynamic> toJson() {
    return {
      'idSubtarea': idSubtarea,
      'tituloSubtarea': tituloSubtarea,
      'completadoSubtarea': completadoSubtarea,
      'idTareaFK': idTareaFK,
    };
  }
}
