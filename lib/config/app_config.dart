import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ─────────────────────────── CONSTANTS ───────────────────────────
class AppConstants {
  // Colecciones Firestore
  static const String colUsuarios = 'usuarios';
  static const String colCanchas = 'canchas';
  static const String colReservas = 'reservas';
  static const String colConfig = 'configuracion';
  static const String colDiasBloqueados = 'dias_bloqueados';
  static const String colHorariosAcademia = 'horarios_academia';

  // Roles (solo 2: admin y cliente)
  static const String rolAdmin = 'admin';
  static const String rolCliente = 'cliente';

  // Estados reserva
  static const String estadoPendiente = 'pendiente';
  static const String estadoConfirmada = 'confirmada';
  static const String estadoRechazada = 'rechazada';
  static const String estadoCancelada = 'cancelada';
  static const String estadoFinalizada = 'finalizada';

  // Tipos de reserva
  static const String tipoApp = 'app';
  static const String tipoManual = 'manual';

  // Tipos cancha
  static const String tipoFutbol = 'futbol';
  static const String tipoVoley = 'voley';

  // Horarios
  static const List<String> horarios = [
    '07:00','08:00','09:00','10:00','11:00','12:00',
    '13:00','14:00','15:00','16:00','17:00','18:00',
    '19:00','20:00','21:00','22:00',
  ];

  static const List<int> duraciones = [1, 2, 3];

  // Config doc ID
  static const String configDocId = 'general';

  // Horas mínimas para cancelar vóley
  static const int horasMinCancelacion = 3;

  // Adelanto fútbol
  static const double adelantoFutbol = 10.0;
}

// ─────────────────────────── ROUTES ───────────────────────────
class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';

  // Cliente
  static const String homeCliente = '/home-cliente';
  static const String misReservas = '/mis-reservas';
  static const String perfilCliente = '/perfil-cliente';
  static const String subirComprobante = '/subir-comprobante';

  // Admin
  static const String homeAdmin = '/home-admin';
  static const String gestionCanchas = '/gestion-canchas';
  static const String gestionUsuarios = '/gestion-usuarios';
  static const String configuracion = '/configuracion';
  static const String reportes = '/reportes';

  // Encargado + Admin compartidas
  static const String panelReservas = '/panel-reservas';
  static const String crearReservaManual = '/crear-reserva-manual';
  static const String bloquearDias = '/bloquear-dias';
  static const String detalleReserva = '/detalle-reserva';
}

// ─────────────────────────── THEME ───────────────────────────
class AppTheme {
  static const Color primary = Color(0xFF1B5E20);
  static const Color primaryLight = Color(0xFF4CAF50);
  static const Color primaryDark = Color(0xFF003300);
  static const Color secondary = Color(0xFFFFA000);
  static const Color error = Color(0xFFD32F2F);
  static const Color success = Color(0xFF388E3C);
  static const Color warning = Color(0xFFF57C00);
  static const Color surface = Color(0xFFF5F5F5);

  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: secondary,
        error: error,
        surface: surface,
      ),
      textTheme: GoogleFonts.poppinsTextTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.poppins(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(double.infinity, 52),
          side: const BorderSide(color: primary, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.grey.shade100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: error),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}
