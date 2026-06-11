import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils/constants.dart';

/// Pantalla de gestión de usuarios del administrador.
///
/// Lista los usuarios reales del backend en tarjetas y permite crear, editar y
/// eliminar mediante diálogos. Al eliminar permite reasignar las tareas del
/// usuario a otro usuario (opcional).
class GestionUsuariosScreen extends StatefulWidget {
  const GestionUsuariosScreen({super.key, this.recargar});

  /// Señal externa para recargar los usuarios (p. ej. al volver a esta pestaña
  /// en el [IndexedStack]). Cada notificación dispara una recarga del backend.
  final Listenable? recargar;

  @override
  State<GestionUsuariosScreen> createState() => _GestionUsuariosScreenState();
}

class _GestionUsuariosScreenState extends State<GestionUsuariosScreen> {
  /// Usuarios reales cargados desde el backend.
  List<Map<String, dynamic>> _usuarios = [];

  /// Carga inicial de datos en curso.
  bool _cargando = true;

  /// Operación CRUD (crear/editar/eliminar) en curso.
  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    _cargarUsuarios();
    widget.recargar?.addListener(_recargarEnSegundoPlano);
  }

  @override
  void dispose() {
    widget.recargar?.removeListener(_recargarEnSegundoPlano);
    super.dispose();
  }

  /// Recarga en segundo plano (sin spinner) al volver a esta pestaña.
  void _recargarEnSegundoPlano() => _cargarUsuarios(silencioso: true);

  /// Carga los usuarios desde el backend.
  ///
  /// En modo [silencioso] se mantienen los datos actuales visibles y no se
  /// muestra el spinner (recarga en segundo plano al volver a la pestaña).
  Future<void> _cargarUsuarios({bool silencioso = false}) async {
    if (!silencioso) setState(() => _cargando = true);
    try {
      final usuarios = await ApiService.getUsuarios();
      if (!mounted) return;
      setState(() {
        _usuarios = usuarios;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _cargando = false);
      _mostrarError('No se pudo conectar al servidor. Comprueba tu conexión');
    }
  }

  // --- Helpers de presentación -------------------------------------------

  String _nombreCompleto(Map<String, dynamic> usuario) {
    final nombre = (usuario['nombreUsuario'] ?? '').toString();
    final apellidos = (usuario['apellidosUsuario'] ?? '').toString();
    return '$nombre $apellidos'.trim();
  }

  String _inicial(Map<String, dynamic> usuario) {
    final nombre = (usuario['nombreUsuario'] ?? '').toString().trim();
    return nombre.isNotEmpty ? nombre[0].toUpperCase() : '?';
  }

  bool _esAdmin(Map<String, dynamic> usuario) =>
      usuario['rolUsuario'] == 'admin';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        titleSpacing: 20,
        title: const Text(
          'Usuarios',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.dark,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              tooltip: 'Crear usuario',
              onPressed: (_cargando || _procesando) ? null : _crearUsuario,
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
            else if (_usuarios.isEmpty)
              _buildVacio()
            else
              ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                itemCount: _usuarios.length,
                itemBuilder: (_, i) => _buildTarjetaUsuario(_usuarios[i]),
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
          Icon(Icons.group_outlined, size: 56, color: AppColors.light),
          SizedBox(height: 12),
          Text(
            'No hay usuarios todavía',
            style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  /// Construye el avatar del usuario: su foto de perfil si la tiene, o un
  /// círculo azul con la inicial del nombre si no.
  ///
  /// La URL se adapta con [ApiService.adaptarUrlFoto] (sustituye la IP de la
  /// red local por la del emulador y añade `?t=` para evitar la caché). Si la
  /// imagen falla al cargar, [_AvatarUsuario] cae al avatar con la inicial.
  Widget _buildAvatar(Map<String, dynamic> usuario) {
    final foto = (usuario['fotoUsuario'] as String?)?.trim();
    final url = (foto != null && foto.isNotEmpty)
        ? ApiService.adaptarUrlFoto(foto)
        : null;
    return _AvatarUsuario(inicial: _inicial(usuario), url: url);
  }

  Widget _buildTarjetaUsuario(Map<String, dynamic> usuario) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.light.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _buildAvatar(usuario),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _nombreCompleto(usuario),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    (usuario['emailUsuario'] ?? '').toString(),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildEtiquetaRol(_esAdmin(usuario)),
                ],
              ),
            ),
            const SizedBox(width: 4),
            _buildAccionIcono(
              icono: Icons.edit_outlined,
              color: AppColors.primary,
              tooltip: 'Editar',
              onPressed: () => _editarUsuario(usuario),
            ),
            _buildAccionIcono(
              icono: Icons.delete_outline,
              color: AppColors.error,
              tooltip: 'Eliminar',
              onPressed: () => _eliminarUsuario(usuario),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEtiquetaRol(bool esAdmin) {
    final color = esAdmin ? AppColors.primary : AppColors.textSecondary;
    final texto = esAdmin ? 'Admin' : 'Usuario';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        texto,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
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
    );
  }

  // --- Acciones CRUD -----------------------------------------------------

  Future<void> _crearUsuario() async {
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _UsuarioFormDialog(
        emailsExistentes: _usuarios
            .map((u) => (u['emailUsuario'] ?? '').toString().toLowerCase())
            .toList(),
      ),
    );
    if (body == null) return;

    setState(() => _procesando = true);
    try {
      final creado = await ApiService.crearUsuario(body);
      if (!mounted) return;
      setState(() {
        _usuarios.add(creado);
        _procesando = false;
      });
      _mostrarExito('Usuario creado correctamente');
    } catch (_) {
      if (!mounted) return;
      setState(() => _procesando = false);
      _mostrarError('Ha ocurrido un error inesperado. Inténtalo de nuevo');
    }
  }

  Future<void> _editarUsuario(Map<String, dynamic> usuario) async {
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _UsuarioFormDialog(usuario: usuario),
    );
    if (body == null) return;

    final idUsuario = usuario['idUsuario'] as int;
    setState(() => _procesando = true);
    try {
      final actualizado = await ApiService.actualizarUsuario(idUsuario, body);
      if (!mounted) return;
      setState(() {
        final i = _usuarios.indexWhere((u) => u['idUsuario'] == idUsuario);
        if (i != -1) _usuarios[i] = actualizado;
        _procesando = false;
      });
      _mostrarExito('Usuario actualizado correctamente');
    } catch (_) {
      if (!mounted) return;
      setState(() => _procesando = false);
      _mostrarError('Ha ocurrido un error inesperado. Inténtalo de nuevo');
    }
  }

  Future<void> _eliminarUsuario(Map<String, dynamic> usuario) async {
    final idUsuario = usuario['idUsuario'] as int;
    final otros = _usuarios.where((u) => u['idUsuario'] != idUsuario).toList();

    final resultado = await showDialog<_ResultadoEliminar>(
      context: context,
      builder: (_) => _EliminarUsuarioDialog(
        nombreCompleto: _nombreCompleto(usuario),
        otrosUsuarios: otros,
      ),
    );
    if (resultado == null) return;

    setState(() => _procesando = true);
    try {
      await ApiService.eliminarUsuario(
        idUsuario,
        reasignarA: resultado.reasignarA,
      );
      if (!mounted) return;
      setState(() {
        _usuarios.removeWhere((u) => u['idUsuario'] == idUsuario);
        _procesando = false;
      });
      _mostrarExito('Usuario eliminado correctamente');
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

/// Avatar de un usuario en la lista: muestra su foto de perfil si [url] no es
/// nula, o un círculo azul con la [inicial] del nombre si no.
///
/// Mantiene estado propio para que, si la imagen de red falla al cargar
/// ([onBackgroundImageError]), pueda reconstruirse cayendo a la inicial. El
/// fondo se mantiene en [AppColors.primary] mientras la imagen carga.
class _AvatarUsuario extends StatefulWidget {
  const _AvatarUsuario({required this.inicial, this.url});

  /// Inicial del nombre, usada como fallback (o cuando no hay foto).
  final String inicial;

  /// URL de la foto ya adaptada con [ApiService.adaptarUrlFoto], o `null` si el
  /// usuario no tiene foto.
  final String? url;

  @override
  State<_AvatarUsuario> createState() => _AvatarUsuarioState();
}

class _AvatarUsuarioState extends State<_AvatarUsuario> {
  /// La carga de la imagen de red ha fallado: se muestra la inicial.
  bool _error = false;

  @override
  void didUpdateWidget(_AvatarUsuario oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Si cambia la URL (p. ej. al recargar con un nuevo ?t=), reintentamos.
    if (oldWidget.url != widget.url) _error = false;
  }

  @override
  Widget build(BuildContext context) {
    final mostrarImagen = widget.url != null && !_error;
    return CircleAvatar(
      radius: 24,
      backgroundColor: AppColors.primary,
      backgroundImage: mostrarImagen ? NetworkImage(widget.url!) : null,
      onBackgroundImageError: mostrarImagen
          ? (_, _) {
              if (mounted) setState(() => _error = true);
            }
          : null,
      child: mostrarImagen
          ? null
          : Text(
              widget.inicial,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
    );
  }
}

/// Resultado del diálogo de eliminación de usuario.
///
/// [reasignarA] es el id del usuario al que reasignar las tareas, o `null` si
/// las tareas deben eliminarse junto con el usuario.
class _ResultadoEliminar {
  const _ResultadoEliminar({this.reasignarA});

  final int? reasignarA;
}

/// Diálogo de confirmación de eliminación con opción de reasignar tareas.
///
/// Devuelve un [_ResultadoEliminar] al confirmar, o `null` si se cancela.
class _EliminarUsuarioDialog extends StatefulWidget {
  const _EliminarUsuarioDialog({
    required this.nombreCompleto,
    required this.otrosUsuarios,
  });

  /// Nombre completo del usuario que se va a eliminar (para el mensaje).
  final String nombreCompleto;

  /// Resto de usuarios disponibles para reasignar las tareas.
  final List<Map<String, dynamic>> otrosUsuarios;

  @override
  State<_EliminarUsuarioDialog> createState() => _EliminarUsuarioDialogState();
}

class _EliminarUsuarioDialogState extends State<_EliminarUsuarioDialog> {
  /// Usuario al que reasignar las tareas. `null` = eliminarlas con el usuario.
  int? _reasignarA;

  String _nombreUsuario(Map<String, dynamic> usuario) {
    final nombre = (usuario['nombreUsuario'] ?? '').toString();
    final apellidos = (usuario['apellidosUsuario'] ?? '').toString();
    final completo = '$nombre $apellidos'.trim();
    return completo.isEmpty ? 'Usuario ${usuario['idUsuario']}' : completo;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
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
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '¿Eliminar a ${widget.nombreCompleto}? '
            'Esta acción no se puede deshacer.',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Reasignar sus tareas a (opcional):',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.dark,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<int?>(
            initialValue: _reasignarA,
            isExpanded: true,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.background,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.light),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 2,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('Eliminar sus tareas'),
              ),
              ...widget.otrosUsuarios.map(
                (u) => DropdownMenuItem<int?>(
                  value: u['idUsuario'] as int,
                  child: Text(
                    _nombreUsuario(u),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: (valor) => setState(() => _reasignarA = valor),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(
            context,
          ).pop(_ResultadoEliminar(reasignarA: _reasignarA)),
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
    );
  }
}

/// Diálogo reutilizable para crear o editar un usuario.
///
/// - Modo **crear**: se construye sin [usuario]; muestra todos los campos
///   (nombre, apellidos, email, contraseña y rol) y devuelve un
///   `Map<String, dynamic>` con nombreUsuario, apellidosUsuario, emailUsuario,
///   contraseñaUsuario y rolUsuario.
/// - Modo **editar**: se construye con [usuario]; solo permite editar nombre y
///   apellidos (los únicos campos editables en el backend) y devuelve un
///   `Map<String, dynamic>` con nombreUsuario y apellidosUsuario.
///
/// Devuelve el mapa mediante [Navigator.pop] o `null` si se cancela.
class _UsuarioFormDialog extends StatefulWidget {
  const _UsuarioFormDialog({this.usuario, this.emailsExistentes = const []});

  /// Usuario a editar (mapa del backend). Si es nulo, está en modo creación.
  final Map<String, dynamic>? usuario;

  /// Correos ya registrados, en minúsculas, para evitar duplicados al crear.
  final List<String> emailsExistentes;

  @override
  State<_UsuarioFormDialog> createState() => _UsuarioFormDialogState();
}

class _UsuarioFormDialogState extends State<_UsuarioFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nombreController;
  late final TextEditingController _apellidosController;
  final _emailController = TextEditingController();
  final _contrasenaController = TextEditingController();

  late String _rol;
  bool _mostrarContrasena = false;

  bool get _esEdicion => widget.usuario != null;

  @override
  void initState() {
    super.initState();
    final u = widget.usuario;
    _nombreController = TextEditingController(
      text: (u?['nombreUsuario'] ?? '').toString(),
    );
    _apellidosController = TextEditingController(
      text: (u?['apellidosUsuario'] ?? '').toString(),
    );
    _rol = (u?['rolUsuario'] ?? 'usuario').toString();
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _apellidosController.dispose();
    _emailController.dispose();
    _contrasenaController.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!_formKey.currentState!.validate()) return;

    final nombre = _nombreController.text.trim();
    final apellidos = _apellidosController.text.trim();

    final Map<String, dynamic> body;
    if (_esEdicion) {
      // El backend solo permite editar nombre y apellidos (más foto, ignorada).
      body = {'nombreUsuario': nombre, 'apellidosUsuario': apellidos};
    } else {
      body = {
        'nombreUsuario': nombre,
        'apellidosUsuario': apellidos,
        'emailUsuario': _emailController.text.trim(),
        'contraseñaUsuario': _contrasenaController.text,
        'rolUsuario': _rol,
      };
    }
    Navigator.of(context).pop(body);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        _esEdicion ? 'Editar usuario' : 'Nuevo usuario',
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
                textCapitalization: TextCapitalization.words,
                decoration: _decoracion(
                  label: 'Nombre',
                  icono: Icons.person_outline,
                ),
                validator: _validarObligatorio,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _apellidosController,
                textCapitalization: TextCapitalization.words,
                decoration: _decoracion(
                  label: 'Apellidos',
                  icono: Icons.badge_outlined,
                ),
                validator: _validarObligatorio,
              ),
              if (!_esEdicion) ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _decoracion(
                    label: 'Email',
                    icono: Icons.email_outlined,
                  ),
                  validator: _validarEmail,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _contrasenaController,
                  obscureText: !_mostrarContrasena,
                  decoration: _decoracion(
                    label: 'Contraseña',
                    icono: Icons.lock_outline,
                    suffix: IconButton(
                      icon: Icon(
                        _mostrarContrasena
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                      tooltip: _mostrarContrasena ? 'Ocultar' : 'Mostrar',
                      onPressed: () => setState(
                        () => _mostrarContrasena = !_mostrarContrasena,
                      ),
                    ),
                  ),
                  validator: _validarContrasena,
                ),
              ],
              const SizedBox(height: 14),
              _buildDropdownRol(),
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

  Widget _buildDropdownRol() {
    return DropdownButtonFormField<String>(
      initialValue: _rol,
      decoration: _decoracion(label: 'Rol', icono: Icons.shield_outlined),
      items: const [
        DropdownMenuItem(value: 'admin', child: Text('Admin')),
        DropdownMenuItem(value: 'usuario', child: Text('Usuario')),
      ],
      // En modo edición el rol no es editable: onChanged null deshabilita el
      // dropdown, mostrando el rol actual sin permitir cambiarlo.
      onChanged: _esEdicion
          ? null
          : (valor) => setState(() => _rol = valor ?? _rol),
    );
  }

  // --- Validadores -------------------------------------------------------

  String? _validarObligatorio(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Este campo es obligatorio';
    }
    return null;
  }

  String? _validarEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El correo es obligatorio';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Introduce un correo electrónico válido';
    }
    if (widget.emailsExistentes.contains(value.trim().toLowerCase())) {
      return 'Ya existe un usuario con ese correo';
    }
    return null;
  }

  String? _validarContrasena(String? value) {
    if (value == null || value.isEmpty) {
      return 'La contraseña es obligatoria';
    }
    if (value.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres';
    }
    return null;
  }

  // --- Decoración común --------------------------------------------------

  InputDecoration _decoracion({
    required String label,
    required IconData icono,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icono, color: AppColors.textSecondary, size: 20),
      suffixIcon: suffix,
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
