import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../repositories/app_provider.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

// ─────────────────────────── SPLASH ───────────────────────────
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        if (provider.status == AppStatus.ready) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (provider.user != null) {
              if (provider.isAdmin ) {
                Navigator.pushReplacementNamed(context, AppRoutes.panelReservas);
              } else {
                Navigator.pushReplacementNamed(context, AppRoutes.homeCliente);
              }
            } else {
              Navigator.pushReplacementNamed(context, AppRoutes.login);
            }
          });
        }

        return Scaffold(
          backgroundColor: AppTheme.primary,
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 120, height: 120,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Center(
                    child: Text('⚽', style: TextStyle(fontSize: 60)),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'RUMBAS GRASS',
                  style: TextStyle(
                    color: Colors.white, fontSize: 28,
                    fontWeight: FontWeight.bold, letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Reserva tu cancha',
                  style: TextStyle(color: Colors.white70, fontSize: 15),
                ),
                const SizedBox(height: 60),
                const CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────── LOGIN ───────────────────────────
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<AppProvider>();
    final error = await provider.login(_emailCtrl.text.trim(), _passCtrl.text);
    if (!mounted) return;
    if (error == null) {
      if (provider.isAdmin) {
        Navigator.pushReplacementNamed(context, AppRoutes.panelReservas);
      } else {
        Navigator.pushReplacementNamed(context, AppRoutes.homeCliente);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 40),
              // Header
              Column(
                children: [
                  Container(
                    width: 90, height: 90,
                    decoration: BoxDecoration(color: AppTheme.primary.withOpacity(0.1), shape: BoxShape.circle),
                    child: const Center(child: Text('⚽', style: TextStyle(fontSize: 48))),
                  ),
                  const SizedBox(height: 16),
                  const Text('RUMBAS GRASS', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.primary, letterSpacing: 1.5)),
                  const SizedBox(height: 4),
                  Text('Inicia sesión para continuar', style: TextStyle(color: Colors.grey.shade500, fontSize: 14)),
                ],
              ).animate().fadeIn(duration: 500.ms),
              const SizedBox(height: 40),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Correo electrónico', prefixIcon: Icon(Icons.email_outlined)),
                      validator: (v) => v == null || !v.contains('@') ? 'Correo inválido' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passCtrl,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: const Icon(Icons.lock_outlined),
                        suffixIcon: IconButton(
                          icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: (v) => v == null || v.length < 6 ? 'Mínimo 6 caracteres' : null,
                    ),
                    if (provider.error != null) ...[
                      const SizedBox(height: 12),
                      ErrorBanner(message: provider.error!, onDismiss: provider.clearError),
                    ],
                    const SizedBox(height: 24),
                    PrimaryButton(text: 'Iniciar sesión', onPressed: _login, isLoading: provider.isLoading, icon: Icons.login),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: () => Navigator.pushNamed(context, AppRoutes.register),
                      child: const Text('¿No tienes cuenta? Regístrate'),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 300.ms),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────── REGISTER ───────────────────────────
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nombreCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _telCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _emailCtrl.dispose();
    _telCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    final error = await context.read<AppProvider>().register(
      nombre: _nombreCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      telefono: _telCtrl.text.trim(),
      password: _passCtrl.text,
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pushReplacementNamed(context, AppRoutes.homeCliente);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta'), backgroundColor: Colors.white, foregroundColor: Colors.black87, elevation: 0),
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _nombreCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nombre completo', prefixIcon: Icon(Icons.person_outlined)),
                  validator: (v) => v == null || v.trim().length < 3 ? 'Ingresa tu nombre' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Correo electrónico', prefixIcon: Icon(Icons.email_outlined)),
                  validator: (v) => v == null || !v.contains('@') ? 'Correo inválido' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _telCtrl,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)],
                  decoration: const InputDecoration(labelText: 'Número de celular', prefixIcon: Icon(Icons.phone_outlined)),
                  validator: (v) => v == null || v.length < 9 ? 'Ingresa tu número' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: const Icon(Icons.lock_outlined),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) => v == null || v.length < 6 ? 'Mínimo 6 caracteres' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _confirmPassCtrl,
                  obscureText: _obscure,
                  decoration: const InputDecoration(labelText: 'Confirmar contraseña', prefixIcon: Icon(Icons.lock_outlined)),
                  validator: (v) => v != _passCtrl.text ? 'Las contraseñas no coinciden' : null,
                ),
                if (provider.error != null) ...[
                  const SizedBox(height: 12),
                  ErrorBanner(message: provider.error!, onDismiss: provider.clearError),
                ],
                const SizedBox(height: 24),
                PrimaryButton(text: 'Crear cuenta', onPressed: _register, isLoading: provider.isLoading, icon: Icons.check),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
