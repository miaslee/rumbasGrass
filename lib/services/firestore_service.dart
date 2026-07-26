import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';
import '../config/app_config.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── USUARIOS ──
  Future<UserModel?> getUser(String uid) async {
    final doc = await _db.collection(AppConstants.colUsuarios).doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromMap(doc.data()!, doc.id);
  }

  Future<void> createUser(UserModel user) async {
    await _db.collection(AppConstants.colUsuarios).doc(user.id).set(user.toMap());
  }

  Future<void> updateUserToken(String uid, String token) async {
    await _db.collection(AppConstants.colUsuarios).doc(uid).update({'fcmToken': token});
  }

  Future<void> updateUserRol(String uid, String rol) async {
    await _db.collection(AppConstants.colUsuarios).doc(uid).update({'rol': rol});
  }

  Future<void> toggleUserActivo(String uid, bool activo) async {
    await _db.collection(AppConstants.colUsuarios).doc(uid).update({'activo': activo});
  }

  Stream<List<UserModel>> getAllUsersStream() {
    return _db.collection(AppConstants.colUsuarios)
        .orderBy('fechaRegistro', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => UserModel.fromMap(d.data(), d.id)).toList());
  }

  Stream<List<UserModel>> getEncargadosAdminsStream() {
    return _db.collection(AppConstants.colUsuarios)
        .where('rol', whereIn: ['admin', 'encargado'])
        .snapshots()
        .map((s) => s.docs.map((d) => UserModel.fromMap(d.data(), d.id)).toList());
  }

  // ── CANCHAS ──
  Stream<List<CanchaModel>> getCanchasStream() {
    return _db.collection(AppConstants.colCanchas)
        .orderBy('orden')
        .snapshots()
        .map((s) => s.docs.map((d) => CanchaModel.fromMap(d.data(), d.id)).toList());
  }

  Stream<List<CanchaModel>> getCanchasActivasStream() {
    return _db.collection(AppConstants.colCanchas)
        .where('activa', isEqualTo: true)
        .orderBy('orden')
        .snapshots()
        .map((s) => s.docs.map((d) => CanchaModel.fromMap(d.data(), d.id)).toList());
  }

  Future<void> updateCancha(String id, Map<String, dynamic> data) async {
    await _db.collection(AppConstants.colCanchas).doc(id).update(data);
  }

  Future<void> initCanchas() async {
    final canchas = [
      {'nombre': 'Fútbol 1', 'tipo': 'futbol', 'precioHoraDiurno': 25.0, 'precioHoraNocturno': 45.0, 'activa': true, 'descripcion': 'Cancha de grass sintético', 'orden': 0},
      {'nombre': 'Vóley 1', 'tipo': 'voley', 'precioHoraDiurno': 15.0, 'precioHoraNocturno': 20.0, 'activa': true, 'descripcion': 'Cancha de vóley', 'orden': 1},
      {'nombre': 'Vóley 2', 'tipo': 'voley', 'precioHoraDiurno': 15.0, 'precioHoraNocturno': 20.0, 'activa': true, 'descripcion': 'Cancha de vóley', 'orden': 2},
      {'nombre': 'Vóley 3', 'tipo': 'voley', 'precioHoraDiurno': 15.0, 'precioHoraNocturno': 20.0, 'activa': true, 'descripcion': 'Cancha de vóley', 'orden': 3},
    ];
    final batch = _db.batch();
    for (final c in canchas) {
      batch.set(_db.collection(AppConstants.colCanchas).doc(), c);
    }
    await batch.commit();
  }

  // ── HORARIOS ACADEMIA (recurrente semanal) ──
  Stream<List<HorarioAcademiaModel>> horariosAcademiaStream() {
    return _db.collection(AppConstants.colHorariosAcademia)
        .snapshots()
        .map((s) => s.docs.map((d) => HorarioAcademiaModel.fromMap(d.data(), d.id)).toList());
  }

  Stream<List<HorarioAcademiaModel>> horariosAcademiaCanchaStream(String canchaId) {
    return _db.collection(AppConstants.colHorariosAcademia)
        .where('canchaId', isEqualTo: canchaId)
        .where('activo', isEqualTo: true)
        .snapshots()
        .map((s) => s.docs.map((d) => HorarioAcademiaModel.fromMap(d.data(), d.id)).toList());
  }

  Future<void> crearHorarioAcademia(HorarioAcademiaModel horario) async {
    await _db.collection(AppConstants.colHorariosAcademia).add(horario.toMap());
  }

  Future<void> toggleHorarioAcademia(String id, bool activo) async {
    await _db.collection(AppConstants.colHorariosAcademia).doc(id).update({'activo': activo});
  }

  Future<void> eliminarHorarioAcademia(String id) async {
    await _db.collection(AppConstants.colHorariosAcademia).doc(id).delete();
  }

  /// Devuelve las horas bloqueadas por academia para una cancha en una fecha específica
  Future<List<String>> horasAcademiaParaFecha(String canchaId, DateTime fecha) async {
    final diaSemana = fecha.weekday; // 1=Lunes...7=Domingo
    final snap = await _db.collection(AppConstants.colHorariosAcademia)
        .where('canchaId', isEqualTo: canchaId)
        .where('diaSemana', isEqualTo: diaSemana)
        .where('activo', isEqualTo: true)
        .get();

    final horas = <String>[];
    for (final doc in snap.docs) {
      final h = HorarioAcademiaModel.fromMap(doc.data(), doc.id);
      horas.addAll(h.horasQueCubre);
    }
    return horas;
  }

  // ── RESERVAS ──
  Future<String> crearReserva(ReservaModel reserva) async {
    final ref = await _db.collection(AppConstants.colReservas).add(reserva.toMap());
    return ref.id;
  }

  Future<void> actualizarEstadoReserva(String id, String estado, {
    String? motivoRechazo,
    String? procesadoPor,
  }) async {
    final data = <String, dynamic>{'estado': estado};
    if (motivoRechazo != null) data['motivoRechazo'] = motivoRechazo;
    if (procesadoPor != null) data['procesadoPor'] = procesadoPor;
    await _db.collection(AppConstants.colReservas).doc(id).update(data);
  }

  Future<void> actualizarComprobante(String id, String url) async {
    await _db.collection(AppConstants.colReservas).doc(id).update({
      'comprobanteUrl': url,
      'estado': AppConstants.estadoPendiente,
    });
  }

  /// Actualiza campos arbitrarios de una reserva (usado para editar fecha/hora/precio)
  Future<void> actualizarReserva(String id, Map<String, dynamic> data) async {
    await _db.collection(AppConstants.colReservas).doc(id).update(data);
  }

  /// Elimina una reserva permanentemente (solo admin)
  Future<void> eliminarReserva(String id) async {
    await _db.collection(AppConstants.colReservas).doc(id).delete();
  }

  Stream<List<ReservaModel>> misReservasStream(String usuarioId) {
    return _db.collection(AppConstants.colReservas)
        .where('usuarioId', isEqualTo: usuarioId)
        .orderBy('fecha', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => ReservaModel.fromMap(d.data(), d.id)).toList());
  }

  Stream<List<ReservaModel>> reservasHoyStream() {
    final hoy = DateTime.now();
    final inicio = DateTime(hoy.year, hoy.month, hoy.day);
    final fin = DateTime(hoy.year, hoy.month, hoy.day, 23, 59, 59);
    return _db.collection(AppConstants.colReservas)
        .where('fecha', isGreaterThanOrEqualTo: Timestamp.fromDate(inicio))
        .where('fecha', isLessThanOrEqualTo: Timestamp.fromDate(fin))
        .orderBy('fecha')
        .snapshots()
        .map((s) => s.docs.map((d) => ReservaModel.fromMap(d.data(), d.id)).toList());
  }

  /// Reservas desde mañana en adelante (confirmadas y pendientes)
  Stream<List<ReservaModel>> reservasProximasStream() {
    final hoy = DateTime.now();
    // Desde mañana a las 00:00
    final manana = DateTime(hoy.year, hoy.month, hoy.day + 1);
    return _db.collection(AppConstants.colReservas)
        .where('fecha', isGreaterThanOrEqualTo: Timestamp.fromDate(manana))
        .where('estado', whereIn: [
          AppConstants.estadoPendiente,
          AppConstants.estadoConfirmada,
        ])
        .orderBy('fecha')
        .orderBy('horaInicio')
        .snapshots()
        .map((s) => s.docs.map((d) => ReservaModel.fromMap(d.data(), d.id)).toList());
  }

  Stream<List<ReservaModel>> reservasPendientesStream() {
    return _db.collection(AppConstants.colReservas)
        .where('estado', isEqualTo: AppConstants.estadoPendiente)
        .where('canchaTipo', isEqualTo: 'futbol')
        .orderBy('creadoEn', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => ReservaModel.fromMap(d.data(), d.id)).toList());
  }

  Stream<List<ReservaModel>> reservasCanchaFechaStream(String canchaId, DateTime fecha) {
    final inicio = DateTime(fecha.year, fecha.month, fecha.day);
    final fin = DateTime(fecha.year, fecha.month, fecha.day, 23, 59, 59);
    return _db.collection(AppConstants.colReservas)
        .where('canchaId', isEqualTo: canchaId)
        .where('fecha', isGreaterThanOrEqualTo: Timestamp.fromDate(inicio))
        .where('fecha', isLessThanOrEqualTo: Timestamp.fromDate(fin))
        .where('estado', whereIn: [AppConstants.estadoPendiente, AppConstants.estadoConfirmada])
        .snapshots()
        .map((s) => s.docs.map((d) => ReservaModel.fromMap(d.data(), d.id)).toList());
  }

  Future<bool> isHorarioDisponible(String canchaId, DateTime fecha, String horaInicio, String horaFin) async {
    final inicio = DateTime(fecha.year, fecha.month, fecha.day);
    final fin = DateTime(fecha.year, fecha.month, fecha.day, 23, 59, 59);
    final snap = await _db.collection(AppConstants.colReservas)
        .where('canchaId', isEqualTo: canchaId)
        .where('fecha', isGreaterThanOrEqualTo: Timestamp.fromDate(inicio))
        .where('fecha', isLessThanOrEqualTo: Timestamp.fromDate(fin))
        .where('estado', whereIn: [AppConstants.estadoPendiente, AppConstants.estadoConfirmada])
        .get();

    for (final doc in snap.docs) {
      final r = ReservaModel.fromMap(doc.data(), doc.id);
      if (_seSuperponen(horaInicio, horaFin, r.horaInicio, r.horaFin)) return false;
    }
    return true;
  }

  bool _seSuperponen(String i1, String f1, String i2, String f2) {
    int toMin(String h) {
      final p = h.split(':');
      return int.parse(p[0]) * 60 + int.parse(p[1]);
    }
    return toMin(i1) < toMin(f2) && toMin(f1) > toMin(i2);
  }

    /// Igual que isHorarioDisponible pero ignora una reserva específica (para edición)
  Future<bool> isHorarioDisponibleExcluyendo(
    String canchaId, DateTime fecha, String horaInicio, String horaFin, String reservaIdExcluir,
  ) async {
    final inicio = DateTime(fecha.year, fecha.month, fecha.day);
    final fin = DateTime(fecha.year, fecha.month, fecha.day, 23, 59, 59);
    final snap = await _db.collection(AppConstants.colReservas)
        .where('canchaId', isEqualTo: canchaId)
        .where('fecha', isGreaterThanOrEqualTo: Timestamp.fromDate(inicio))
        .where('fecha', isLessThanOrEqualTo: Timestamp.fromDate(fin))
        .where('estado', whereIn: [AppConstants.estadoPendiente, AppConstants.estadoConfirmada])
        .get();

    for (final doc in snap.docs) {
      if (doc.id == reservaIdExcluir) continue;
      final r = ReservaModel.fromMap(doc.data(), doc.id);
      if (_seSuperponen(horaInicio, horaFin, r.horaInicio, r.horaFin)) return false;
    }
    return true;
  }

  Future<void> finalizarReservasPasadas() async {
    final ahora = DateTime.now();
    final snap = await _db.collection(AppConstants.colReservas)
        .where('estado', isEqualTo: AppConstants.estadoConfirmada)
        .get();
    final batch = _db.batch();
    for (final doc in snap.docs) {
      final r = ReservaModel.fromMap(doc.data(), doc.id);
      final finInt = int.parse(r.horaFin.split(':')[0]);
      final fechaHoraFin = DateTime(r.fecha.year, r.fecha.month, r.fecha.day, finInt);
      if (fechaHoraFin.isBefore(ahora)) {
        batch.update(doc.reference, {'estado': AppConstants.estadoFinalizada});
      }
    }
    await batch.commit();
  }

  // ── CONFIGURACION ──
  Stream<ConfigModel> configStream() {
    return _db.collection(AppConstants.colConfig)
        .doc(AppConstants.configDocId)
        .snapshots()
        .map((d) => d.exists ? ConfigModel.fromMap(d.data()!) : ConfigModel.defaultConfig);
  }

  Future<void> updateConfig(Map<String, dynamic> data) async {
    await _db.collection(AppConstants.colConfig)
        .doc(AppConstants.configDocId)
        .set(data, SetOptions(merge: true));
  }

  Future<void> initConfig() async {
    final doc = await _db.collection(AppConstants.colConfig).doc(AppConstants.configDocId).get();
    if (!doc.exists) {
      await _db.collection(AppConstants.colConfig)
          .doc(AppConstants.configDocId)
          .set(ConfigModel.defaultConfig.toMap());
    }
  }

  // ── DIAS BLOQUEADOS ──
  Stream<List<DiaBloqueadoModel>> diasBloqueadosStream() {
    final ahora = DateTime.now();
    return _db.collection(AppConstants.colDiasBloqueados)
        .where('fecha', isGreaterThanOrEqualTo: Timestamp.fromDate(ahora))
        .snapshots()
        .map((s) => s.docs.map((d) => DiaBloqueadoModel.fromMap(d.data(), d.id)).toList());
  }

  Future<void> bloquearDia(DiaBloqueadoModel dia) async {
    await _db.collection(AppConstants.colDiasBloqueados).add(dia.toMap());
  }

  Future<void> desbloquearDia(String id) async {
    await _db.collection(AppConstants.colDiasBloqueados).doc(id).delete();
  }

  Future<bool> isDiaBloqueado(DateTime fecha) async {
    final inicio = DateTime(fecha.year, fecha.month, fecha.day);
    final fin = DateTime(fecha.year, fecha.month, fecha.day, 23, 59, 59);
    final snap = await _db.collection(AppConstants.colDiasBloqueados)
        .where('fecha', isGreaterThanOrEqualTo: Timestamp.fromDate(inicio))
        .where('fecha', isLessThanOrEqualTo: Timestamp.fromDate(fin))
        .where('diaCompleto', isEqualTo: true)
        .get();
    return snap.docs.isNotEmpty;
  }
}
