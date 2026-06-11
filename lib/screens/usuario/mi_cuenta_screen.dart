import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../auth/login_screen.dart';

/// Pantalla "Mi Cuenta" compartida por usuario y administrador.
///
/// Muestra el perfil (no editable), permite cambiar la foto y la contraseña y
/// cerrar sesión. Los datos de perfil se leen directamente de [ApiService],
/// donde quedaron guardados al iniciar sesión. La etiqueta "Administrador" (en
/// azul primario) o "Usuario" (en gris) se determina según el rol en sesión.
class MiCuentaScreen extends StatefulWidget {
  const MiCuentaScreen({super.key, this.esAdmin = false});

  /// Si es `true`, la pantalla se renderiza con la etiqueta de administrador.
  /// Por defecto `false` (rol usuario).
  final bool esAdmin;

  @override
  State<MiCuentaScreen> createState() => _MiCuentaScreenState();
}

class _MiCuentaScreenState extends State<MiCuentaScreen> {
  /// URL de la foto de perfil actual (de la sesión). `null` si no tiene.
  String? _fotoUrl = ApiService.fotoUsuario;

  /// Subida de la foto en curso (muestra un indicador sobre el avatar).
  bool _subiendoFoto = false;

  String get _nombre =>
      '${ApiService.nombreUsuario ?? ''} ${ApiService.apellidosUsuario ?? ''}'
          .trim();
  String get _email => ApiService.emailUsuario ?? '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        titleSpacing: 20,
        title: const Text(
          'Mi Cuenta',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.dark,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            _buildPerfil(context),
            const SizedBox(height: 32),
            _buildOpciones(context),
            const SizedBox(height: 20),
            _buildCerrarSesion(context),
          ],
        ),
      ),
    );
  }

  // --- Perfil ------------------------------------------------------------

  Widget _buildPerfil(BuildContext context) {
    return Column(
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: 48,
              backgroundColor: AppColors.primary,
              backgroundImage: _fotoUrl != null
                  ? NetworkImage(ApiService.adaptarUrlFoto(_fotoUrl)!)
                  : null,
              child: _subiendoFoto
                  ? const CircularProgressIndicator(
                      strokeWidth: 3,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Colors.white),
                    )
                  : (_fotoUrl == null
                      ? Text(
                          _nombre.trim().isNotEmpty
                              ? _nombre.trim()[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 40,
                          ),
                        )
                      : null),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(
                  side: BorderSide(color: AppColors.background, width: 3),
                ),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _subiendoFoto ? null : _cambiarFoto,
                  child: const Padding(
                    padding: EdgeInsets.all(7),
                    child: Icon(
                      Icons.camera_alt_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          _nombre,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.dark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _email,
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        _buildEtiquetaRol(),
      ],
    );
  }

  Widget _buildEtiquetaRol() {
    final esAdmin = ApiService.rol == 'admin';
    final color = esAdmin ? AppColors.primary : AppColors.textSecondary;
    final texto = esAdmin ? 'Administrador' : 'Usuario';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        texto,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  // --- Opciones ----------------------------------------------------------

  Widget _buildOpciones(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.light.withValues(alpha: 0.5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _buildOpcionTile(
            icono: Icons.lock_outline,
            titulo: 'Cambiar contraseña',
            onTap: () => _mostrarDialogoContrasena(context),
          ),
          // Aquí irían más opciones separadas por Divider en el futuro.
        ],
      ),
    );
  }

  Widget _buildOpcionTile({
    required IconData icono,
    required String titulo,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icono, size: 20, color: AppColors.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                titulo,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.dark,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }

  // --- Cerrar sesión -----------------------------------------------------

  Widget _buildCerrarSesion(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _mostrarDialogoCerrarSesion(context),
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.logout, size: 20, color: AppColors.error),
              SizedBox(width: 10),
              Text(
                'Cerrar sesión',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.error,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Diálogos y acciones ----------------------------------------------

  /// Selecciona una imagen de la galería, la sube al backend y actualiza el
  /// avatar. Muestra un indicador mientras sube y un SnackBar con el resultado.
  Future<void> _cambiarFoto() async {
    final XFile? imagen = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (imagen == null) return;

    final idUsuario = ApiService.idUsuario;
    if (idUsuario == null) return;

    setState(() => _subiendoFoto = true);
    try {
      final bytes = await imagen.readAsBytes();
      final url = await ApiService.subirFoto(idUsuario, bytes, imagen.name);
      ApiService.setFoto(url);
      if (!mounted) return;
      setState(() {
        _fotoUrl = url;
        _subiendoFoto = false;
      });
      _mostrarMensaje('Foto actualizada correctamente', AppColors.success);
    } catch (_) {
      if (!mounted) return;
      setState(() => _subiendoFoto = false);
      _mostrarMensaje(
        'Ha ocurrido un error inesperado. Inténtalo de nuevo',
        AppColors.error,
      );
    }
  }

  void _mostrarMensaje(String mensaje, Color color) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(mensaje),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
  }

  Future<void> _mostrarDialogoContrasena(BuildContext context) async {
    final guardado = await showDialog<bool>(
      context: context,
      builder: (_) => const _CambiarContrasenaDialog(),
    );
    if (guardado == true && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Contraseña actualizada'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
    }
  }

  Future<void> _mostrarDialogoCerrarSesion(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Cerrar sesión',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.dark,
            ),
          ),
          content: const Text(
            '¿Seguro que quieres cerrar sesión?',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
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
              child: const Text('Cerrar sesión'),
            ),
          ],
        );
      },
    );

    if (confirmar == true && context.mounted) {
      ApiService.clearSession();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }
}

