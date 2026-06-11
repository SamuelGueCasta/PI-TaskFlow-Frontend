import 'package:flutter/material.dart';

import '../../models/tarea.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/tarjeta_tarea.dart';
import 'detalle_tarea_screen.dart';

/// Pantalla con la lista completa de tareas del usuario.
///
/// Carga las tareas desde el backend y permite filtrar por estado y por
/// prioridad. Al pulsar una tarea se muestra su detalle.
class MisTareasScreen extends StatefulWidget {
  const MisTareasScreen({super.key, this.recargar});

  /// Señal externa para recargar las tareas (p. ej. al volver a esta pestaña
  /// en el [IndexedStack]). Cada notificación dispara una recarga del backend.
  final Listenable? recargar;

  @override
  State<MisTareasScreen> createState() => _MisTareasScreenState();
}

class _MisTareasScreenState extends State<MisTareasScreen> {
  /// Filtro de estado activo. `null` representa "Todas".
  Estado? _filtroEstado;

  /// Filtro de prioridad activo. `null` representa "Todas".
  Prioridad? _filtroPrioridad;

  /// Tareas reales cargadas desde el backend.
  List<Tarea> _tareas = [];

  /// Carga inicial en curso.
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarTareas();
    widget.recargar?.addListener(_recargarEnSegundoPlano);
  }

  @override
  void dispose() {
    widget.recargar?.removeListener(_recargarEnSegundoPlano);
    super.dispose();
  }

  /// Recarga en segundo plano (sin spinner) al volver a esta pestaña.
  void _recargarEnSegundoPlano() => _cargarTareas(silencioso: true);

  /// Carga las tareas desde el backend.
  ///
  /// En modo [silencioso] se mantienen los datos actuales visibles y no se
  /// muestra el spinner (recarga en segundo plano al volver a la pestaña).
  Future<void> _cargarTareas({bool silencioso = false}) async {
    if (!silencioso) setState(() => _cargando = true);
    try {
      final tareas = await ApiService.getTareas();
      if (!mounted) return;
      setState(() {
        _tareas = tareas;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _cargando = false);
      _mostrarError('No se pudo conectar al servidor. Comprueba tu conexión');
    }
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

  /// Tareas que cumplen ambos filtros activos.
  List<Tarea> get _tareasFiltradas {
    return _tareas.where((t) {
      final coincideEstado =
          _filtroEstado == null || t.estadoTarea == _filtroEstado;
      final coincidePrioridad =
          _filtroPrioridad == null || t.prioridadTarea == _filtroPrioridad;
      return coincideEstado && coincidePrioridad;
    }).toList();
  }

  void _abrirTarea(Tarea tarea) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => DetalleTareaScreen(tarea: tarea)));
  }

  @override
  Widget build(BuildContext context) {
    final tareas = _tareasFiltradas;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        titleSpacing: 0,
        foregroundColor: AppColors.dark,
        title: const Text(
          'Mis Tareas',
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
            onPressed: _cargando ? null : _cargarTareas,
            icon: const Icon(Icons.refresh_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: _cargando
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : Column(
                children: [
                  _buildFiltros(),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: _cargarTareas,
                      child: tareas.isEmpty
                          ? LayoutBuilder(
                              builder: (context, constraints) =>
                                  SingleChildScrollView(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        minHeight: constraints.maxHeight,
                                      ),
                                      child: _buildVacio(),
                                    ),
                                  ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: tareas.length,
                              itemBuilder: (context, i) {
                                final tarea = tareas[i];
                                return TarjetaTarea(
                                  tarea: tarea,
                                  onTap: () => _abrirTarea(tarea),
                                );
                              },
                            ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildFiltros() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildEtiquetaFiltro('Estado'),
          const SizedBox(height: 8),
          _buildFilaChips(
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
          const SizedBox(height: 14),
          _buildEtiquetaFiltro('Prioridad'),
          const SizedBox(height: 8),
          _buildFilaChips(
            children: [
              _buildChip(
                label: 'Todas',
                seleccionado: _filtroPrioridad == null,
                onTap: () => setState(() => _filtroPrioridad = null),
              ),
              _buildChip(
                label: 'Alta',
                seleccionado: _filtroPrioridad == Prioridad.alta,
                onTap: () => setState(() => _filtroPrioridad = Prioridad.alta),
              ),
              _buildChip(
                label: 'Media',
                seleccionado: _filtroPrioridad == Prioridad.media,
                onTap: () => setState(() => _filtroPrioridad = Prioridad.media),
              ),
              _buildChip(
                label: 'Baja',
                seleccionado: _filtroPrioridad == Prioridad.baja,
                onTap: () => setState(() => _filtroPrioridad = Prioridad.baja),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEtiquetaFiltro(String texto) {
    return Text(
      texto.toUpperCase(),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.5,
        color: AppColors.textSecondary,
      ),
    );
  }

  /// Fila de chips con scroll horizontal para evitar desbordes.
  Widget _buildFilaChips({required List<Widget> children}) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: children),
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

  Widget _buildVacio() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.checklist_rtl_outlined,
            size: 56,
            color: AppColors.light.withValues(alpha: 0.9),
          ),
          const SizedBox(height: 12),
          const Text(
            'No hay tareas con estos filtros',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
