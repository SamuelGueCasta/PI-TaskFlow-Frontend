import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../models/tarea.dart';

/// Excepción que representa una respuesta de error del backend.
///
/// Expone el [statusCode] HTTP para que la UI pueda distinguir, por ejemplo,
/// un 400 (datos inválidos) de otros errores.
class ApiException implements Exception {
  const ApiException(this.statusCode, [this.mensaje]);

  final int statusCode;
  final String? mensaje;

  @override
  String toString() => 'ApiException($statusCode): ${mensaje ?? ''}';
}

/// Cliente HTTP base para TaskFlow.
///
/// Centraliza la configuración de red (URL base, cabeceras y sesión JWT)
/// y expone los métodos para comunicarse con el backend FastAPI.
class ApiService {
  /// URL del backend para el emulador de Android.
  /// (En Windows de escritorio sería http://localhost:8000)
  static const String _baseUrl = 'http://10.0.2.2:8000';

  // --- Estado de sesión (en memoria) ---
  static String? _token;
  static String? _rol;
  static int? _idUsuario;

  // Perfil del usuario en sesión.
  static String? _nombreUsuario;
  static String? _apellidosUsuario;
  static String? _emailUsuario;

  /// URL de la foto de perfil del usuario en sesión. `null` si no tiene foto.
  static String? _fotoUsuario;

  /// Guarda la sesión tras un login correcto.
  ///
  /// Los datos de perfil ([nombreUsuario], [apellidosUsuario], [emailUsuario])
  /// son opcionales y pueden cargarse después con [cargarPerfil].
  static void setSession(
    String token,
    String rol,
    int idUsuario, {
    String? nombreUsuario,
    String? apellidosUsuario,
    String? emailUsuario,
  }) {
    _token = token;
    _rol = rol;
    _idUsuario = idUsuario;
    _nombreUsuario = nombreUsuario;
    _apellidosUsuario = apellidosUsuario;
    _emailUsuario = emailUsuario;
  }

  /// Limpia la sesión al cerrar sesión.
  static void clearSession() {
    _token = null;
    _rol = null;
    _idUsuario = null;
    _nombreUsuario = null;
    _apellidosUsuario = null;
    _emailUsuario = null;
    _fotoUsuario = null;
    fotoNotifier.value = null;
  }

  // --- Getters públicos ---
  static String? get rol => _rol;
  static int? get idUsuario => _idUsuario;
  static String? get token => _token;
  static String? get nombreUsuario => _nombreUsuario;
  static String? get apellidosUsuario => _apellidosUsuario;
  static String? get emailUsuario => _emailUsuario;

  /// URL de la foto de perfil guardada en sesión (inicialmente `null`).
  static String? get fotoUsuario => _fotoUsuario;

  /// Notifica a los widgets que muestran la foto (p. ej. el avatar del AppBar)
  /// cada vez que la URL de la foto cambia, para que se reconstruyan.
  static final ValueNotifier<String?> fotoNotifier = ValueNotifier<String?>(
    null,
  );

  /// Guarda en sesión la URL de la foto de perfil tras subirla y avisa a los
  /// oyentes de [fotoNotifier].
  static void setFoto(String url) {
    _fotoUsuario = url;
    fotoNotifier.value = url;
  }