/// Diálogo para cambiar la contraseña con tres campos y validación básica.
///
/// Devuelve `true` mediante [Navigator.pop] si la contraseña se "guarda".
class _CambiarContrasenaDialog extends StatefulWidget {
  const _CambiarContrasenaDialog();

  @override
  State<_CambiarContrasenaDialog> createState() =>
      _CambiarContrasenaDialogState();
}

class _CambiarContrasenaDialogState extends State<_CambiarContrasenaDialog> {
  final _actualController = TextEditingController();
  final _nuevaController = TextEditingController();
  final _confirmarController = TextEditingController();

  bool _obscureActual = true;
  bool _obscureNueva = true;
  bool _obscureConfirmar = true;

  String? _error;
  bool _cargando = false;

  @override
  void dispose() {
    _actualController.dispose();
    _nuevaController.dispose();
    _confirmarController.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final actual = _actualController.text;
    final nueva = _nuevaController.text;
    final confirmar = _confirmarController.text;

    if (actual.isEmpty || nueva.isEmpty || confirmar.isEmpty) {
      setState(() => _error = 'Completa todos los campos.');
      return;
    }
    if (nueva.length < 6) {
      setState(() => _error = 'La nueva contraseña debe tener al menos 6 caracteres.');
      return;
    }
    if (nueva != confirmar) {
      setState(() => _error = 'Las contraseñas no coinciden.');
      return;
    }

    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      await ApiService.cambiarContrasena(actual, nueva);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = e.statusCode == 400
            ? 'La contraseña actual es incorrecta'
            : 'No se pudo conectar al servidor. Comprueba tu conexión';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = 'No se pudo conectar al servidor. Comprueba tu conexión';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        'Cambiar contraseña',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.dark,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildCampo(
              controller: _actualController,
              hint: 'Contraseña actual',
              obscure: _obscureActual,
              onToggle: () => setState(() => _obscureActual = !_obscureActual),
            ),
            const SizedBox(height: 12),
            _buildCampo(
              controller: _nuevaController,
              hint: 'Nueva contraseña',
              obscure: _obscureNueva,
              onToggle: () => setState(() => _obscureNueva = !_obscureNueva),
            ),
            const SizedBox(height: 12),
            _buildCampo(
              controller: _confirmarController,
              hint: 'Confirmar nueva contraseña',
              obscure: _obscureConfirmar,
              onToggle: () =>
                  setState(() => _obscureConfirmar = !_obscureConfirmar),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.error_outline,
                      size: 16, color: AppColors.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _error!,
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
      actions: [
        TextButton(
          onPressed: _cargando ? null : () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _cargando ? null : _guardar,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: _cargando
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : const Text('Guardar'),
        ),
      ],
    );
  }

  Widget _buildCampo({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(
        hintText: hint,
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
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            color: AppColors.textSecondary,
            size: 20,
          ),
          tooltip: obscure ? 'Mostrar' : 'Ocultar',
          onPressed: onToggle,
        ),
      ),
    );
  }
}
