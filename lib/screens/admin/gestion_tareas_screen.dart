import 'package:flutter/material.dart';

import '../../models/tarea.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/etiqueta_estado.dart';
import '../../widgets/etiqueta_prioridad.dart';

/// Pantalla de gestión de tareas del administrador.
///
/// Lista las tareas reales del backend en tarjetas con filtros por estado y
/// permite crear, editar y eliminar mediante diálogos. Los proyectos y
/// usuarios para los selectores también se cargan desde la API.
class GestionTareasScreen extends StatefulWidget {
  const GestionTareasScreen({super.key, this.recargar});

  /// Señal externa para recargar los datos (p. ej. al volver a esta pestaña
  /// en el [IndexedStack]). Cada notificación dispara una recarga del backend.
  final Listenable? recargar;

  @override
  State<GestionTareasScreen> createState() => _GestionTareasScreenState();
}

class _GestionTareasScreenState extends State<GestionTareasScreen> {
  /// Filtro de estado activo. `null` representa "Todas".
  Estado? _filtroEstado;

  /// Tareas reales cargadas desde el backend.
  List<Tarea> _tareas = [];

  /// Proyectos disponibles (cada mapa incluye idProyecto y nombreProyecto).
  List<Map<String, dynamic>> _proyectos = [];

  /// Usuarios disponibles (idUsuario, nombreUsuario, apellidosUsuario).
  List<Map<String, dynamic>> _usuarios = [];

  /// Carga inicial de datos en curso.
  bool _cargando = true;

  /// Operación CRUD (crear/editar/eliminar) en curso.
  bool _procesando = false;

  /// Indica si ya se realizó la primera carga de datos, para evitar recargar
  /// en cada rebuild desde [didChangeDependencies].
  bool _iniciado = false;

  @override
  void initState() {
    super.initState();
    widget.recargar?.addListener(_recargarEnSegundoPlano);
  }

  @override
  void dispose() {
    widget.recargar?.removeListener(_recargarEnSegundoPlano);
    super.dispose();
  }

