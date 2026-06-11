import 'package:flutter/material.dart';

import '../../models/subtarea.dart';
import '../../models/tarea.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/etiqueta_estado.dart';
import '../../widgets/etiqueta_prioridad.dart';

/// Pantalla de detalle de una tarea.
///
/// Muestra toda la información de la tarea, permite cambiar su estado
/// (solo para el usuario, no para el admin) y gestionar sus subtareas
/// cargadas desde el backend.
class DetalleTareaScreen extends StatefulWidget {
  const DetalleTareaScreen({
    super.key,
    required this.tarea,
    this.esAdmin = false,
  });

  final Tarea tarea;

  /// Si es `true`, oculta el selector de estado (vista de admin).
  final bool esAdmin;

  @override
  State<DetalleTareaScreen> createState() => _DetalleTareaScreenState();
}

class _DetalleTareaScreenState extends State<DetalleTareaScreen> {
  late Estado _estado;

  /// Subtareas reales cargadas desde el backend.
  List<Subtarea> _subtareas = [];

  /// Carga de subtareas en curso.
  bool _cargandoSubtareas = true;

  @override
  void initState() {
    super.initState();
    _estado = widget.tarea.estadoTarea;
    _cargarSubtareas();
  }

  /// Carga las subtareas de la tarea desde el backend.
  Future<void> _cargarSubtareas() async {
    setState(() => _cargandoSubtareas = true);
    try {
      final datos = await ApiService.getSubtareas(widget.tarea.idTarea);
      if (!mounted) return;
      setState(() {
        _subtareas = datos.map(Subtarea.fromJson).toList();
        _cargandoSubtareas = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _cargandoSubtareas = false);
      _mostrarMensaje('No se pudo conectar al servidor. Comprueba tu conexión');
    }
  }

  /// Muestra un SnackBar de error/aviso.
  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(mensaje),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
  }

  /// Descripción a mostrar (con texto por defecto si la tarea no la trae).
  String get _descripcion =>
      widget.tarea.descripcionTarea ??
      'Completar esta tarea siguiendo las pautas del proyecto y '
          'coordinando con el equipo responsable. Revisa los detalles '
          'antes de marcarla como finalizada.';

  String get _fechaCreacion => widget.tarea.fechaCreacionTarea;

