import 'package:flutter/material.dart';

import '../../utils/constants.dart';
import 'home_usuario_screen.dart';
import 'mi_cuenta_screen.dart';
import 'mis_tareas_screen.dart';

/// Contenedor principal del usuario.
///
/// Mantiene la barra de navegación inferior siempre visible y conmuta entre
/// las tres pestañas con un [IndexedStack], que preserva el estado de cada
/// pantalla al cambiar de pestaña.
class MainUsuarioScreen extends StatefulWidget {
  const MainUsuarioScreen({super.key});

  @override
  State<MainUsuarioScreen> createState() => _MainUsuarioScreenState();
}

class _MainUsuarioScreenState extends State<MainUsuarioScreen> {
  int _indice = 0;

  // Señal de recarga por pestaña con datos: al activar una pestaña se notifica
  // a su pantalla para que recargue desde el backend conservando su estado.
  final ValueNotifier<int> _recargaInicio = ValueNotifier(0);
  final ValueNotifier<int> _recargaTareas = ValueNotifier(0);

  late final List<Widget> _pantallas = [
    HomeUsuarioScreen(recargar: _recargaInicio),
    MisTareasScreen(recargar: _recargaTareas),
    const MiCuentaScreen(),
  ];

  @override
  void dispose() {
    _recargaInicio.dispose();
    _recargaTareas.dispose();
    super.dispose();
  }

  /// Cambia la pestaña activa y dispara la recarga de la que pasa a verse.
  void _onPestanaSeleccionada(int indice) {
    setState(() => _indice = indice);
    if (indice == 0) {
      _recargaInicio.value++;
    } else if (indice == 1) {
      _recargaTareas.value++;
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
        onDestinationSelected: _onPestanaSeleccionada,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: AppColors.primary),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist, color: AppColors.primary),
            label: 'Mis Tareas',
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
