import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';
import '../services/other_services.dart';
import '../models/models.dart';
import '../config/app_config.dart';

enum ReservaStatus { idle, loading, success, error }

class ReservaProvider with ChangeNotifier {
  final FirestoreService _db = FirestoreService();
  final StorageService _storage = StorageService();
  final NotificationService _notif = NotificationService();

  ReservaStatus _status = ReservaStatus.idle;
  String? _error;
  String? _success;

  ReservaStatus get status => _status;
  String? get error => _error;
  String? get success => _success;
  bool get isLoading => _status == ReservaStatus.loading;

  // ── HORARIOS OCUPADOS (reservas + academia) ──
  Stream<List<String>> horariosOcupadosStream(String canchaId, DateTime fecha) {
    return _db.reservasCanchaFechaStream(canchaId, fecha).asyncMap((reservas) async {
      final ocupadas = <String>[];
      for (final r in reservas) {
        final inicio = int.parse(r.horaInicio.split(':')[0]);
        final fin = int.parse(r.horaFin.split(':')[0]);
        for (int h = inicio; h < fin; h++) {
          ocupadas.add('${h.toString().padLeft(2, '0')}:00');
        }
      }
      // Sumar horas bloqueadas por academia ese día de la semana
      final horasAcademia = await _db.horasAcademiaParaFecha(canchaId, fecha);
      ocupadas.addAll(horasAcademia);
      return ocupadas.toSet().toList();
    });
  }

  // ── CREAR RESERVA VÓLEY (automática) ──
  Future<bool> crearReservaVoley({
    required UserModel usuario,
    required CanchaModel cancha,
    required DateTime fecha,
    required String horaInicio,
    required int duracion,
  }) async {
    _setLoading();
    try {
      if (_excedeHorarioCierre(horaInicio, duracion)) {
        _setError('El local cierra a las 23:00. Elige menos horas o un horario más temprano');
        return false;
      }
      if (_esHorarioPasado(fecha, horaInicio)) {
        _setError('No puedes reservar un horario que ya pasó');
        return false;
      }
      final horaFin = _calcHoraFin(horaInicio, duracion);
      final disponible = await _db.isHorarioDisponible(cancha.id, fecha, horaInicio, horaFin);
      if (!disponible) {
        _setError('El horario ya no está disponible');
        return false;
      }
      final horasAcademia = await _db.horasAcademiaParaFecha(cancha.id, fecha);
      for (int i = 0; i < duracion; i++) {
        final h = int.parse(horaInicio.split(':')[0]) + i;
        final horaStr = '${h.toString().padLeft(2, '0')}:00';
        if (horasAcademia.contains(horaStr)) {
          _setError('El horario ya no está disponible');
          return false;
        }
      }

      final reserva = ReservaModel(
        id: '',
        usuarioId: usuario.id,
        usuarioNombre: usuario.nombre,
        usuarioTelefono: usuario.telefono,
        canchaId: cancha.id,
        canchaNombre: cancha.nombre,
        canchaTipo: cancha.tipo,
        fecha: fecha,
        horaInicio: horaInicio,
        horaFin: horaFin,
        precioTotal: cancha.calcularPrecioTotal(horaInicio, duracion),
        estado: AppConstants.estadoConfirmada,
        tipoReserva: AppConstants.tipoApp,
      );

      await _db.crearReserva(reserva);

      // Notificar a admins
      await _notif.notificarNuevaReservaVoley(
        clienteNombre: usuario.nombre,
        canchaNombre: cancha.nombre,
        horaInicio: horaInicio,
        fecha: '${fecha.day}/${fecha.month}/${fecha.year}',
      );

      _setSuccess('¡Reserva confirmada!');
      return true;
    } catch (e) {
      _setError('Error al crear la reserva');
      return false;
    }
  }

  // ── CREAR RESERVA FÚTBOL (pendiente de pago) ──
  Future<String?> crearReservaFutbol({
    required UserModel usuario,
    required CanchaModel cancha,
    required DateTime fecha,
    required String horaInicio,
    required int duracion,
  }) async {
    _setLoading();
    try {
      if (_excedeHorarioCierre(horaInicio, duracion)) {
        _setError('El local cierra a las 23:00. Elige menos horas o un horario más temprano');
        return null;
      }
      if (_esHorarioPasado(fecha, horaInicio)) {
        _setError('No puedes reservar un horario que ya pasó');
        return null;
      }
      
      final horaFin = _calcHoraFin(horaInicio, duracion);
      final disponible = await _db.isHorarioDisponible(cancha.id, fecha, horaInicio, horaFin);
      if (!disponible) {
        _setError('El horario ya no está disponible');
        return null;
      }
      final horasAcademia = await _db.horasAcademiaParaFecha(cancha.id, fecha);
      for (int i = 0; i < duracion; i++) {
        final h = int.parse(horaInicio.split(':')[0]) + i;
        final horaStr = '${h.toString().padLeft(2, '0')}:00';
        if (horasAcademia.contains(horaStr)) {
          _setError('El horario ya no está disponible');
          return null;
        }
      }

      final reserva = ReservaModel(
        id: '',
        usuarioId: usuario.id,
        usuarioNombre: usuario.nombre,
        usuarioTelefono: usuario.telefono,
        canchaId: cancha.id,
        canchaNombre: cancha.nombre,
        canchaTipo: cancha.tipo,
        fecha: fecha,
        horaInicio: horaInicio,
        horaFin: horaFin,
        precioTotal: cancha.calcularPrecioTotal(horaInicio, duracion),
        estado: AppConstants.estadoPendiente,
        tipoReserva: AppConstants.tipoApp,
      );

      final reservaId = await _db.crearReserva(reserva);
      _status = ReservaStatus.success;
      notifyListeners();
      return reservaId;
    } catch (e) {
      _setError('Error al crear la reserva');
      return null;
    }
  }