  int get _completadas => _subtareas.where((s) => s.completadoSubtarea).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        foregroundColor: AppColors.dark,
        title: Text(
          widget.tarea.tituloTarea,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.dark,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            _buildTarjetaInfo(),
            if (!widget.esAdmin) ...[
              const SizedBox(height: 22),
              _buildSelectorEstado(),
            ],
            const SizedBox(height: 26),
            _buildSubtareas(),
          ],
        ),
      ),
    );
  }

  // --- Información de la tarea -------------------------------------------

  Widget _buildTarjetaInfo() {
    final tarea = widget.tarea;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.light.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tarea.tituloTarea,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.dark,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.folder_outlined,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  tarea.nombreProyecto.isNotEmpty
                      ? tarea.nombreProyecto
                      : 'Sin proyecto',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              EtiquetaPrioridad(prioridad: tarea.prioridadTarea),
              EtiquetaEstado(estado: _estado),
            ],
          ),
          const SizedBox(height: 18),
          Divider(color: AppColors.light.withValues(alpha: 0.5), height: 1),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildFecha(
                  'Creación',
                  AppFecha.mostrar(_fechaCreacion),
                  Icons.event_available_outlined,
                ),
              ),
              Expanded(
                child: _buildFecha(
                  'Fecha límite',
                  AppFecha.mostrar(tarea.fechaLimiteTarea),
                  Icons.event_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'DESCRIPCIÓN',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _descripcion,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.dark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFecha(String etiqueta, String valor, IconData icono) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(icono, size: 16, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              valor,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.dark,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --- Selector de estado ------------------------------------------------

  Widget _buildSelectorEstado() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'CAMBIAR ESTADO',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.light),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<Estado>(
              value: _estado,
              isExpanded: true,
              borderRadius: BorderRadius.circular(12),
              icon: const Icon(
                Icons.keyboard_arrow_down,
                color: AppColors.primary,
              ),
              items: Estado.values.map((estado) {
                return DropdownMenuItem<Estado>(
                  value: estado,
                  child: Row(
                    children: [
                      Container(
                        height: 10,
                        width: 10,
                        decoration: BoxDecoration(
                          color: estado.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        estado.etiqueta,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppColors.dark,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: _cambiarEstado,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _cambiarEstado(Estado? nuevo) async {
    if (nuevo == null || nuevo == _estado) return;

    // Al finalizar la tarea, todas sus subtareas deben estar completadas.
    if (nuevo == Estado.finalizada &&
        _subtareas.any((s) => !s.completadoSubtarea)) {
      _mostrarMensaje('Completa todas las subtareas antes de finalizar la tarea');
      return;
    }

    try {
      await ApiService.actualizarTarea(
        widget.tarea.idTarea,
        {'estadoTarea': nuevo.toJson()},
      );
      if (!mounted) return;
      setState(() => _estado = nuevo);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Estado actualizado a "${nuevo.etiqueta}"'),
            backgroundColor: AppColors.dark,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 1),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      _mostrarMensaje('Ha ocurrido un error inesperado. Inténtalo de nuevo');
    }
  }

  // --- Subtareas ---------------------------------------------------------

  Widget _buildSubtareas() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Subtareas ($_completadas/${_subtareas.length})',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.dark,
              ),
            ),
            const Spacer(),
            Material(
              color: AppColors.primary,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _mostrarDialogoAnadir,
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(Icons.add, color: Colors.white, size: 22),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_cargandoSubtareas)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                height: 28,
                width: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.primary,
                ),
              ),
            ),
          )
        else if (_subtareas.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Aún no hay subtareas. Pulsa "+" para añadir una.',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
          )
        else
          ..._subtareas.map(_buildSubtareaTile),
      ],
    );
  }

  /// Marca/desmarca una subtarea. Actualiza la UI de forma optimista y, si el
  /// backend falla, revierte el cambio visual.
  Future<void> _toggleSubtarea(Subtarea subtarea) async {
    final nuevoValor = !subtarea.completadoSubtarea;
    setState(() => subtarea.completadoSubtarea = nuevoValor);
    try {
      await ApiService.actualizarSubtarea(subtarea.idSubtarea, nuevoValor);
    } catch (_) {
      if (!mounted) return;
      setState(() => subtarea.completadoSubtarea = !nuevoValor);
      _mostrarMensaje('Ha ocurrido un error inesperado. Inténtalo de nuevo');
    }
  }

  Widget _buildSubtareaTile(Subtarea subtarea) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.light.withValues(alpha: 0.5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _toggleSubtarea(subtarea),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              Checkbox(
                value: subtarea.completadoSubtarea,
                activeColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                onChanged: (_) => _toggleSubtarea(subtarea),
              ),
              Expanded(
                child: Text(
                  subtarea.tituloSubtarea,
                  style: TextStyle(
                    fontSize: 14,
                    color: subtarea.completadoSubtarea
                        ? AppColors.textSecondary
                        : AppColors.dark,
                    decoration: subtarea.completadoSubtarea
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                    decorationColor: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _mostrarDialogoAnadir() async {
    final controller = TextEditingController();
    final texto = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Nueva subtarea',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.dark,
            ),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: (valor) =>
                Navigator.of(dialogContext).pop(valor.trim()),
            decoration: InputDecoration(
              hintText: 'Describe la subtarea',
              hintStyle: const TextStyle(color: AppColors.light),
              filled: true,
              fillColor: AppColors.background,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.light),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.primary, width: 2),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
              ),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Añadir'),
            ),
          ],
        );
      },
    );

    if (texto == null || texto.isEmpty) return;

    try {
      final creada = await ApiService.crearSubtarea(widget.tarea.idTarea, texto);
      if (!mounted) return;
      setState(() => _subtareas.add(Subtarea.fromJson(creada)));
    } catch (_) {
      if (!mounted) return;
      _mostrarMensaje('Ha ocurrido un error inesperado. Inténtalo de nuevo');
    }
  }
}
