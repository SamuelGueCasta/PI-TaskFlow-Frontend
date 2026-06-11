import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils/constants.dart';

/// Pantalla de gestión de proyectos del administrador.
///
/// Lista los proyectos reales del backend en tarjetas y permite crear, editar y
/// eliminar mediante diálogos. Cada proyecto es un `Map<String, dynamic>` con
/// idProyecto, nombreProyecto, descripcionProyecto, fecha_inicioProyecto,
/// fecha_finProyecto (ISO `yyyy-MM-dd` o null) y num_tareas.
class GestionProyectosScreen extends StatefulWidget {
  const GestionProyectosScreen({super.key, this.recargar});

  /// Señal externa para recargar los proyectos (p. ej. al volver a esta
  /// pestaña en el [IndexedStack]). Cada notificación dispara una recarga.
  final Listenable? recargar;

  @override
  State<GestionProyectosScreen> createState() => _GestionProyectosScreenState();
}

class _GestionProyectosScreenState extends State<GestionProyectosScreen>

{
  /// Proyectos reales cargados desde el backend.
  List<Map<String, dynamic>> _proyectos = [];

  /// Carga inicial de datos en curso.
  bool _cargando = true;

  /// Operación CRUD (crear/editar/eliminar) en curso.
  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    _cargarProyectos();
    widget.recargar?.addListener(_recargarEnSegundoPlano);
  }

  @override
  void dispose() {
    widget.recargar?.removeListener(_recargarEnSegundoPlano);
    super.dispose();
  }

  /// Recarga en segundo plano (sin spinner) al volver a esta pestaña.
  void _recargarEnSegundoPlano() => _cargarProyectos(silencioso: true);

  /// Carga los proyectos desde el backend.
  ///
  /// En modo [silencioso] se mantienen los datos actuales visibles y no se
  /// muestra el spinner (recarga en segundo plano al volver a la pestaña).
  Future<void> _cargarProyectos({bool silencioso = false}) async {
    if (!silencioso) setState(() => _cargando = true);
    try {
      final proyectos = await ApiService.getProyectos();
      if (!mounted) return;
      setState(() {
        _proyectos = proyectos;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _cargando = false);
      _mostrarError('No se pudo conectar al servidor. Comprueba tu conexión');
    }
  }

  // --- Helpers de presentación -------------------------------------------

  /// Formatea una fecha ISO del backend, mostrando un guion si está vacía.
  String _mostrarFecha(dynamic fechaIso) {
    final texto = AppFecha.mostrar(fechaIso?.toString());
    return texto.isEmpty ? '—' : texto;
  }

  int _numTareas(Map<String, dynamic> proyecto) =>
      (proyecto['num_tareas'] as int?) ?? 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        titleSpacing: 20,
        title: const Text(
          'Proyectos',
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
            onPressed: (_cargando || _procesando) ? null : _cargarProyectos,
            icon: const Icon(Icons.refresh_outlined),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              tooltip: 'Crear proyecto',
              onPressed: (_cargando || _procesando) ? null : _crearProyecto,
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
            else if (_proyectos.isEmpty)
              _buildVacio()
            else
              ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                itemCount: _proyectos.length,
                itemBuilder: (_, i) => _buildTarjetaProyecto(_proyectos[i]),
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

  // --- Lista -------------------------------------------------------------

  Widget _buildVacio() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.folder_outlined, size: 56, color: AppColors.light),
          SizedBox(height: 12),
          Text(
            'No hay proyectos todavía',
            style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildTarjetaProyecto(Map<String, dynamic> proyecto) {
    final nombre = (proyecto['nombreProyecto'] ?? '').toString();
    final descripcion = (proyecto['descripcionProyecto'] ?? '').toString();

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
                        nombre,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.dark,
                        ),
                      ),
                      if (descripcion.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          descripcion,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                _buildAccionIcono(
                  icono: Icons.edit_outlined,
                  color: AppColors.primary,
                  tooltip: 'Editar',
                  onPressed: () => _editarProyecto(proyecto),
                ),
                _buildAccionIcono(
                  icono: Icons.delete_outline,
                  color: AppColors.error,
                  tooltip: 'Eliminar',
                  onPressed: () => _eliminarProyecto(proyecto),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _buildInfoFecha(
                  icono: Icons.play_circle_outline,
                  texto: _mostrarFecha(proyecto['fecha_inicioProyecto']),
                ),
                _buildInfoFecha(
                  icono: Icons.flag_outlined,
                  texto: _mostrarFecha(proyecto['fecha_finProyecto']),
                ),
                _buildContadorTareas(_numTareas(proyecto)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoFecha({required IconData icono, required String texto}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 15, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(
          texto,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildContadorTareas(int numTareas) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.task_alt, size: 14, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(
            '$numTareas ${numTareas == 1 ? 'tarea' : 'tareas'}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ],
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

  Future<void> _crearProyecto() async {
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _ProyectoFormDialog(),
    );
    if (body == null) return;

    setState(() => _procesando = true);
    try {
      await ApiService.crearProyecto(body);
      if (!mounted) return;
      setState(() => _procesando = false);
      _mostrarExito('Proyecto creado correctamente');
      await _cargarProyectos();
    } catch (_) {
      if (!mounted) return;
      setState(() => _procesando = false);
      _mostrarError('Ha ocurrido un error inesperado. Inténtalo de nuevo');
    }
  }

  Future<void> _editarProyecto(Map<String, dynamic> proyecto) async {
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _ProyectoFormDialog(proyecto: proyecto),
    );
    if (body == null) return;

    final idProyecto = proyecto['idProyecto'] as int;
    setState(() => _procesando = true);
    try {
      await ApiService.actualizarProyecto(idProyecto, body);
      if (!mounted) return;
      setState(() => _procesando = false);
      _mostrarExito('Proyecto actualizado correctamente');
      await _cargarProyectos();
    } catch (_) {
      if (!mounted) return;
      setState(() => _procesando = false);
      _mostrarError('Ha ocurrido un error inesperado. Inténtalo de nuevo');
    }
  }

  Future<void> _eliminarProyecto(Map<String, dynamic> proyecto) async {
    final idProyecto = proyecto['idProyecto'] as int;
    final nombre = (proyecto['nombreProyecto'] ?? '').toString();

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
          '¿Eliminar el proyecto $nombre? '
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
      await ApiService.eliminarProyecto(idProyecto);
      if (!mounted) return;
      setState(() => _procesando = false);
      _mostrarExito('Proyecto eliminado correctamente');
      await _cargarProyectos();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _procesando = false);
      _mostrarError(
        e.statusCode == 400
            ? 'El proyecto tiene tareas activas. Finalízalas antes de eliminar'
            : 'Ha ocurrido un error inesperado. Inténtalo de nuevo',
      );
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

/// Diálogo reutilizable para crear o editar un proyecto.
///
/// - Modo **crear**: se construye sin [proyecto].
/// - Modo **editar**: se construye con [proyecto] (mapa del backend) y prellena
///   todos los campos.
///
/// Devuelve un `Map<String, dynamic>` con nombreProyecto, descripcionProyecto,
/// fecha_inicioProyecto (ISO `yyyy-MM-dd` o null) y fecha_finProyecto (ISO o
/// null) mediante [Navigator.pop], o `null` si se cancela. La fecha de fin no
/// puede ser anterior a la de inicio.
class _ProyectoFormDialog extends StatefulWidget {
  const _ProyectoFormDialog({this.proyecto});

  /// Proyecto a editar (mapa del backend). Si es nulo, está en modo creación.
  final Map<String, dynamic>? proyecto;

  @override
  State<_ProyectoFormDialog> createState() => _ProyectoFormDialogState();
}

class _ProyectoFormDialogState extends State<_ProyectoFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nombreController;
  late final TextEditingController _descripcionController;

  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  String? _errorFechas;

  bool get _esEdicion => widget.proyecto != null;

  @override
  void initState() {
    super.initState();
    final p = widget.proyecto;
    _nombreController = TextEditingController(
      text: (p?['nombreProyecto'] ?? '').toString(),
    );
    _descripcionController = TextEditingController(
      text: (p?['descripcionProyecto'] ?? '').toString(),
    );
    _fechaInicio = _parsearFecha(p?['fecha_inicioProyecto']);
    _fechaFin = _parsearFecha(p?['fecha_finProyecto']);
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  /// Convierte un valor ISO del backend en [DateTime], o `null` si no aplica.
  DateTime? _parsearFecha(dynamic valor) {
    if (valor == null) return null;
    return DateTime.tryParse(valor.toString());
  }

  /// Formatea un [DateTime] como `yyyy-MM-dd` para el backend.
  String _fechaIso(DateTime fecha) {
    final mes = fecha.month.toString().padLeft(2, '0');
    final dia = fecha.day.toString().padLeft(2, '0');
    return '${fecha.year}-$mes-$dia';
  }

  /// Texto de una fecha para mostrar en el selector (`dd/MM/yyyy`).
  String _formatearFecha(DateTime fecha) => AppFecha.formatear(fecha);

  Future<void> _seleccionarFecha({required bool esInicio}) async {
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);

    // La fecha de inicio (al crear o editar) no puede ser anterior a hoy.
    final primeraFecha = esInicio ? hoy : DateTime(2020);

    var inicial = esInicio
        ? (_fechaInicio ?? hoy)
        : (_fechaFin ?? _fechaInicio ?? hoy);
    // Garantiza que la fecha inicial nunca sea anterior al mínimo permitido.
    if (inicial.isBefore(primeraFecha)) inicial = primeraFecha;

    final seleccionada = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: primeraFecha,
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
      if (esInicio) {
        _fechaInicio = seleccionada;
      } else {
        _fechaFin = seleccionada;
      }
      _errorFechas = null;
    });
  }

  void _guardar() {
    final formularioValido = _formKey.currentState!.validate();

    // Validación de coherencia de fechas (ambas opcionales).
    if (_fechaInicio != null &&
        _fechaFin != null &&
        _fechaFin!.isBefore(_fechaInicio!)) {
      setState(
        () => _errorFechas =
            'La fecha de fin no puede ser anterior a la fecha de inicio',
      );
      return;
    }

    if (!formularioValido) return;

    final descripcion = _descripcionController.text.trim();
    final body = <String, dynamic>{
      'nombreProyecto': _nombreController.text.trim(),
      // El backend rechaza strings vacíos: enviar null si no hay descripción.
      'descripcionProyecto': descripcion.isEmpty ? null : descripcion,
      'fecha_inicioProyecto': _fechaInicio == null
          ? null
          : _fechaIso(_fechaInicio!),
      'fecha_finProyecto': _fechaFin == null ? null : _fechaIso(_fechaFin!),
    };
    Navigator.of(context).pop(body);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        _esEdicion ? 'Editar proyecto' : 'Nuevo proyecto',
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
                controller: _nombreController,
                textCapitalization: TextCapitalization.sentences,
                decoration: _decoracion(
                  label: 'Nombre',
                  icono: Icons.folder_outlined,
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
              _buildSelectorFecha(
                etiqueta: 'Fecha de inicio (opcional)',
                fecha: _fechaInicio,
                icono: Icons.play_circle_outline,
                onTap: () => _seleccionarFecha(esInicio: true),
                onBorrar: _fechaInicio == null
                    ? null
                    : () => setState(() {
                        _fechaInicio = null;
                        _errorFechas = null;
                      }),
              ),
              const SizedBox(height: 14),
              _buildSelectorFecha(
                etiqueta: 'Fecha de fin (opcional)',
                fecha: _fechaFin,
                icono: Icons.flag_outlined,
                onTap: () => _seleccionarFecha(esInicio: false),
                onBorrar: _fechaFin == null
                    ? null
                    : () => setState(() {
                        _fechaFin = null;
                        _errorFechas = null;
                      }),
              ),
              if (_errorFechas != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 16,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _errorFechas!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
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

  Widget _buildSelectorFecha({
    required String etiqueta,
    required DateTime? fecha,
    required IconData icono,
    required VoidCallback onTap,
    VoidCallback? onBorrar,
  }) {
    final tieneFecha = fecha != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: _decoracion(label: etiqueta, icono: icono).copyWith(
          suffixIcon: tieneFecha
              ? IconButton(
                  icon: const Icon(
                    Icons.clear,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  tooltip: 'Quitar fecha',
                  onPressed: onBorrar,
                )
              : const Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
        ),
        child: Text(
          tieneFecha ? _formatearFecha(fecha) : 'Sin definir',
          style: TextStyle(
            fontSize: 15,
            color: tieneFecha ? AppColors.dark : AppColors.light,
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
