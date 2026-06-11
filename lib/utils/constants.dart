import 'package:flutter/material.dart';

/// Paleta de colores corporativa de TaskFlow.
///
/// Centraliza todos los colores de la app para mantener consistencia visual
/// y facilitar futuros cambios de tema.
class AppColors {
  AppColors._();

  /// Azul primario — botones principales, enlaces y elementos destacados.
  static const Color primary = Color(0xFF2563EB);

  /// Azul oscuro — encabezados, textos sobre fondos claros y contraste fuerte.
  static const Color dark = Color(0xFF1E3A5F);

  /// Azul medio — estados hover, acentos secundarios.
  static const Color medium = Color(0xFF3B82F6);

  /// Azul claro — bordes, fondos sutiles y elementos deshabilitados.
  static const Color light = Color(0xFF93C5FD);

  /// Fondo general de las pantallas.
  static const Color background = Color(0xFFEFF6FF);

  /// Verde — mensajes y estados de éxito.
  static const Color success = Color(0xFF22C55E);

  /// Ámbar — advertencias y avisos.
  static const Color warning = Color(0xFFF59E0B);

  /// Rojo — errores y acciones destructivas.
  static const Color error = Color(0xFFEF4444);

  /// Gris azulado — textos secundarios, hints y subtítulos.
  static const Color textSecondary = Color(0xFF64748B);
}

/// Constantes generales de la app.
class AppStrings {
  AppStrings._();

  static const String appName = 'TaskFlow';
}

/// Utilidades de formato de fechas para la capa de presentación.
///
/// El backend envía y recibe siempre fechas en formato ISO `yyyy-MM-dd`. La
/// interfaz, en cambio, debe mostrarlas siempre en formato español
/// `dd/MM/yyyy` (ej: 27/05/2026, nunca 2026-05-27). La conversión se hace aquí,
/// justo antes de pintar el dato.
class AppFecha {
  AppFecha._();

  /// Formatea un [DateTime] como `dd/MM/yyyy`.
  static String formatear(DateTime fecha) {
    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');
    return '$dia/$mes/${fecha.year}';
  }

  /// Convierte una fecha del backend en formato ISO (`yyyy-MM-dd`) al formato
  /// español `dd/MM/yyyy`.
  ///
  /// Si [fechaIso] es nula o vacía devuelve cadena vacía; si no se puede
  /// interpretar como fecha, devuelve el texto original sin tocarlo para no
  /// romper la interfaz.
  static String mostrar(String? fechaIso) {
    if (fechaIso == null || fechaIso.trim().isEmpty) return '';
    final fecha = DateTime.tryParse(fechaIso.trim());
    if (fecha == null) return fechaIso;
    return formatear(fecha);
  }
}