  // ── SUBIR COMPROBANTE ──
  Future<bool> subirComprobante(
    String reservaId,
    File imagen,
    UserModel usuario, {
    String? canchaNombre,
    String? horaInicio,
    String? fecha,
  }) async {
    _setLoading();
    try {
      final url = await _storage.uploadComprobante(imagen, reservaId);
      await _db.actualizarComprobante(reservaId, url);

      // Notificar a admins con los datos reales de la reserva
      await _notif.notificarNuevaReservaFutbol(
        clienteNombre: usuario.nombre,
        horaInicio: horaInicio ?? '',
        fecha: fecha ?? '',
      );

      _setSuccess('Comprobante enviado. Esperando confirmación.');
      return true;
    } catch (e) {
      _setError('Error al subir el comprobante');
      return false;
    }
  }

  // ── CANCELAR RESERVA ──
  Future<bool> cancelarReserva(ReservaModel reserva) async {
    _setLoading();
    try {
      await _db.actualizarEstadoReserva(reserva.id, AppConstants.estadoCancelada);

      await _notif.notificarReservaCancelada(
        clienteNombre: reserva.usuarioNombre,
        canchaNombre: reserva.canchaNombre,
        horaInicio: reserva.horaInicio,
        fecha: '${reserva.fecha.day}/${reserva.fecha.month}/${reserva.fecha.year}',
      );

      _setSuccess('Reserva cancelada');
      return true;
    } catch (e) {
      _setError('Error al cancelar');
      return false;
    }
  }

  // ── ACEPTAR/RECHAZAR (admin) ──
  Future<bool> aceptarReserva(ReservaModel reserva, String adminNombre) async {
    _setLoading();
    try {
      await _db.actualizarEstadoReserva(
        reserva.id,
        AppConstants.estadoConfirmada,
        procesadoPor: adminNombre,
      );

      final cliente = await _db.getUser(reserva.usuarioId);
      if (cliente?.fcmToken != null) {
        await _notif.notificarEstadoReserva(
          clienteToken: cliente!.fcmToken!,
          estado: 'confirmada',
          canchaNombre: reserva.canchaNombre,
          horaInicio: reserva.horaInicio,
        );
      }

      // Avisar a los demás admins que la reserva de fútbol fue confirmada
      await _notif.notificarReservaConfirmadaAdmins(
        adminQueConfirmo: adminNombre,
        clienteNombre: reserva.usuarioNombre,
        canchaNombre: reserva.canchaNombre,
        horaInicio: reserva.horaInicio,
        fecha: '${reserva.fecha.day}/${reserva.fecha.month}/${reserva.fecha.year}',
      );

      _setSuccess('Reserva confirmada');
      return true;
    } catch (e) {
      _setError('Error al confirmar');
      return false;
    }
  }

  Future<bool> rechazarReserva(ReservaModel reserva, String motivo, String adminNombre) async {
    _setLoading();
    try {
      await _db.actualizarEstadoReserva(
        reserva.id,
        AppConstants.estadoRechazada,
        motivoRechazo: motivo,
        procesadoPor: adminNombre,
      );

      final cliente = await _db.getUser(reserva.usuarioId);
      if (cliente?.fcmToken != null) {
        await _notif.notificarEstadoReserva(
          clienteToken: cliente!.fcmToken!,
          estado: 'rechazada',
          canchaNombre: reserva.canchaNombre,
          horaInicio: reserva.horaInicio,
          motivo: motivo,
        );
      }

      _setSuccess('Reserva rechazada');
      return true;
    } catch (e) {
      _setError('Error al rechazar');
      return false;
    }
  }

