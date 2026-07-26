import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/other_services.dart';
import '../models/models.dart';
import '../config/app_config.dart';

enum AppStatus { initial, loading, ready, error }

class AppProvider with ChangeNotifier {
  final AuthService _auth = AuthService();
  final FirestoreService _db = FirestoreService();
  final NotificationService _notif = NotificationService();

  AppStatus _status = AppStatus.initial;
  UserModel? _user;
  ConfigModel _config = ConfigModel.defaultConfig;
  String? _error;

  AppStatus get status => _status;
  UserModel? get user => _user;
  ConfigModel get config => _config;
  String? get error => _error;
  bool get isLoading => _status == AppStatus.loading;
  bool get isReady => _status == AppStatus.ready;
  bool get isAdmin => _user?.isAdmin ?? false;
  bool get canManage => _user?.canManage ?? false;

  AppProvider() {
    _init();
  }

  void _init() {
    _auth.authStateChanges.listen((user) async {
      if (user != null) {
        await _loadUser(user.uid);
      } else {
        _user = null;
        _status = AppStatus.ready;
        notifyListeners();
      }
    });

    // Escuchar config
    _db.configStream().listen((config) {
      _config = config;
      notifyListeners();
    });
  }

  Future<void> _loadUser(String uid) async {
    _status = AppStatus.loading;
    notifyListeners();
    try {
      _user = await _db.getUser(uid);
      await _notif.getAndSaveToken(uid);
      _status = AppStatus.ready;
    } catch (e) {
      _status = AppStatus.error;
      _error = 'Error cargando datos';
    }
    notifyListeners();
  }

  // ── AUTH ──
  Future<String?> login(String email, String password) async {
    _status = AppStatus.loading;
    _error = null;
    notifyListeners();
    try {
      await _auth.loginWithEmail(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      _status = AppStatus.ready;
      _error = _auth.mapError(e.code);
      notifyListeners();
      return _error;
    }
  }

  Future<String?> register({
    required String nombre,
    required String email,
    required String telefono,
    required String password,
  }) async {
    _status = AppStatus.loading;
    _error = null;
    notifyListeners();
    try {
      final cred = await _auth.registerWithEmail(email: email, password: password);
      final newUser = UserModel(
        id: cred.user!.uid,
        nombre: nombre,
        email: email,
        telefono: telefono,
        rol: AppConstants.rolCliente,
        fechaRegistro: DateTime.now(),
      );
      await _db.createUser(newUser);
      return null;
    } on FirebaseAuthException catch (e) {
      _status = AppStatus.ready;
      _error = _auth.mapError(e.code);
      notifyListeners();
      return _error;
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    _user = null;
    notifyListeners();
  }

  // ── ADMIN ──
  Future<void> cambiarRolUsuario(String uid, String nuevoRol) async {
    await _db.updateUserRol(uid, nuevoRol);
  }

  Future<void> toggleUsuarioActivo(String uid, bool activo) async {
    await _db.toggleUserActivo(uid, activo);
  }

  Future<void> updateConfig(Map<String, dynamic> data) async {
    await _db.updateConfig(data);
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