  /// Recarga en segundo plano (sin spinner) al volver a esta pestaña.
  void _recargarEnSegundoPlano() => _cargarDatos(silencioso: true);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Carga los datos solo cuando la pantalla vuelve a estar visible, no en
    // cada rebuild.
    if (!_iniciado) {
      _iniciado = true;
      _cargarDatos();
    }
  }

  /// Carga tareas, proyectos y usuarios desde la API.
  ///
  /// En modo [silencioso] se mantienen los datos actuales visibles y no se
  /// muestra el spinner (recarga en segundo plano al volver a la pestaña).
  Future<void> _cargarDatos({bool silencioso = false}) async {
    if (!silencioso) setState(() => _cargando = true);
    try {
      final tareas = await ApiService.getTareas();
      final proyectos = await ApiService.getProyectos();
      final usuarios = await ApiService.getUsuarios();

      if (!mounted) return;
      setState(() {
        _tareas = tareas;
        _proyectos = proyectos;
        _usuarios = usuarios;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _cargando = false);
      _mostrarError('No se pudo conectar al servidor. Comprueba tu conexión');
    }
  }

  /// Tareas que cumplen el filtro de estado activo.
  List<Tarea> get _tareasFiltradas {
    if (_filtroEstado == null) return _tareas;
    return _tareas.where((t) => t.estadoTarea == _filtroEstado).toList();
  }

  /// Devuelve el nombre completo de un usuario por su id, o '?' si no existe.
  String _nombreUsuario(int idUsuario) {
    final usuario = _usuarios.firstWhere(
      (u) => u['idUsuario'] == idUsuario,
      orElse: () => const <String, dynamic>{},
    );
    if (usuario.isEmpty) return '?';
    final nombre = (usuario['nombreUsuario'] ?? '').toString();
    final apellidos = (usuario['apellidosUsuario'] ?? '').toString();
    final completo = '$nombre $apellidos'.trim();
    return completo.isEmpty ? '?' : completo;
  }

  @override
  Widget build(BuildContext context) {
    final tareas = _tareasFiltradas;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        titleSpacing: 20,
        title: const Text(
          'Tareas',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.dark,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refrescar',
            color: AppColors.primary,
            onPressed: (_cargando || _procesando) ? null : _cargarDatos,
            icon: const Icon(Icons.refresh_outlined),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              tooltip: 'Crear tarea',
              onPressed: (_cargando || _procesando) ? null : _crearTarea,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.add),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            if (_cargando)
              const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            else
              Column(
                children: [
                  _buildFiltros(),
                  Expanded(
                    child: tareas.isEmpty
                        ? _buildVacio()
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                            itemCount: tareas.length,
                            itemBuilder: (_, i) =>
                                _buildTarjetaTarea(tareas[i]),
                          ),
                  ),
                ],
              ),
            if (_procesando)
              const Positioned.fill(
                child: ColoredBox(
                  color: Color(0x33000000),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // --- Filtros -----------------------------------------------------------

  Widget _buildFiltros() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildChip(
              label: 'Todas',
              seleccionado: _filtroEstado == null,
              onTap: () => setState(() => _filtroEstado = null),
            ),
            _buildChip(
              label: 'Pendiente',
              seleccionado: _filtroEstado == Estado.pendiente,
              onTap: () => setState(() => _filtroEstado = Estado.pendiente),
            ),
            _buildChip(
              label: 'En proceso',
              seleccionado: _filtroEstado == Estado.enProceso,
              onTap: () => setState(() => _filtroEstado = Estado.enProceso),
            ),
            _buildChip(
              label: 'Finalizada',
              seleccionado: _filtroEstado == Estado.finalizada,
              onTap: () => setState(() => _filtroEstado = Estado.finalizada),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChip({
    required String label,
    required bool seleccionado,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: seleccionado ? AppColors.primary : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: seleccionado
                  ? AppColors.primary
                  : AppColors.light.withValues(alpha: 0.5),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: seleccionado ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  // --- Lista -------------------------------------------------------------

  Widget _buildVacio() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.task_outlined, size: 56, color: AppColors.light),
          SizedBox(height: 12),
          Text(
            'No hay tareas con este filtro',
            style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildTarjetaTarea(Tarea tarea) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.light.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tarea.tituloTarea,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.dark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.folder_outlined,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              tarea.nombreProyecto,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                _buildAccionIcono(
                  icono: Icons.edit_outlined,
                  color: AppColors.primary,
                  tooltip: 'Editar',
                  onPressed: () => _editarTarea(tarea),
                ),
                _buildAccionIcono(
                  icono: Icons.delete_outline,
                  color: AppColors.error,
                  tooltip: 'Eliminar',
                  onPressed: () => _eliminarTarea(tarea),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                EtiquetaPrioridad(prioridad: tarea.prioridadTarea),
                EtiquetaEstado(estado: tarea.estadoTarea),
                if (tarea.fechaLimiteTarea != null)
                  _buildInfoFecha(tarea.fechaLimiteTarea!),
              ],
            ),
            if (tarea.usuariosAsignados.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildAvatares(tarea.usuariosAsignados),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoFecha(String fechaIso) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.event_outlined,
          size: 14,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: 4),
        Text(
          AppFecha.mostrar(fechaIso),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildAvatares(List<int> asignados) {
    // Limita a 4 avatares visibles; el resto se resume en "+N".
    const maxVisibles = 4;
    final visibles = asignados.take(maxVisibles).toList();
    final restantes = asignados.length - visibles.length;

    return Row(
      children: [
        ...visibles.map(
          (idUsuario) => Padding(
            padding: const EdgeInsets.only(right: 6),
            child: _buildAvatar(idUsuario),
          ),
        ),
        if (restantes > 0)
          Container(
            height: 26,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.light.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(
              '+$restantes',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.dark,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAvatar(int idUsuario) {
    final nombre = _nombreUsuario(idUsuario);
    final inicial = nombre.trim().isNotEmpty
        ? nombre.trim()[0].toUpperCase()
        : '?';
    return Tooltip(
      message: nombre,
      child: CircleAvatar(
        radius: 13,
        backgroundColor: AppColors.primary,
        child: Text(
          inicial,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildAccionIcono({
    required IconData icono,
    required Color color,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      icon: Icon(icono, size: 20),
      color: color,
      tooltip: tooltip,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
    );
  }

  // --- Acciones CRUD -----------------------------------------------------

  Future<void> _crearTarea() async {
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) =>
          _TareaFormDialog(proyectos: _proyectos, usuarios: _usuarios),
    );
    if (body == null) return;

    setState(() => _procesando = true);
    try {
      await ApiService.crearTarea(body);
      if (!mounted) return;
      setState(() => _procesando = false);
      _mostrarExito('Tarea creada correctamente');
      await _cargarDatos();
    } catch (_) {
      if (!mounted) return;
      setState(() => _procesando = false);
      _mostrarError('Ha ocurrido un error inesperado. Inténtalo de nuevo');
    }
  }

  Future<void> _editarTarea(Tarea tarea) async {
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _TareaFormDialog(
        tarea: tarea,
        proyectos: _proyectos,
        usuarios: _usuarios,
      ),
    );
    if (body == null) return;

    setState(() => _procesando = true);
    try {
      await ApiService.actualizarTarea(tarea.idTarea, body);
      if (!mounted) return;
      setState(() => _procesando = false);
      _mostrarExito('Tarea actualizada correctamente');
      await _cargarDatos();
    } catch (_) {
      if (!mounted) return;
      setState(() => _procesando = false);
      _mostrarError('Ha ocurrido un error inesperado. Inténtalo de nuevo');
    }
  }

  Future<void> _eliminarTarea(Tarea tarea) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Confirmar eliminación',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.dark,
          ),
        ),
        content: Text(
          '¿Eliminar la tarea ${tarea.tituloTarea}? '
          'Esta acción no se puede deshacer.',
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
            ),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    setState(() => _procesando = true);
    try {
      await ApiService.eliminarTarea(tarea.idTarea);
      if (!mounted) return;
      setState(() => _procesando = false);
      _mostrarExito('Tarea eliminada correctamente');
      await _cargarDatos();
    } catch (_) {
      if (!mounted) return;
      setState(() => _procesando = false);
      _mostrarError('Ha ocurrido un error inesperado. Inténtalo de nuevo');
    }
  }

  // --- Mensajes ----------------------------------------------------------

  void _mostrarExito(String mensaje) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(mensaje),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
  }

  void _mostrarError(String mensaje) {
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
}

/// Diálogo reutilizable para crear o editar una tarea.
///
/// - Modo **crear**: se construye sin [tarea].
/// - Modo **editar**: se construye con [tarea] y prellena todos los campos.
///
/// Devuelve un `Map<String, dynamic>` con los campos que espera el backend
/// (tituloTarea, descripcionTarea, prioridadTarea, fecha_limiteTarea,
/// idProyectoFK, usuarios_asignados) mediante [Navigator.pop], o `null` si se
/// cancela. La fecha límite no puede ser anterior a hoy.
class _TareaFormDialog extends StatefulWidget {
  const _TareaFormDialog({
    this.tarea,
    required this.proyectos,
    required this.usuarios,
  });

  /// Tarea a editar. Si es nula, el diálogo está en modo creación.
  final Tarea? tarea;

  /// Proyectos disponibles (cada mapa incluye idProyecto y nombreProyecto).
  final List<Map<String, dynamic>> proyectos;

  /// Usuarios disponibles (idUsuario, nombreUsuario, apellidosUsuario).
  final List<Map<String, dynamic>> usuarios;

  @override
  State<_TareaFormDialog> createState() => _TareaFormDialogState();
}

class _TareaFormDialogState extends State<_TareaFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _tituloController;
  late final TextEditingController _descripcionController;

  late Prioridad _prioridad;

  /// Estado seleccionado. Solo se usa en modo edición; en modo creación la
  /// tarea siempre nace como pendiente y el selector no se muestra.
  Estado? _estado;

  int? _proyectoId;
  DateTime? _fechaLimite;
  late List<int> _asignados;

  String? _errorFecha;

  bool get _esEdicion => widget.tarea != null;

  @override
  void initState() {
    super.initState();
    final t = widget.tarea;
    _tituloController = TextEditingController(text: t?.tituloTarea ?? '');
    _descripcionController = TextEditingController(
      text: t?.descripcionTarea ?? '',
    );
    _prioridad = t?.prioridadTarea ?? Prioridad.media;
    _estado = t?.estadoTarea;
    _proyectoId = t?.idProyectoFK;
    _fechaLimite = (t?.fechaLimiteTarea != null)
        ? DateTime.tryParse(t!.fechaLimiteTarea!)
        : null;
    _asignados = List<int>.from(t?.usuariosAsignados ?? const <int>[]);
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  /// Nombre completo de un usuario por su id (para el resumen de asignados).
  String _nombreUsuario(int idUsuario) {
    final usuario = widget.usuarios.firstWhere(
      (u) => u['idUsuario'] == idUsuario,
      orElse: () => const <String, dynamic>{},
    );
    if (usuario.isEmpty) return 'Usuario $idUsuario';
    final nombre = (usuario['nombreUsuario'] ?? '').toString();
    final apellidos = (usuario['apellidosUsuario'] ?? '').toString();
    final completo = '$nombre $apellidos'.trim();
    return completo.isEmpty ? 'Usuario $idUsuario' : completo;
  }

  /// Formatea un [DateTime] como `yyyy-MM-dd` para el backend.
  String _fechaIso(DateTime fecha) {
    final mes = fecha.month.toString().padLeft(2, '0');
    final dia = fecha.day.toString().padLeft(2, '0');
    return '${fecha.year}-$mes-$dia';
  }

  /// Fecha de fin del proyecto seleccionado, o `null` si no hay proyecto
  /// elegido o el proyecto no tiene fecha de fin definida.
  DateTime? _fechaFinProyectoSeleccionado() {
    if (_proyectoId == null) return null;
    final proyecto = widget.proyectos.firstWhere(
      (p) => p['idProyecto'] == _proyectoId,
      orElse: () => const <String, dynamic>{},
    );
    final fin = proyecto['fecha_finProyecto'];
    if (fin == null) return null;
    return DateTime.tryParse(fin.toString());
  }

  Future<void> _seleccionarFecha() async {
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);

    var inicial = _fechaLimite ?? hoy;
    if (inicial.isBefore(hoy)) inicial = hoy;

    final seleccionada = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: hoy,
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.primary),
          ),
          child: child!,
        );
      },
    );
    if (seleccionada == null) return;
    setState(() {
      _fechaLimite = seleccionada;
      _errorFecha = null;

      // La fecha límite no puede superar la fecha de fin del proyecto.
      final finProyecto = _fechaFinProyectoSeleccionado();
      if (finProyecto != null && seleccionada.isAfter(finProyecto)) {
        _errorFecha =
            'La fecha límite no puede superar la fecha de fin del proyecto';
      }
    });
  }

  Future<void> _seleccionarAsignados() async {
    final seleccion = await showDialog<List<int>>(
      context: context,
      builder: (_) => _AsignadosDialog(
        usuarios: widget.usuarios,
        seleccionInicial: _asignados,
      ),
    );
    if (seleccion == null) return;
    setState(() => _asignados = seleccion);
  }

  Future<void> _guardar() async {
    final formularioValido = _formKey.currentState!.validate();

    // La fecha límite es obligatoria y debe ser >= hoy.
    if (_fechaLimite == null) {
      setState(() => _errorFecha = 'La fecha límite es obligatoria');
      return;
    }
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    if (_fechaLimite!.isBefore(hoy)) {
      setState(
        () => _errorFecha = 'La fecha límite no puede ser anterior a hoy',
      );
      return;
    }

    // El proyecto puede haber cambiado tras seleccionar la fecha: revalida que
    // la fecha límite no supere la fecha de fin del proyecto seleccionado.
    final finProyecto = _fechaFinProyectoSeleccionado();
    if (finProyecto != null && _fechaLimite!.isAfter(finProyecto)) {
      setState(
        () => _errorFecha =
            'La fecha límite no puede superar la fecha de fin del proyecto',
      );
      return;
    }

    if (!formularioValido) return;

    // Al finalizar una tarea, todas sus subtareas deben estar completadas.
    if (_esEdicion && _estado == Estado.finalizada) {
      try {
        final subtareas = await ApiService.getSubtareas(widget.tarea!.idTarea);
        final hayPendientes = subtareas.any(
          (s) => s['completadoSubtarea'] == false,
        );
        if (hayPendientes) {
          if (!mounted) return;
          _mostrarError(
            'Completa todas las subtareas antes de finalizar la tarea',
          );
          return;
        }
      } catch (_) {
        if (!mounted) return;
        _mostrarError('No se pudo conectar al servidor. Comprueba tu conexión');
        return;
      }
    }

    final descripcion = _descripcionController.text.trim();
    final body = <String, dynamic>{
      'tituloTarea': _tituloController.text.trim(),
      // El backend rechaza strings vacíos: enviar null si no hay descripción.
      'descripcionTarea': descripcion.isEmpty ? null : descripcion,
      'prioridadTarea': _prioridad.name,
      'fecha_limiteTarea': _fechaIso(_fechaLimite!),
      'idProyectoFK': _proyectoId,
      'usuarios_asignados': List<int>.from(_asignados),
      if (_esEdicion && _estado != null) 'estadoTarea': _estado!.toJson(),
    };
    if (!mounted) return;
    Navigator.of(context).pop(body);
  }

  /// Muestra un SnackBar de error desde el diálogo.
  void _mostrarError(String mensaje) {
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

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        _esEdicion ? 'Editar tarea' : 'Nueva tarea',
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.dark,
        ),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _tituloController,
                textCapitalization: TextCapitalization.sentences,
                decoration: _decoracion(
                  label: 'Título',
                  icono: Icons.title_outlined,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Este campo es obligatorio';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descripcionController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                minLines: 1,
                decoration: _decoracion(
                  label: 'Descripción (opcional)',
                  icono: Icons.notes_outlined,
                ),
              ),
              const SizedBox(height: 14),
              _buildDropdownPrioridad(),
              if (_esEdicion) ...[
                const SizedBox(height: 14),
                _buildDropdownEstado(),
              ],
              const SizedBox(height: 14),
              _buildDropdownProyecto(),
              const SizedBox(height: 14),
              _buildSelectorFecha(),
              if (_errorFecha != null) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Text(
                      _errorFecha!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              _buildSelectorAsignados(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _guardar,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(_esEdicion ? 'Guardar' : 'Crear'),
        ),
      ],
    );
  }

  Widget _buildDropdownPrioridad() {
    return DropdownButtonFormField<Prioridad>(
      initialValue: _prioridad,
      decoration: _decoracion(label: 'Prioridad', icono: Icons.flag_outlined),
      items: Prioridad.values
          .map(
            (p) => DropdownMenuItem(
              value: p,
              child: Row(
                children: [
                  Container(
                    height: 10,
                    width: 10,
                    decoration: BoxDecoration(
                      color: p.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(p.etiqueta),
                ],
              ),
            ),
          )
          .toList(),
      onChanged: (valor) => setState(() => _prioridad = valor ?? _prioridad),
    );
  }

  Widget _buildDropdownEstado() {
    return DropdownButtonFormField<Estado>(
      initialValue: _estado,
      decoration: _decoracion(
        label: 'Estado',
        icono: Icons.flag_circle_outlined,
      ),
      items: Estado.values
          .map(
            (e) => DropdownMenuItem(
              value: e,
              child: Row(
                children: [
                  Container(
                    height: 10,
                    width: 10,
                    decoration: BoxDecoration(
                      color: e.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(e.etiqueta),
                ],
              ),
            ),
          )
          .toList(),
      onChanged: (valor) => setState(() => _estado = valor ?? _estado),
    );
  }

  Widget _buildDropdownProyecto() {
    return DropdownButtonFormField<int>(
      initialValue: _proyectoId,
      isExpanded: true,
      decoration: _decoracion(label: 'Proyecto', icono: Icons.folder_outlined),
      items: widget.proyectos.map((proyecto) {
        final id = proyecto['idProyecto'] as int;
        final nombre = (proyecto['nombreProyecto'] ?? '').toString();
        return DropdownMenuItem(
          value: id,
          child: Text(nombre, overflow: TextOverflow.ellipsis),
        );
      }).toList(),
      onChanged: (valor) => setState(() => _proyectoId = valor),
      validator: (value) {
        if (value == null) {
          return 'Selecciona un proyecto';
        }
        return null;
      },
    );
  }

  Widget _buildSelectorFecha() {
    final tieneFecha = _fechaLimite != null;
    return InkWell(
      onTap: _seleccionarFecha,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration:
            _decoracion(
              label: 'Fecha límite',
              icono: Icons.event_outlined,
            ).copyWith(
              suffixIcon: const Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ),
        child: Text(
          tieneFecha ? AppFecha.formatear(_fechaLimite!) : 'Sin definir',
          style: TextStyle(
            fontSize: 15,
            color: tieneFecha ? AppColors.dark : AppColors.light,
          ),
        ),
      ),
    );
  }

  Widget _buildSelectorAsignados() {
    final resumen = _asignados.isEmpty
        ? 'Sin asignados'
        : _asignados.map(_nombreUsuario).join(', ');

    return InkWell(
      onTap: _seleccionarAsignados,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration:
            _decoracion(
              label: 'Asignados (opcional)',
              icono: Icons.group_outlined,
            ).copyWith(
              suffixIcon: const Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
              ),
            ),
        child: Text(
          resumen,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            color: _asignados.isEmpty ? AppColors.light : AppColors.dark,
          ),
        ),
      ),
    );
  }

  // --- Decoración común --------------------------------------------------

  InputDecoration _decoracion({
    required String label,
    required IconData icono,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icono, color: AppColors.textSecondary, size: 20),
      filled: true,
      fillColor: AppColors.background,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.light),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}