  // ── RESERVA MANUAL (encargado/admin) ──
  Future<bool> crearReservaManual({
    required CanchaModel cancha,
    required DateTime fecha,
    required String horaInicio,
    required int duracion,
    required String nombreCliente,
    required String telefonoCliente,
    required String creadoPorId,
    required String creadoPorNombre,
    String? notas,
  }) async {
    _setLoading();
    try {
      if (_excedeHorarioCierre(horaInicio, duracion)) {
        _setError('El local cierra a las 23:00. Elige menos horas o un horario más temprano');
        return false;
      }
      final horaFin = _calcHoraFin(horaInicio, duracion);
      final disponible = await _db.isHorarioDisponible(cancha.id, fecha, horaInicio, horaFin);
      if (!disponible) {
        _setError('El horario ya no está disponible');
        return false;
      }

      final reserva = ReservaModel(
        id: '',
        usuarioId: creadoPorId,
        usuarioNombre: nombreCliente,
        usuarioTelefono: telefonoCliente,
        canchaId: cancha.id,
        canchaNombre: cancha.nombre,
        canchaTipo: cancha.tipo,
        fecha: fecha,
        horaInicio: horaInicio,
        horaFin: horaFin,
        precioTotal: cancha.calcularPrecioTotal(horaInicio, duracion),
        estado: AppConstants.estadoConfirmada,
        tipoReserva: AppConstants.tipoManual,
        procesadoPor: creadoPorNombre,
        notasEncargado: notas,
      );

      await _db.crearReserva(reserva);
      _setSuccess('Reserva manual creada');
      return true;
    } catch (e) {
      _setError('Error al crear reserva manual');
      return false;
    }
  }

  // ── EDITAR RESERVA (admin) ──
  Future<bool> editarReserva({
    required ReservaModel reserva,
    required DateTime nuevaFecha,
    required String nuevaHoraInicio,
    required int nuevaDuracion,
    required CanchaModel cancha,
  }) async {
    _setLoading();
    try {
      if (_excedeHorarioCierre(nuevaHoraInicio, nuevaDuracion)) {
        _setError('El local cierra a las 23:00. Elige menos horas o un horario más temprano');
        return false;
      }
      final nuevaHoraFin = _calcHoraFin(nuevaHoraInicio, nuevaDuracion);

      // Verificar disponibilidad excluyendo la propia reserva que se está editando
      final disponible = await _db.isHorarioDisponibleExcluyendo(
        cancha.id, nuevaFecha, nuevaHoraInicio, nuevaHoraFin, reserva.id,
      );
      if (!disponible) {
        _setError('El nuevo horario ya está ocupado');
        return false;
      }

      await _db.actualizarReserva(reserva.id, {
        'fecha': Timestamp.fromDate(nuevaFecha),
        'horaInicio': nuevaHoraInicio,
        'horaFin': nuevaHoraFin,
        'precioTotal': cancha.calcularPrecioTotal(nuevaHoraInicio, nuevaDuracion),
      });

      _setSuccess('Reserva editada correctamente');
      return true;
    } catch (e) {
      _setError('Error al editar la reserva');
      return false;
    }
  }

  // ── ELIMINAR RESERVA (admin) ──
  Future<bool> eliminarReserva(String reservaId) async {
    _setLoading();
    try {
      await _db.eliminarReserva(reservaId);
      _setSuccess('Reserva eliminada');
      return true;
    } catch (e) {
      _setError('Error al eliminar la reserva');
      return false;
    }
  }

  String _calcHoraFin(String horaInicio, int duracion) {
    final h = int.parse(horaInicio.split(':')[0]) + duracion;
    return '${h.toString().padLeft(2, '0')}:00';
  }

  /// Valida que la reserva no exceda el horario de cierre (23:00)
  bool _excedeHorarioCierre(String horaInicio, int duracion) {
    final horaFinInt = int.parse(horaInicio.split(':')[0]) + duracion;
    return horaFinInt > 23;
  }

  /// Valida que la hora seleccionada no sea en el pasado (solo aplica si la fecha es hoy)
  bool _esHorarioPasado(DateTime fecha, String horaInicio) {
    final ahora = DateTime.now();
    final esHoy = fecha.year == ahora.year && fecha.month == ahora.month && fecha.day == ahora.day;
    if (!esHoy) return false;

    final horaInt = int.parse(horaInicio.split(':')[0]);
    final minInt = int.parse(horaInicio.split(':')[1]);
    final horaSeleccionada = DateTime(fecha.year, fecha.month, fecha.day, horaInt, minInt);
    return horaSeleccionada.isBefore(ahora);
  }

  void _setLoading() {
    _status = ReservaStatus.loading;
    _error = null;
    _success = null;
    notifyListeners();
  }

  void _setError(String msg) {
    _status = ReservaStatus.error;
    _error = msg;
    notifyListeners();
  }

  void _setSuccess(String msg) {
    _status = ReservaStatus.success;
    _success = msg;
    notifyListeners();
  }

  void clear() {
    _status = ReservaStatus.idle;
    _error = null;
    _success = null;
    notifyListeners();
  }
}
