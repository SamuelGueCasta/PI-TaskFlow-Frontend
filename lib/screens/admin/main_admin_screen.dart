import 'package:flutter/material.dart';

import '../../utils/constants.dart';
import '../usuario/mi_cuenta_screen.dart';
import 'gestion_proyectos_screen.dart';
import 'gestion_tareas_screen.dart';
import 'gestion_usuarios_screen.dart';
import 'home_admin_screen.dart';

/// Contenedor principal del administrador.
///
/// Mantiene la barra de navegación inferior siempre visible y conmuta entre
/// las cinco pestañas con un [IndexedStack], que preserva el estado de cada
/// pantalla al cambiar de pestaña.
class MainAdminScreen extends StatefulWidget {
  const MainAdminScreen({super.key});

  @override
  State<MainAdminScreen> createState() => _MainAdminScreenState();
}

class _MainAdminScreenState extends State<MainAdminScreen> {
  int _indice = 0;

  // Señal de recarga por pestaña con datos: al activar una pestaña se notifica
  // a su pantalla para que recargue desde el backend conservando su estado.
  final ValueNotifier<int> _recargaInicio = ValueNotifier(0);
  final ValueNotifier<int> _recargaTareas = ValueNotifier(0);
  final ValueNotifier<int> _recargaProyectos = ValueNotifier(0);
  final ValueNotifier<int> _recargaUsuarios = ValueNotifier(0);

  late final List<Widget> _pantallas = [
    HomeAdminScreen(recargar: _recargaInicio),
    GestionTareasScreen(recargar: _recargaTareas),
    GestionProyectosScreen(recargar: _recargaProyectos),
    GestionUsuariosScreen(recargar: _recargaUsuarios),
    const MiCuentaScreen(esAdmin: true),
  ];

  @override
  void dispose() {
    _recargaInicio.dispose();
    _recargaTareas.dispose();
    _recargaProyectos.dispose();
    _recargaUsuarios.dispose();
    super.dispose();
  }

  /// Cambia la pestaña activa y dispara la recarga de la que pasa a verse.
  void _irAPestana(int indice) {
    setState(() => _indice = indice);
    if (indice == 0) {
      _recargaInicio.value++;
    } else if (indice == 1) {
      _recargaTareas.value++;
    } else if (indice == 2) {
      _recargaProyectos.value++;
    } else if (indice == 3) {
      _recargaUsuarios.value++;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _indice, children: _pantallas),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        backgroundColor: Colors.white,
        indicatorColor: AppColors.light.withValues(alpha: 0.4),
        onDestinationSelected: _irAPestana,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: AppColors.primary),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.task_outlined),
            selectedIcon: Icon(Icons.task, color: AppColors.primary),
            label: 'Tareas',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder, color: AppColors.primary),
            label: 'Proyectos',
          ),
          NavigationDestination(
            icon: Icon(Icons.group_outlined),
            selectedIcon: Icon(Icons.group, color: AppColors.primary),
            label: 'Usuarios',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: AppColors.primary),
            label: 'Mi Cuenta',
          ),
        ],
      ),
    );
  }
}
