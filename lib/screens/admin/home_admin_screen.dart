import 'package:flutter/material.dart';

import '../../models/tarea.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/tarjeta_resumen.dart';
import '../../widgets/tarjeta_tarea.dart';
import '../usuario/detalle_tarea_screen.dart';

/// Pantalla de inicio del administrador.
///
/// Mismo diseño que la home del usuario, con las tareas reales del backend.
/// La barra de navegación inferior la gestiona [MainAdminScreen]. Al pulsar
/// una tarea urgente se abre su detalle con [DetalleTareaScreen] en modo admin.
class HomeAdminScreen extends StatefulWidget {
  const HomeAdminScreen({super.key, this.recargar});

  /// Señal externa para recargar las tareas (p. ej. al volver a esta pestaña
  /// en el [IndexedStack]). Cada notificación dispara una recarga del backend.
  final Listenable? recargar;

  @override
  State<HomeAdminScreen> createState() => _HomeAdminScreenState();
}

class _HomeAdminScreenState extends State<HomeAdminScreen> {
  /// Tareas reales cargadas desde la API.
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

  int get _pendientes =>
      _tareas.where((t) => t.estadoTarea == Estado.pendiente).length;
  int get _enProceso =>
      _tareas.where((t) => t.estadoTarea == Estado.enProceso).length;
  int get _finalizadas =>
      _tareas.where((t) => t.estadoTarea == Estado.finalizada).length;

  /// Las 4 tareas de prioridad alta no finalizadas más próximas a vencer.
  List<Tarea> get _tareasUrgentes {
    final urgentes =
        _tareas
            .where(
              (t) =>
                  t.prioridadTarea == Prioridad.alta &&
                  t.estadoTarea != Estado.finalizada,
            )
            .toList()
          ..sort(_porFechaLimite);
    return urgentes.take(4).toList();
  }

  /// Ordena por fecha límite ascendente (la más próxima primero). Las tareas
  /// sin fecha límite se colocan al final.
  int _porFechaLimite(Tarea a, Tarea b) {
    final fa = a.fechaLimiteTarea;
    final fb = b.fechaLimiteTarea;
    if (fa == null && fb == null) return 0;
    if (fa == null) return 1;
    if (fb == null) return -1;
    return fa.compareTo(fb);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: _cargando
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _cargarTareas,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: [
                    _buildResumen(),
                    const SizedBox(height: 28),
                    const Text(
                      'Tareas más urgentes',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ..._tareasUrgentes.map(
                      (t) => TarjetaTarea(
                        tarea: t,
                        onTap: () => _abrirDetalle(context, t),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  void _abrirDetalle(BuildContext context, Tarea tarea) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetalleTareaScreen(tarea: tarea, esAdmin: true),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final nombre = ApiService.nombreUsuario ?? '';
    final inicial = nombre.trim().isNotEmpty
        ? nombre.trim()[0].toUpperCase()
        : '?';
    return AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      titleSpacing: 20,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hola,',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          Text(
            nombre,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.dark,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Refrescar',
          color: AppColors.primary,
          onPressed: _cargando ? null : _cargarTareas,
          icon: const Icon(Icons.refresh_outlined),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 20),
          child: ValueListenableBuilder<String?>(
            valueListenable: ApiService.fotoNotifier,
            builder: (context, foto, _) {
              final fotoUrl = ApiService.adaptarUrlFoto(foto);
              return CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primary,
                backgroundImage:
                    fotoUrl != null ? NetworkImage(fotoUrl) : null,
                child: fotoUrl == null
                    ? Text(
                        inicial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      )
                    : null,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildResumen() {
    return Row(
      children: [
        Expanded(
          child: TarjetaResumen(
            cantidad: _pendientes,
            etiqueta: 'Pendientes',
            icono: Icons.pending_actions_outlined,
            color: AppColors.warning,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TarjetaResumen(
            cantidad: _enProceso,
            etiqueta: 'En proceso',
            icono: Icons.autorenew_outlined,
            color: AppColors.medium,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TarjetaResumen(
            cantidad: _finalizadas,
            etiqueta: 'Finalizadas',
            icono: Icons.check_circle_outline,
            color: AppColors.success,
          ),
        ),
      ],
    );
  }
}