  /// Adapta la URL de la foto para que sea accesible desde el emulador y fuerza
  /// que Flutter no use la imagen cacheada.
  ///
  /// El backend devuelve URLs con la IP de la red local (192.168.1.14), que no
  /// es alcanzable desde el emulador de Android; se sustituye por 10.0.2.2.
  /// Además añade `?t={timestamp}` para que la URL sea única en cada llamada:
  /// como el nombre del archivo no cambia (usuario_1.png), sin esto Flutter
  /// reutilizaría la imagen cacheada y el avatar no se actualizaría.
  /// Devuelve `null` si [url] es `null`.
  static String? adaptarUrlFoto(String? url) {
    if (url == null) return null;
    final adaptada = url.replaceAll('192.168.1.14', '10.0.2.2');
    final separador = adaptada.contains('?') ? '&' : '?';
    return '$adaptada${separador}t=${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Cabeceras comunes a todas las peticiones.
  /// Incluye el Bearer token solo si hay sesión activa.
  static Map<String, String> get _headers => {
        'Content-Type': 'application/json; charset=utf-8',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  /// Inicia sesión contra POST /auth/login.
  ///
  /// Envía el body {emailUsuario, contraseñaUsuario}, guarda la sesión
  /// (token, rol e idUsuario) y devuelve {access_token, token_type}.
  static Future<Map<String, dynamic>> login(
    String email,
    String contrasena,
  ) async {
    final url = '$_baseUrl/auth/login';
    final bodyMap = {
      'emailUsuario': email,
      'contraseñaUsuario': contrasena,
    };
    final bodyJson = jsonEncode(bodyMap);

    // ─── INSTRUMENTACIÓN TEMPORAL (diagnóstico de login) ───────────────────
    print('[LOGIN] URL: $url');
    print('[LOGIN] headers: $_headers');
    print('[LOGIN] body (string): $bodyJson');
    print('[LOGIN] body (bytes UTF-8): ${utf8.encode(bodyJson)}');
    print('[LOGIN] email.codeUnits: ${email.codeUnits}');
    print('[LOGIN] contrasena.codeUnits: ${contrasena.codeUnits}');
    print('[LOGIN] esperado hola1234: [104,111,108,97,49,50,51,52]');
    // ───────────────────────────────────────────────────────────────────────

    final response = await http.post(
      Uri.parse(url),
      headers: _headers,
      body: bodyJson,
    );

    // ─── INSTRUMENTACIÓN TEMPORAL (respuesta) ──────────────────────────────
    print('[LOGIN] statusCode: ${response.statusCode}');
    print('[LOGIN] response.headers: ${response.headers}');
    print('[LOGIN] response.body: ${response.body}');
    // ───────────────────────────────────────────────────────────────────────

    if (response.statusCode != 200) {
      throw Exception(
        'Error al iniciar sesión (${response.statusCode}): ${response.body}',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    // El backend devuelve access_token, token_type, rol e idUsuario.
    setSession(
      data['access_token'] as String,
      data['rol'] as String,
      data['idUsuario'] as int,
    );

    return {
      'access_token': data['access_token'],
      'token_type': data['token_type'],
    };
  }

  /// POST /auth/recuperar-contrasena → solicita un enlace de recuperación.
  ///
  /// Envía el body {emailUsuario} y no requiere token JWT. El backend
  /// responde siempre 200 OK exista o no el correo (para no revelar qué
  /// emails están registrados).
  static Future<void> recuperarContrasena(String email) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/auth/recuperar-contrasena'),
      headers: _headers,
      body: jsonEncode({'emailUsuario': email}),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw ApiException(response.statusCode);
    }
  }

  /// GET /usuarios/{idUsuario} → carga el perfil del usuario en sesión.
  ///
  /// Usa [_idUsuario] de la sesión activa y guarda nombre, apellidos y email
  /// para que queden disponibles en memoria.
  static Future<void> cargarPerfil() async {
    if (_idUsuario == null) return;

    final response = await http.get(
      Uri.parse('$_baseUrl/usuarios/$_idUsuario'),
      headers: _headers,
    );

    // ─── INSTRUMENTACIÓN TEMPORAL (cargarPerfil) ───────────────────────────
    // OJO: GET /usuarios/{id} es admin-only en el backend (Depends(solo_admin)),
    // así que para rol=usuario devuelve 403 y arrastra el catch del login.
    print('[PERFIL] GET /usuarios/$_idUsuario → ${response.statusCode}');
    print('[PERFIL] response.body: ${response.body}');
    // ───────────────────────────────────────────────────────────────────────

    if (response.statusCode != 200) {
      throw Exception('Error al obtener el perfil (${response.statusCode})');
    }

    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    _nombreUsuario = data['nombreUsuario'] as String?;
    _apellidosUsuario = data['apellidosUsuario'] as String?;
    _emailUsuario = data['emailUsuario'] as String?;
    _fotoUsuario = data['fotoUsuario'] as String?;
    fotoNotifier.value = _fotoUsuario;
  }

  /// POST /usuarios/{idUsuario}/foto → sube la foto de perfil.
  ///
  /// Envía la imagen como multipart/form-data en el campo `foto` y devuelve
  /// la URL pública de la foto que ha generado el backend.
  static Future<String> subirFoto(
    int idUsuario,
    List<int> bytes,
    String nombreArchivo,
  ) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$_baseUrl/usuarios/$idUsuario/foto'),
    );
    if (_token != null) {
      request.headers['Authorization'] = 'Bearer $_token';
    }
    request.files.add(
      http.MultipartFile.fromBytes(
        'foto',
        bytes,
        filename: nombreArchivo,
        contentType: _tipoImagen(nombreArchivo),
      ),
    );

    final response =
        await http.Response.fromStream(await request.send());
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw ApiException(response.statusCode);
    }
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return data['fotoUsuario'] as String;
  }

  /// Deduce el [MediaType] de la imagen a partir de la extensión del archivo,
  /// necesario para que el backend acepte el `Content-Type` (debe ser image/*).
  static MediaType _tipoImagen(String nombreArchivo) {
    final ext = nombreArchivo.toLowerCase().split('.').last;
    switch (ext) {
      case 'png':
        return MediaType('image', 'png');
      case 'webp':
        return MediaType('image', 'webp');
      case 'jpg':
      case 'jpeg':
      default:
        return MediaType('image', 'jpeg');
    }
  }

  /// POST /usuarios/cambiar-contrasena → cambia la contraseña del usuario.
  ///
  /// Envía el body {contrasena_actual, nueva_contrasena}. Lanza una
  /// [ApiException] con el [statusCode] si el backend responde con error
  /// (por ejemplo, 400 si la contraseña actual es incorrecta).
  static Future<void> cambiarContrasena(
    String actual,
    String nueva,
  ) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/usuarios/cambiar-contrasena'),
      headers: _headers,
      body: jsonEncode({
        'contrasena_actual': actual,
        'nueva_contrasena': nueva,
      }),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw ApiException(response.statusCode);
    }
  }

  // --- Tareas ------------------------------------------------------------

  /// GET /tareas/ → lista todas las tareas.
  static Future<List<Tarea>> getTareas() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/tareas/'),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      throw Exception('Error al obtener las tareas (${response.statusCode})');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes)) as List;
    return data
        .map((e) => Tarea.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /tareas/ → crea una tarea y devuelve la creada.
  static Future<Tarea> crearTarea(Map<String, dynamic> body) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/tareas/'),
      headers: _headers,
      body: jsonEncode(body),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Error al crear la tarea (${response.statusCode})');
    }
    return Tarea.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  /// PUT /tareas/{idTarea} → actualiza y devuelve la tarea.
  static Future<Tarea> actualizarTarea(
    int idTarea,
    Map<String, dynamic> body,
  ) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/tareas/$idTarea'),
      headers: _headers,
      body: jsonEncode(body),
    );
    if (response.statusCode != 200) {
      throw Exception('Error al actualizar la tarea (${response.statusCode})');
    }
    return Tarea.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  /// DELETE /tareas/{idTarea} → elimina la tarea.
  static Future<void> eliminarTarea(int idTarea) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/tareas/$idTarea'),
      headers: _headers,
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Error al eliminar la tarea (${response.statusCode})');
    }
  }

  /// POST /tareas/{idTarea}/asignar/{idUsuario} → asigna un usuario.
  static Future<void> asignarUsuario(int idTarea, int idUsuario) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/tareas/$idTarea/asignar/$idUsuario'),
      headers: _headers,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Error al asignar el usuario (${response.statusCode})');
    }
  }

  /// DELETE /tareas/{idTarea}/desasignar/{idUsuario} → desasigna un usuario.
  static Future<void> desasignarUsuario(int idTarea, int idUsuario) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/tareas/$idTarea/desasignar/$idUsuario'),
      headers: _headers,
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(
        'Error al desasignar el usuario (${response.statusCode})',
      );
    }
  }

  // --- Subtareas ---------------------------------------------------------

  /// GET /subtareas/tarea/{idTarea} → lista las subtareas de una tarea.
  ///
  /// Cada mapa incluye idSubtarea, tituloSubtarea, completadoSubtarea (bool)
  /// e idTareaFK.
  static Future<List<Map<String, dynamic>>> getSubtareas(int idTarea) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/subtareas/tarea/$idTarea'),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      throw Exception(
        'Error al obtener las subtareas (${response.statusCode})',
      );
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes)) as List;
    return data.cast<Map<String, dynamic>>();
  }

  /// POST /subtareas/ → crea una subtarea y devuelve la creada.
  ///
  /// Envía el body {tituloSubtarea, idTareaFK}.
  static Future<Map<String, dynamic>> crearSubtarea(
    int idTarea,
    String titulo,
  ) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/subtareas/'),
      headers: _headers,
      body: jsonEncode({
        'tituloSubtarea': titulo,
        'idTareaFK': idTarea,
      }),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Error al crear la subtarea (${response.statusCode})');
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  /// PUT /subtareas/{idSubtarea} → actualiza el estado de completado.
  ///
  /// Envía el body {completadoSubtarea}.
  static Future<void> actualizarSubtarea(
    int idSubtarea,
    bool completado,
  ) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/subtareas/$idSubtarea'),
      headers: _headers,
      body: jsonEncode({'completadoSubtarea': completado}),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(
        'Error al actualizar la subtarea (${response.statusCode})',
      );
    }
  }

  // --- Proyectos y usuarios (para los dropdowns) -------------------------

  /// GET /proyectos/ → lista de proyectos (incluye idProyecto y
  /// nombreProyecto, entre otros campos).
  static Future<List<Map<String, dynamic>>> getProyectos() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/proyectos/'),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      throw Exception(
        'Error al obtener los proyectos (${response.statusCode})',
      );
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes)) as List;
    return data.cast<Map<String, dynamic>>();
  }

  /// GET /proyectos/{idProyecto} → obtiene un proyecto.
  static Future<Map<String, dynamic>> getProyecto(int idProyecto) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/proyectos/$idProyecto'),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      throw Exception('Error al obtener el proyecto (${response.statusCode})');
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  /// POST /proyectos/ → crea un proyecto y devuelve el creado.
  static Future<Map<String, dynamic>> crearProyecto(
    Map<String, dynamic> body,
  ) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/proyectos/'),
      headers: _headers,
      body: jsonEncode(body),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Error al crear el proyecto (${response.statusCode})');
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  /// PUT /proyectos/{idProyecto} → actualiza y devuelve el proyecto.
  static Future<Map<String, dynamic>> actualizarProyecto(
    int idProyecto,
    Map<String, dynamic> body,
  ) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/proyectos/$idProyecto'),
      headers: _headers,
      body: jsonEncode(body),
    );
    if (response.statusCode != 200) {
      throw Exception(
        'Error al actualizar el proyecto (${response.statusCode})',
      );
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  /// DELETE /proyectos/{idProyecto} → elimina el proyecto.
  ///
  /// Lanza una [ApiException] con el [statusCode] si el backend responde con
  /// error (por ejemplo, 400 si el proyecto tiene tareas activas).
  static Future<void> eliminarProyecto(int idProyecto) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/proyectos/$idProyecto'),
      headers: _headers,
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw ApiException(response.statusCode);
    }
  }

  /// GET /usuarios/ → lista de usuarios (incluye idUsuario, nombreUsuario y
  /// apellidosUsuario, entre otros campos).
  static Future<List<Map<String, dynamic>>> getUsuarios() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/usuarios/'),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      throw Exception(
        'Error al obtener los usuarios (${response.statusCode})',
      );
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes)) as List;
    return data.cast<Map<String, dynamic>>();
  }

  /// POST /usuarios/ → crea un usuario y devuelve sus datos.
  static Future<Map<String, dynamic>> crearUsuario(
    Map<String, dynamic> body,
  ) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/usuarios/'),
      headers: _headers,
      body: jsonEncode(body),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Error al crear el usuario (${response.statusCode})');
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  /// PUT /usuarios/{idUsuario} → actualiza y devuelve los datos del usuario.
  static Future<Map<String, dynamic>> actualizarUsuario(
    int idUsuario,
    Map<String, dynamic> body,
  ) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/usuarios/$idUsuario'),
      headers: _headers,
      body: jsonEncode(body),
    );
    if (response.statusCode != 200) {
      throw Exception(
        'Error al actualizar el usuario (${response.statusCode})',
      );
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  /// DELETE /usuarios/{idUsuario} → elimina el usuario.
  ///
  /// Si se indica [reasignarA], las tareas del usuario se reasignan a ese
  /// usuario mediante el query param `?reasignar_a={reasignarA}`; en caso
  /// contrario se eliminan junto con el usuario.
  static Future<void> eliminarUsuario(int idUsuario, {int? reasignarA}) async {
    final uri = Uri.parse('$_baseUrl/usuarios/$idUsuario').replace(
      queryParameters: reasignarA != null
          ? {'reasignar_a': reasignarA.toString()}
          : null,
    );
    final response = await http.delete(uri, headers: _headers);
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Error al eliminar el usuario (${response.statusCode})');
    }
  }
}
