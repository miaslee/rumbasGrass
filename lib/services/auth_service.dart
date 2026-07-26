import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();
  String? get currentUserId => _auth.currentUser?.uid;

  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
  }) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<UserCredential> loginWithEmail({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  String mapError(String code) {
    switch (code) {
      case 'user-not-found': return 'No existe cuenta con este correo';
      case 'wrong-password': return 'Contraseña incorrecta';
      case 'email-already-in-use': return 'Este correo ya está registrado';
      case 'weak-password': return 'La contraseña es muy débil';
      case 'invalid-email': return 'Correo inválido';
      case 'too-many-requests': return 'Demasiados intentos. Espera un momento';
      case 'network-request-failed': return 'Sin conexión a internet';
      case 'invalid-credential': return 'Correo o contraseña incorrectos';
      default: return 'Error: $code';
    }
  }
}