/// Diálogo de multiselección de usuarios.
///
/// Recibe la lista [usuarios] (cada mapa con idUsuario, nombreUsuario y
/// apellidosUsuario) y la [seleccionInicial] de ids. Al confirmar devuelve la
/// nueva selección como `List<int>` de idUsuario.
class _AsignadosDialog extends StatefulWidget {
  const _AsignadosDialog({
    required this.usuarios,
    required this.seleccionInicial,
  });

  final List<Map<String, dynamic>> usuarios;
  final List<int> seleccionInicial;

  @override
  State<_AsignadosDialog> createState() => _AsignadosDialogState();
}

class _AsignadosDialogState extends State<_AsignadosDialog> {
  late final Set<int> _seleccion;

  @override
  void initState() {
    super.initState();
    _seleccion = widget.seleccionInicial.toSet();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        'Asignar usuarios',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.dark,
        ),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: widget.usuarios.length,
          itemBuilder: (_, i) {
            final usuario = widget.usuarios[i];
            final id = usuario['idUsuario'] as int;
            final nombre =
                '${usuario['nombreUsuario'] ?? ''} ${usuario['apellidosUsuario'] ?? ''}'
                    .trim();
            final marcado = _seleccion.contains(id);
            return CheckboxListTile(
              value: marcado,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppColors.primary,
              title: Text(
                nombre.isEmpty ? 'Usuario $id' : nombre,
                style: const TextStyle(fontSize: 14, color: AppColors.dark),
              ),
              onChanged: (valor) {
                setState(() {
                  if (valor == true) {
                    _seleccion.add(id);
                  } else {
                    _seleccion.remove(id);
                  }
                });
              },
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(_seleccion.toList()),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text('Aceptar'),
        ),
      ],
    );
  }
}
