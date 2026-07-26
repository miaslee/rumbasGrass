import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────── USER MODEL ───────────────────────────
class UserModel {
  final String id;
  final String nombre;
  final String email;
  final String telefono;
  final String rol;
  final DateTime fechaRegistro;
  final String? fcmToken;
  final bool activo;

  UserModel({
    required this.id,
    required this.nombre,
    required this.email,
    required this.telefono,
    required this.rol,
    required this.fechaRegistro,
    this.fcmToken,
    this.activo = true,
  });

  factory UserModel.fromMap(Map<String, dynamic> map, String id) {
    return UserModel(
      id: id,
      nombre: map['nombre'] ?? '',
      email: map['email'] ?? '',
      telefono: map['telefono'] ?? '',
      rol: map['rol'] ?? 'cliente',
      fechaRegistro: (map['fechaRegistro'] as Timestamp?)?.toDate() ?? DateTime.now(),
      fcmToken: map['fcmToken'],
      activo: map['activo'] ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
    'nombre': nombre,
    'email': email,
    'telefono': telefono,
    'rol': rol,
    'fechaRegistro': Timestamp.fromDate(fechaRegistro),
    'fcmToken': fcmToken,
    'activo': activo,
  };

  bool get isAdmin => rol == 'admin';
  bool get isCliente => rol == 'cliente';
  bool get canManage => rol == 'admin';

  UserModel copyWith({String? rol, String? fcmToken, bool? activo}) => UserModel(
    id: id, nombre: nombre, email: email, telefono: telefono,
    rol: rol ?? this.rol,
    fechaRegistro: fechaRegistro,
    fcmToken: fcmToken ?? this.fcmToken,
    activo: activo ?? this.activo,
  );
}

// ─────────────────────────── CANCHA MODEL ───────────────────────────
class CanchaModel {
  final String id;
  final String nombre;
  final String tipo;
  final double precioHoraDiurno;  // antes de las 18:00
  final double precioHoraNocturno; // desde las 18:00
  final bool activa;
  final String? descripcion;
  final int orden;

  CanchaModel({
    required this.id,
    required this.nombre,
    required this.tipo,
    required this.precioHoraDiurno,
    required this.precioHoraNocturno,
    required this.activa,
    this.descripcion,
    this.orden = 0,
  });

