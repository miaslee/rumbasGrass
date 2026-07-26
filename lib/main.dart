import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'config/app_config.dart';
import 'repositories/app_provider.dart';
import 'repositories/reserva_provider.dart';
import 'services/other_services.dart';
import 'firebase_options.dart';
import 'services/firestore_service.dart';

// Screens
import 'screens/auth/auth_screens.dart';
import 'screens/cliente/home_cliente_screen.dart';
import 'screens/encargado/panel_screens.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await initializeDateFormatting('es', null);
  await NotificationService().initialize();
  FirestoreService().finalizarReservasPasadas();
  runApp(const RumbasGrassApp());
}

class RumbasGrassApp extends StatelessWidget {
  const RumbasGrassApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider()),
        ChangeNotifierProvider(create: (_) => ReservaProvider()),
      ],
      child: MaterialApp(
        title: 'Rumbas Grass',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        initialRoute: AppRoutes.splash,
        routes: {
          AppRoutes.splash: (_) => const SplashScreen(),
          AppRoutes.login: (_) => const LoginScreen(),
          AppRoutes.register: (_) => const RegisterScreen(),
          AppRoutes.homeCliente: (_) => const HomeClienteScreen(),
          AppRoutes.panelReservas: (_) => const PanelReservasScreen(),
        },
      ),
    );
  }
}
