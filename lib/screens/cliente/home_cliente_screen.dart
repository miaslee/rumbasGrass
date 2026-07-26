import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../repositories/app_provider.dart';
import '../../repositories/reserva_provider.dart';
import '../../services/firestore_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';
import '../shared/horarios_bottom_sheet.dart';
import 'pago_yape_screen.dart';

// ⚠️ Coordenadas del local (ajusta si cambia de ubicación)
const double _localLat = -13.659957845203499;
const double _localLng = -73.37337810597452;

class HomeClienteScreen extends StatefulWidget {
  const HomeClienteScreen({super.key});

  @override
  State<HomeClienteScreen> createState() => _HomeClienteScreenState();
}

class _HomeClienteScreenState extends State<HomeClienteScreen> {
  int _tabIndex = 0;
  final _firestoreService = FirestoreService();

  final List<Widget> _tabs = const [
    _MapaTab(),
    MisReservasScreen(),
    PerfilClienteScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppProvider>().user;
    return Scaffold(
      body: _tabs[_tabIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tabIndex,
        onTap: (i) => setState(() => _tabIndex = i),
        selectedItemColor: AppTheme.primary,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.map_outlined), activeIcon: Icon(Icons.map), label: 'Canchas'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today_outlined), activeIcon: Icon(Icons.calendar_today), label: 'Mis Reservas'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}

class _MapaTab extends StatelessWidget {
  const _MapaTab();

  Future<void> _llamar(String? telefono) async {
    if (telefono == null || telefono.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: telefono);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _comoLlegar() async {
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$_localLat,$_localLng');
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppProvider>().user;
    final config = context.watch<AppProvider>().config;
    final firestoreService = FirestoreService();

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Rumbas Grass'),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Saludo + estado del local
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primary, AppTheme.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '¡Hola, ${user?.nombre.split(' ').first ?? ''}! 👋',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    config.localAbierto ? 'Local abierto • ${config.horaApertura} - ${config.horaCierre}' : '🔒 ${config.mensajeCierre ?? "Local cerrado"}',
                    style: TextStyle(color: config.localAbierto ? Colors.white70 : Colors.orange.shade200, fontSize: 13),
                  ),
                ],
              ),
            ),

            // Canchas
            StreamBuilder<List<CanchaModel>>(
              stream: firestoreService.getCanchasActivasStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox(height: 200, child: Center(child: CircularProgressIndicator(color: AppTheme.primary)));
                final canchas = snapshot.data!;
                final futbol = canchas.where((c) => c.isFutbol).toList();
                final voley = canchas.where((c) => c.isVoley).toList();

                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Toca una cancha para ver horarios', style: TextStyle(fontSize: 13, color: Colors.grey)),
                      const SizedBox(height: 16),

                      // ── FÚTBOL ──
                      if (futbol.isNotEmpty) ...[
                        ...futbol.map((c) => _CanchaCard(cancha: c, isWide: true)),
                        const SizedBox(height: 16),
                      ],

                      // ── VÓLEY ──
                      if (voley.isNotEmpty)
                        Row(
                          children: voley.map((c) => Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _CanchaCard(cancha: c, isWide: false),
                            ),
                          )).toList(),
                        ),
                    ],
                  ),
                );
              },
            ),

            // Tu próxima reserva
            if (user != null)
              StreamBuilder<List<ReservaModel>>(
                stream: firestoreService.misReservasStream(user.id),
                builder: (context, snapshot) {
                  final reservas = snapshot.data ?? [];
                  final proximas = reservas.where((r) => r.isProxima).toList()
                    ..sort((a, b) => a.fecha.compareTo(b.fecha));
                  if (proximas.isEmpty) return const SizedBox.shrink();

                  final r = proximas.first;
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Tu próxima reserva', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2))],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 50, height: 50,
                                decoration: BoxDecoration(color: AppTheme.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                                child: Center(child: Text(r.canchaTipo == 'futbol' ? '⚽' : '🏐', style: const TextStyle(fontSize: 24))),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(r.canchaNombre, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${DateFormat('EEE dd/MM', 'es').format(r.fecha)} • ${r.horaInicio} - ${r.horaFin}',
                                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              EstadoChip(estado: r.estado),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

            // Accesos rápidos
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Accesos rápidos', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.phone,
                          label: 'Llamar',
                          onTap: () => _llamar(config.numeroYape),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.directions,
                          label: 'Cómo llegar',
                          onTap: _comoLlegar,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAction({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.primary, size: 24),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87)),
          ],
        ),
      ),
    );
  }
}

class _CanchaCard extends StatelessWidget {
  final CanchaModel cancha;
  final bool isWide;

  const _CanchaCard({required this.cancha, required this.isWide});

  void _showHorarios(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => HorariosBottomSheet(cancha: cancha),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showHorarios(context),
      child: Container(
        height: isWide ? 130 : 140,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.primary, AppTheme.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: AppTheme.primary.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        child: Stack(
          children: [
            // Patrón de fondo
            Positioned(
              right: -10, top: -10,
              child: Opacity(opacity: 0.15, child: Text(cancha.emoji, style: TextStyle(fontSize: isWide ? 90 : 60))),
            ),

            // Badge tipo
            Positioned(
              top: 12, right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  cancha.tipoLabel,
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                ),
              ),
            ),

            if (isWide)
              // ── LAYOUT HORIZONTAL para fútbol (ícono izquierda, texto derecha) ──
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(cancha.emoji, style: const TextStyle(fontSize: 44)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            cancha.nombre,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'S/${cancha.precioHoraDiurno.toStringAsFixed(0)}-${cancha.precioHoraNocturno.toStringAsFixed(0)}/hora',
                            style: const TextStyle(color: Colors.white70, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: Colors.white70, size: 28),
                  ],
                ),
              )
            else
              // ── LAYOUT VERTICAL para vóley (compacto) ──
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(cancha.emoji, style: const TextStyle(fontSize: 28)),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          cancha.nombre,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        Text(
                          'S/${cancha.precioHoraDiurno.toStringAsFixed(0)}-${cancha.precioHoraNocturno.toStringAsFixed(0)}/hora',
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1);
  }
}