  factory CanchaModel.fromMap(Map<String, dynamic> map, String id) {
    return CanchaModel(
      id: id,
      nombre: map['nombre'] ?? '',
      tipo: map['tipo'] ?? '',
      precioHoraDiurno: (map['precioHoraDiurno'] ?? map['precioHora'] ?? 0).toDouble(),
      precioHoraNocturno: (map['precioHoraNocturno'] ?? map['precioHora'] ?? 0).toDouble(),
      activa: map['activa'] ?? true,
      descripcion: map['descripcion'],
      orden: map['orden'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
    'nombre': nombre,
    'tipo': tipo,
    'precioHoraDiurno': precioHoraDiurno,
    'precioHoraNocturno': precioHoraNocturno,
    'activa': activa,
    'descripcion': descripcion,
    'orden': orden,
  };

  bool get isFutbol => tipo == 'futbol';
  bool get isVoley => tipo == 'voley';

  String get emoji => isFutbol ? '⚽' : '🏐';
  String get tipoLabel => isFutbol ? 'Fútbol' : 'Vóley';

  /// Precio de una hora específica según la franja horaria (18:00 es el corte)
  double precioParaHora(String hora) {
    final h = int.parse(hora.split(':')[0]);
    return h >= 18 ? precioHoraNocturno : precioHoraDiurno;
  }

  /// Calcula el precio total sumando cada hora individual según su franja
  double calcularPrecioTotal(String horaInicio, int duracion) {
    double total = 0;
    final hInicio = int.parse(horaInicio.split(':')[0]);
    for (int i = 0; i < duracion; i++) {
      final h = hInicio + i;
      final horaStr = '${h.toString().padLeft(2, '0')}:00';
      total += precioParaHora(horaStr);
    }
    return total;
  }
}

// ─────────────────────────── RESERVA MODEL ───────────────────────────
class ReservaModel {
  final String id;
  final String usuarioId;
  final String usuarioNombre;
  final String usuarioTelefono;
  final String canchaId;
  final String canchaNombre;
  final String canchaTipo;
  final DateTime fecha;
  final String horaInicio;
  final String horaFin;
  final double precioTotal;
  final String estado;
  final String tipoReserva;
  final String? comprobanteUrl;
  final String? motivoRechazo;
  final String? procesadoPor;
  final DateTime? creadoEn;
  final String? notasEncargado;

  ReservaModel({
    required this.id,
    required this.usuarioId,
    required this.usuarioNombre,
    required this.usuarioTelefono,
    required this.canchaId,
    required this.canchaNombre,
    required this.canchaTipo,
    required this.fecha,
    required this.horaInicio,
    required this.horaFin,
    required this.precioTotal,
    required this.estado,
    required this.tipoReserva,
    this.comprobanteUrl,
    this.motivoRechazo,
    this.procesadoPor,
    this.creadoEn,
    this.notasEncargado,
  });

  factory ReservaModel.fromMap(Map<String, dynamic> map, String id) {
    return ReservaModel(
      id: id,
      usuarioId: map['usuarioId'] ?? '',
      usuarioNombre: map['usuarioNombre'] ?? '',
      usuarioTelefono: map['usuarioTelefono'] ?? '',
      canchaId: map['canchaId'] ?? '',
      canchaNombre: map['canchaNombre'] ?? '',
      canchaTipo: map['canchaTipo'] ?? '',
      fecha: (map['fecha'] as Timestamp?)?.toDate() ?? DateTime.now(),
      horaInicio: map['horaInicio'] ?? '',
      horaFin: map['horaFin'] ?? '',
      precioTotal: (map['precioTotal'] ?? 0).toDouble(),
      estado: map['estado'] ?? 'pendiente',
      tipoReserva: map['tipoReserva'] ?? 'app',
      comprobanteUrl: map['comprobanteUrl'],
      motivoRechazo: map['motivoRechazo'],
      procesadoPor: map['procesadoPor'],
      creadoEn: (map['creadoEn'] as Timestamp?)?.toDate(),
      notasEncargado: map['notasEncargado'],
    );
  }

  Map<String, dynamic> toMap() => {
    'usuarioId': usuarioId,
    'usuarioNombre': usuarioNombre,
    'usuarioTelefono': usuarioTelefono,
    'canchaId': canchaId,
    'canchaNombre': canchaNombre,
    'canchaTipo': canchaTipo,
    'fecha': Timestamp.fromDate(DateTime(fecha.year, fecha.month, fecha.day)),
    'horaInicio': horaInicio,
    'horaFin': horaFin,
    'precioTotal': precioTotal,
    'estado': estado,
    'tipoReserva': tipoReserva,
    'comprobanteUrl': comprobanteUrl,
    'motivoRechazo': motivoRechazo,
    'procesadoPor': procesadoPor,
    'creadoEn': FieldValue.serverTimestamp(),
    'notasEncargado': notasEncargado,
  };

  bool get isFutbol => canchaTipo == 'futbol';
  bool get isPendiente => estado == 'pendiente';
  bool get isConfirmada => estado == 'confirmada';
  bool get isCancelada => estado == 'cancelada';
  bool get isRechazada => estado == 'rechazada';
  bool get isFinalizada => estado == 'finalizada';
  bool get isManual => tipoReserva == 'manual';

  bool get puedeCancel {
    final ahora = DateTime.now();
    final horaInicioInt = int.parse(horaInicio.split(':')[0]);
    final fechaHoraInicio = DateTime(fecha.year, fecha.month, fecha.day, horaInicioInt);
    return fechaHoraInicio.difference(ahora).inHours >= 3 && !isCancelada && !isRechazada;
  }

  bool get isProxima {
    final ahora = DateTime.now();
    final horaInicioInt = int.parse(horaInicio.split(':')[0]);
    final fechaHoraInicio = DateTime(fecha.year, fecha.month, fecha.day, horaInicioInt);
    return fechaHoraInicio.isAfter(ahora) && !isCancelada && !isRechazada;
  }

  ReservaModel copyWith({
    String? estado,
    String? comprobanteUrl,
    String? motivoRechazo,
    String? procesadoPor,
  }) => ReservaModel(
    id: id, usuarioId: usuarioId, usuarioNombre: usuarioNombre,
    usuarioTelefono: usuarioTelefono, canchaId: canchaId,
    canchaNombre: canchaNombre, canchaTipo: canchaTipo,
    fecha: fecha, horaInicio: horaInicio, horaFin: horaFin,
    precioTotal: precioTotal, tipoReserva: tipoReserva,
    creadoEn: creadoEn, notasEncargado: notasEncargado,
    estado: estado ?? this.estado,
    comprobanteUrl: comprobanteUrl ?? this.comprobanteUrl,
    motivoRechazo: motivoRechazo ?? this.motivoRechazo,
    procesadoPor: procesadoPor ?? this.procesadoPor,
  );
}

// ─────────────────────────── CONFIG MODEL ───────────────────────────
class ConfigModel {
  final String numeroYape;
  final String nombreYape;
  final double adelantoFutbol;
  final String horaApertura;
  final String horaCierre;
  final bool localAbierto;
  final String? mensajeCierre;

  ConfigModel({
    required this.numeroYape,
    required this.nombreYape,
    required this.adelantoFutbol,
    required this.horaApertura,
    required this.horaCierre,
    required this.localAbierto,
    this.mensajeCierre,
  });

  factory ConfigModel.fromMap(Map<String, dynamic> map) {
    return ConfigModel(
      numeroYape: map['numeroYape'] ?? '927931265',
      nombreYape: map['nombreYape'] ?? 'Rumbas Grass',
      adelantoFutbol: (map['adelantoFutbol'] ?? 10).toDouble(),
      horaApertura: map['horaApertura'] ?? '07:00',
      horaCierre: map['horaCierre'] ?? '22:00',
      localAbierto: map['localAbierto'] ?? true,
      mensajeCierre: map['mensajeCierre'],
    );
  }

  Map<String, dynamic> toMap() => {
    'numeroYape': numeroYape,
    'nombreYape': nombreYape,
    'adelantoFutbol': adelantoFutbol,
    'horaApertura': horaApertura,
    'horaCierre': horaCierre,
    'localAbierto': localAbierto,
    'mensajeCierre': mensajeCierre,
  };

  static ConfigModel get defaultConfig => ConfigModel(
    numeroYape: '927931265',
    nombreYape: 'Rumbas Grass',
    adelantoFutbol: 10,
    horaApertura: '07:00',
    horaCierre: '22:00',
    localAbierto: true,
  );
}

// ─────────────────────────── DIA BLOQUEADO MODEL ───────────────────────────
class DiaBloqueadoModel {
  final String id;
  final DateTime fecha;
  final String motivo;
  final String? horaInicio;
  final String? horaFin;
  final bool diaCompleto;
  final String creadoPor;

  DiaBloqueadoModel({
    required this.id,
    required this.fecha,
    required this.motivo,
    this.horaInicio,
    this.horaFin,
    required this.diaCompleto,
    required this.creadoPor,
  });

  factory DiaBloqueadoModel.fromMap(Map<String, dynamic> map, String id) {
    return DiaBloqueadoModel(
      id: id,
      fecha: (map['fecha'] as Timestamp?)?.toDate() ?? DateTime.now(),
      motivo: map['motivo'] ?? '',
      horaInicio: map['horaInicio'],
      horaFin: map['horaFin'],
      diaCompleto: map['diaCompleto'] ?? true,
      creadoPor: map['creadoPor'] ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    'fecha': Timestamp.fromDate(fecha),
    'motivo': motivo,
    'horaInicio': horaInicio,
    'horaFin': horaFin,
    'diaCompleto': diaCompleto,
    'creadoPor': creadoPor,
  };
}

// ─────────────────────────── HORARIO ACADEMIA (recurrente semanal) ───────────────────────────
class HorarioAcademiaModel {
  final String id;
  final String canchaId;
  final String canchaNombre;
  final int diaSemana; // 1=Lunes ... 7=Domingo (DateTime.weekday)
  final String horaInicio;
  final String horaFin;
  final String nombreAcademia;
  final bool activo;

  HorarioAcademiaModel({
    required this.id,
    required this.canchaId,
    required this.canchaNombre,
    required this.diaSemana,
    required this.horaInicio,
    required this.horaFin,
    required this.nombreAcademia,
    this.activo = true,
  });

  factory HorarioAcademiaModel.fromMap(Map<String, dynamic> map, String id) {
    return HorarioAcademiaModel(
      id: id,
      canchaId: map['canchaId'] ?? '',
      canchaNombre: map['canchaNombre'] ?? '',
      diaSemana: map['diaSemana'] ?? 1,
      horaInicio: map['horaInicio'] ?? '',
      horaFin: map['horaFin'] ?? '',
      nombreAcademia: map['nombreAcademia'] ?? '',
      activo: map['activo'] ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
    'canchaId': canchaId,
    'canchaNombre': canchaNombre,
    'diaSemana': diaSemana,
    'horaInicio': horaInicio,
    'horaFin': horaFin,
    'nombreAcademia': nombreAcademia,
    'activo': activo,
  };

  static const List<String> diasSemana = ['', 'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];

  String get diaSemanaLabel => diasSemana[diaSemana];

  /// Lista de horas individuales que cubre este bloque (ej: 16:00-18:00 -> ['16:00','17:00'])
  List<String> get horasQueCubre {
    final inicio = int.parse(horaInicio.split(':')[0]);
    final fin = int.parse(horaFin.split(':')[0]);
    final horas = <String>[];
    for (int h = inicio; h < fin; h++) {
      horas.add('${h.toString().padLeft(2, '0')}:00');
    }
    return horas;
  }
}
