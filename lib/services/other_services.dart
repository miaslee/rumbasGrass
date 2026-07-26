import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../config/app_config.dart';

// ─────────────────────────── STORAGE ───────────────────────────
class StorageService {
  static const String _uploadUrl = 'https://devmiasx.com/upload.php';
  static const String _fotosUrl = 'https://devmiasx.com/fotos/';

  Future<String> uploadComprobante(File file, String reservaId) async {
    try {
      final bytes = await _compressImage(file);

      final request = http.Request('POST', Uri.parse(_uploadUrl));
      request.headers['Content-Type'] = 'image/jpeg';
      request.bodyBytes = bytes;

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (!response.statusCode.toString().startsWith('2')) {
        throw Exception('Error del servidor: ${response.statusCode}');
      }

      final fileName = _parseFileName(response.body);
      if (fileName == null) {
        throw Exception('Respuesta inesperada: ${response.body}');
      }

      return '$_fotosUrl$fileName';
    } catch (e) {
      throw Exception('Error al subir imagen: $e');
    }
  }

  Future<Uint8List> _compressImage(File file) async {
    final bytes = await file.readAsBytes();
    img.Image? image = img.decodeImage(bytes);
    if (image == null) throw Exception('No se pudo procesar la imagen');

    if (image.width > 1600 || image.height > 1600) {
      image = img.copyResize(image, width: 1600);
    }

    List<int> compressed = img.encodeJpg(image, quality: 85);

    int quality = 85;
    while (compressed.length > 1900000 && quality > 30) {
      quality -= 10;
      compressed = img.encodeJpg(image, quality: quality);
    }

    return Uint8List.fromList(compressed);
  }

  String? _parseFileName(String response) {
    final idx = response.lastIndexOf('/fotos/');
    if (idx == -1) return null;
    String tail = response.substring(idx + '/fotos/'.length).trim();
    final jpgIdx = tail.indexOf('.jpg');
    if (jpgIdx != -1) return tail.substring(0, jpgIdx + 4);
    final jpegIdx = tail.indexOf('.jpeg');
    if (jpegIdx != -1) return tail.substring(0, jpegIdx + 5);
    return tail;
  }
}

// ─────────────────────────── LOCAL NOTIFICATIONS (muestra el banner) ───────────────────────────
final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

Future<void> _initLocalNotifications() async {
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidInit);
  await _localNotifications.initialize(initSettings);

  // Canal requerido en Android 8+
  const channel = AndroidNotificationChannel(
    'rumbas_grass_channel',
    'Rumbas Grass Notificaciones',
    description: 'Notificaciones de reservas',
    importance: Importance.high,
  );
  await _localNotifications
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);
}

Future<void> _mostrarNotificacionLocal(RemoteMessage message) async {
  final notification = message.notification;
  if (notification == null) return;

  const androidDetails = AndroidNotificationDetails(
    'rumbas_grass_channel',
    'Rumbas Grass Notificaciones',
    channelDescription: 'Notificaciones de reservas',
    importance: Importance.high,
    priority: Priority.high,
    icon: '@mipmap/ic_launcher',
  );
  const details = NotificationDetails(android: androidDetails);

  await _localNotifications.show(
    message.hashCode,
    notification.title,
    notification.body,
    details,
  );
}

// ─────────────────────────── NOTIFICATIONS ───────────────────────────
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('BG notification: ${message.messageId}');
  await _initLocalNotifications();
  await _mostrarNotificacionLocal(message);
}

class NotificationService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ⚠️ URL del servidor (carpeta FCM/rumba)
  static const String _notifyUrl = 'https://devmiasx.com/FCM/rumba/notificar.php';
  // ⚠️ Debe ser EXACTAMENTE igual a la que pusiste en notificar.php
  static const String _apiSecret = 'rumbas_grass_secret_2026_cambiar_esto';

  Future<void> initialize() async {
    await _initLocalNotifications();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await _fcm.requestPermission(alert: true, badge: true, sound: true);

    // Cuando la app está abierta (foreground), mostrar también el banner
    FirebaseMessaging.onMessage.listen((msg) {
      debugPrint('FG notification: ${msg.notification?.title}');
      _mostrarNotificacionLocal(msg);
    });
  }

  Future<String?> getAndSaveToken(String userId) async {
    try {
      final token = await _fcm.getToken();
      if (token != null) {
        await _db.collection(AppConstants.colUsuarios).doc(userId).update({'fcmToken': token});
      }
      return token;
    } catch (e) {
      return null;
    }
  }

  /// Llama al servidor PHP para enviar la notificación real
  Future<void> _enviarAlServidor({
    required List<String> tokens,
    required String title,
    required String body,
    Map<String, String> data = const {},
  }) async {
    if (tokens.isEmpty) return;
    try {
      await http.post(
        Uri.parse(_notifyUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'secret': _apiSecret,
          'tokens': tokens,
          'title': title,
          'body': body,
          'data': data,
        }),
      );
    } catch (e) {
      debugPrint('Error enviando notificación: $e');
    }
  }

  /// Obtiene los tokens FCM de todos los admins activos
  Future<List<String>> _getTokensAdmins() async {
    final snap = await _db.collection(AppConstants.colUsuarios)
        .where('rol', isEqualTo: 'admin')
        .where('activo', isEqualTo: true)
        .get();

    return snap.docs
        .map((d) => d.data()['fcmToken'] as String?)
        .where((t) => t != null && t.isNotEmpty)
        .cast<String>()
        .toList();
  }

  // ── Nueva reserva de vóley (automática) ──
  Future<void> notificarNuevaReservaVoley({
    required String clienteNombre,
    required String canchaNombre,
    required String horaInicio,
    required String fecha,
  }) async {
    final tokens = await _getTokensAdmins();
    await _enviarAlServidor(
      tokens: tokens,
      title: '🏐 Nueva reserva de Vóley',
      body: '$clienteNombre - $canchaNombre - $horaInicio - $fecha',
      data: {'tipo': 'nueva_reserva_voley'},
    );
  }

  // ── Nueva reserva de fútbol (pendiente de pago) ──
  Future<void> notificarNuevaReservaFutbol({
    required String clienteNombre,
    required String horaInicio,
    required String fecha,
  }) async {
    final tokens = await _getTokensAdmins();
    await _enviarAlServidor(
      tokens: tokens,
      title: '⚽ Nueva reserva de Fútbol',
      body: '$clienteNombre - $horaInicio - $fecha - Revisar comprobante',
      data: {'tipo': 'nueva_reserva_futbol'},
    );
  }

  // ── Reserva cancelada (avisar a todos los admins) ──
  Future<void> notificarReservaCancelada({
    required String clienteNombre,
    required String canchaNombre,
    required String horaInicio,
    required String fecha,
  }) async {
    final tokens = await _getTokensAdmins();
    await _enviarAlServidor(
      tokens: tokens,
      title: '🚫 Reserva cancelada',
      body: '$clienteNombre canceló $canchaNombre - $horaInicio - $fecha',
      data: {'tipo': 'reserva_cancelada'},
    );
  }

  // ── Estado de reserva (avisar al cliente) ──
  Future<void> notificarEstadoReserva({
    required String clienteToken,
    required String estado,
    required String canchaNombre,
    required String horaInicio,
    String? motivo,
  }) async {
    String title;
    String body;

    if (estado == 'confirmada') {
      title = '✅ Reserva confirmada';
      body = 'Tu reserva en $canchaNombre a las $horaInicio fue confirmada';
    } else {
      title = '❌ Reserva rechazada';
      body = 'Tu reserva en $canchaNombre fue rechazada${motivo != null ? ': $motivo' : ''}';
    }

    await _enviarAlServidor(
      tokens: [clienteToken],
      title: title,
      body: body,
      data: {'tipo': 'estado_reserva'},
    );
  }

    // ── Avisar a los OTROS admins que una reserva de fútbol fue confirmada ──
  Future<void> notificarReservaConfirmadaAdmins({
    required String adminQueConfirmo,
    required String clienteNombre,
    required String canchaNombre,
    required String horaInicio,
    required String fecha,
  }) async {
    final snap = await _db.collection(AppConstants.colUsuarios)
        .where('rol', isEqualTo: 'admin')
        .where('activo', isEqualTo: true)
        .get();

    final tokens = snap.docs
        .where((d) => d.data()['nombre'] != adminQueConfirmo) // excluir quien confirmó
        .map((d) => d.data()['fcmToken'] as String?)
        .where((t) => t != null && t.isNotEmpty)
        .cast<String>()
        .toList();

    await _enviarAlServidor(
      tokens: tokens,
      title: '✅ Reserva de fútbol confirmada',
      body: '$adminQueConfirmo confirmó $clienteNombre - $canchaNombre - $horaInicio - $fecha',
      data: {'tipo': 'reserva_confirmada_admin'},
    );
  }
}
