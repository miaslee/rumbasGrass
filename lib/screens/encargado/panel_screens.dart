import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/models.dart';
import '../../repositories/app_provider.dart';
import '../../repositories/reserva_provider.dart';
import '../../services/firestore_service.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

// ─────────────────────────── PANEL RESERVAS ───────────────────────────
class PanelReservasScreen extends StatefulWidget {
  const PanelReservasScreen({super.key});

  @override
  State<PanelReservasScreen> createState() => _PanelReservasScreenState();
}

class _PanelReservasScreenState extends State<PanelReservasScreen> with SingleTickerProviderStateMixin {
  late TabController _tab;
  int _navIndex = 0;
  final _db = FirestoreService();

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppProvider>().user;
    final isAdmin = context.watch<AppProvider>().isAdmin;

    final List<Widget> pages = [
      _ReservasHoyPage(db: _db, tab: _tab),
      const CrearReservaManualScreen(),
      if (isAdmin) const _AdminPage(),
    ];

    return Scaffold(
      body: pages[_navIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: (i) => setState(() => _navIndex = i),
        selectedItemColor: AppTheme.primary,
        unselectedItemColor: Colors.grey,
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), activeIcon: Icon(Icons.dashboard), label: 'Reservas'),
          const BottomNavigationBarItem(icon: Icon(Icons.add_circle_outline), activeIcon: Icon(Icons.add_circle), label: 'Nueva'),
          if (isAdmin)
            const BottomNavigationBarItem(icon: Icon(Icons.admin_panel_settings_outlined), activeIcon: Icon(Icons.admin_panel_settings), label: 'Admin'),
        ],
      ),
    );
  }
}

class _ReservasHoyPage extends StatelessWidget {
  final FirestoreService db;
  final TabController tab;

  const _ReservasHoyPage({required this.db, required this.tab});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppProvider>().user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel Rumbas Grass'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              await context.read<AppProvider>().logout();
              if (context.mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
            },
          ),
        ],
        bottom: TabBar(
          controller: tab,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(icon: Icon(Icons.today), text: 'Hoy'),
            Tab(icon: Icon(Icons.pending_actions), text: 'Pendientes Yape'),
            Tab(icon: Icon(Icons.date_range), text: 'Próximas'),
          ],
        ),
      ),
      body: TabBarView(
        controller: tab,
        children: [
          // HOY
          StreamBuilder<List<ReservaModel>>(
            stream: db.reservasHoyStream(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
              final reservas = snapshot.data!;
              if (reservas.isEmpty) return const EmptyState(icon: Icons.today, title: 'Sin reservas hoy');
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: reservas.length,
                itemBuilder: (_, i) => _ReservaAdminCard(reserva: reservas[i]),
              );
            },
          ),
          // PENDIENTES YAPE (fútbol)
          StreamBuilder<List<ReservaModel>>(
            stream: db.reservasPendientesStream(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
              final reservas = snapshot.data!;
              if (reservas.isEmpty) return const EmptyState(icon: Icons.check_circle, title: 'Sin pagos pendientes', subtitle: 'Todos los pagos están al día');
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: reservas.length,
                itemBuilder: (_, i) => _ReservaAdminCard(reserva: reservas[i], mostrarAcciones: true),
              );
            },
          ),
          // PRÓXIMAS (mañana en adelante, agrupadas por cancha)
          StreamBuilder<List<ReservaModel>>(
            stream: db.reservasProximasStream(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
              final reservas = snapshot.data!;
              if (reservas.isEmpty) return const EmptyState(icon: Icons.date_range, title: 'Sin reservas próximas');

              // Agrupar por cancha
              final Map<String, List<ReservaModel>> porCancha = {};
              for (final r in reservas) {
                porCancha.putIfAbsent(r.canchaNombre, () => []).add(r);
              }
              // Ordenar nombres de cancha: fútbol primero, luego vóley
              final canchas = porCancha.keys.toList()
                ..sort((a, b) {
                  final aFut = a.toLowerCase().contains('f') ? 0 : 1;
                  final bFut = b.toLowerCase().contains('f') ? 0 : 1;
                  if (aFut != bFut) return aFut - bFut;
                  return a.compareTo(b);
                });

              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: canchas.length,
                itemBuilder: (_, i) {
                  final nombreCancha = canchas[i];
                  final reservasCancha = porCancha[nombreCancha]!;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header de cancha
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                        child: Row(
                          children: [
                            Text(
                              nombreCancha.toLowerCase().contains('futbol') ||
                              nombreCancha.toLowerCase().contains('fútbol') ? '⚽' : '🏐',
                              style: const TextStyle(fontSize: 18),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              nombreCancha,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${reservasCancha.length} reserva${reservasCancha.length > 1 ? 's' : ''}',
                                style: const TextStyle(fontSize: 11, color: AppTheme.primary, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Reservas de esta cancha
                      ...reservasCancha.map((r) => _ReservaAdminCard(reserva: r)),
                      if (i < canchas.length - 1)
                        const Divider(height: 8),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ReservaAdminCard extends StatelessWidget {
  final ReservaModel reserva;
  final bool mostrarAcciones;

  const _ReservaAdminCard({required this.reserva, this.mostrarAcciones = false});

  Future<void> _aceptar(BuildContext context) async {
    final user = context.read<AppProvider>().user!;
    await context.read<ReservaProvider>().aceptarReserva(reserva, user.nombre);
  }

  Future<void> _rechazar(BuildContext context) async {
    final motivoCtrl = TextEditingController();
    final motivo = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Motivo del rechazo'),
        content: TextField(controller: motivoCtrl, decoration: const InputDecoration(hintText: 'Ej: Pago no válido')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(context, motivoCtrl.text), child: const Text('Rechazar')),
        ],
      ),
    );
    if (motivo != null && motivo.isNotEmpty && context.mounted) {
      final user = context.read<AppProvider>().user!;
      await context.read<ReservaProvider>().rechazarReserva(reserva, motivo, user.nombre);
    }
  }

  Future<void> _eliminar(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('¿Eliminar reserva?'),
        content: const Text('Esta acción es permanente y no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      await context.read<ReservaProvider>().eliminarReserva(reserva.id);
    }
  }

  Future<void> _editar(BuildContext context) async {
    final db = FirestoreService();
    final canchas = await db.getCanchasActivasStream().first;
    final cancha = canchas.firstWhere((c) => c.id == reserva.canchaId, orElse: () => canchas.first);

    if (!context.mounted) return;

    DateTime nuevaFecha = reserva.fecha;
    String nuevaHora = reserva.horaInicio;
    int nuevaDuracion = int.parse(reserva.horaFin.split(':')[0]) - int.parse(reserva.horaInicio.split(':')[0]);
    if (nuevaDuracion < 1) nuevaDuracion = 1;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Editar reserva'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${reserva.canchaNombre} • ${reserva.usuarioNombre}', style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: nuevaFecha,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d != null) setState(() => nuevaFecha = d);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.grey.shade300)),
                    child: Row(children: [
                      const Icon(Icons.calendar_today, size: 18, color: AppTheme.primary),
                      const SizedBox(width: 8),
                      Text(DateFormat('dd/MM/yyyy').format(nuevaFecha)),
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: nuevaHora,
                  decoration: const InputDecoration(labelText: 'Hora inicio', contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                  items: AppConstants.horarios.map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(),
                  onChanged: (v) => setState(() => nuevaHora = v!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: nuevaDuracion,
                  decoration: const InputDecoration(labelText: 'Duración (horas)', contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                  items: AppConstants.duraciones.map((d) => DropdownMenuItem(value: d, child: Text('$d hora${d > 1 ? 's' : ''}'))).toList(),
                  onChanged: (v) => setState(() => nuevaDuracion = v!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                final ok = await context.read<ReservaProvider>().editarReserva(
                  reserva: reserva,
                  nuevaFecha: nuevaFecha,
                  nuevaHoraInicio: nuevaHora,
                  nuevaDuracion: nuevaDuracion,
                  cancha: cancha,
                );
                if (ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Reserva editada'), backgroundColor: AppTheme.success));
                } else if (context.mounted) {
                  final err = context.read<ReservaProvider>().error;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? 'Error al editar')));
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  Text(reserva.canchaTipo == 'futbol' ? '⚽' : '🏐', style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 6),
                  Text(reserva.canchaNombre, style: const TextStyle(fontWeight: FontWeight.bold)),
                  if (reserva.isManual) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: Colors.blueGrey.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                      child: const Text('Manual', style: TextStyle(fontSize: 10, color: Colors.blueGrey)),
                    ),
                  ],
                ]),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    EstadoChip(estado: reserva.estado),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, size: 18, color: Colors.grey),
                      onSelected: (accion) {
                        if (accion == 'editar') _editar(context);
                        if (accion == 'eliminar') _eliminar(context);
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'editar', child: Row(children: [Icon(Icons.edit, size: 16, color: AppTheme.primary), SizedBox(width: 8), Text('Editar')])),
                        const PopupMenuItem(value: 'eliminar', child: Row(children: [Icon(Icons.delete, size: 16, color: AppTheme.error), SizedBox(width: 8), Text('Eliminar')])),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('👤 ${reserva.usuarioNombre}', style: const TextStyle(fontSize: 13)),
            Text('📞 ${reserva.usuarioTelefono}', style: const TextStyle(fontSize: 13, color: Colors.grey)),
            Text('🕐 ${reserva.horaInicio} - ${reserva.horaFin}  •  📅 ${DateFormat('dd/MM/yyyy').format(reserva.fecha)}', style: const TextStyle(fontSize: 13)),
            Text('💰 S/ ${reserva.precioTotal.toStringAsFixed(0)}', style: const TextStyle(fontSize: 13, color: AppTheme.primary, fontWeight: FontWeight.w600)),

            // Comprobante
            if (reserva.comprobanteUrl != null) ...[
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => showDialog(
                  context: context,
                  builder: (_) => Dialog(child: Image.network(reserva.comprobanteUrl!)),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.green.shade300)),
                  child: const Row(children: [
                    Icon(Icons.image, color: Colors.green, size: 18),
                    SizedBox(width: 6),
                    Text('Ver comprobante Yape', style: TextStyle(color: Colors.green, fontWeight: FontWeight.w600, fontSize: 13)),
                  ]),
                ),
              ),
            ],

            // Acciones aceptar/rechazar
            if (mostrarAcciones && reserva.isPendiente) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: ElevatedButton.icon(
                    onPressed: () => _aceptar(context),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Aceptar'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success, padding: const EdgeInsets.symmetric(vertical: 10)),
                  )),
                  const SizedBox(width: 8),
                  Expanded(child: OutlinedButton.icon(
                    onPressed: () => _rechazar(context),
                    icon: const Icon(Icons.close, size: 16, color: AppTheme.error),
                    label: const Text('Rechazar', style: TextStyle(color: AppTheme.error)),
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: AppTheme.error), padding: const EdgeInsets.symmetric(vertical: 10)),
                  )),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────── CREAR RESERVA MANUAL ───────────────────────────
class CrearReservaManualScreen extends StatefulWidget {
  const CrearReservaManualScreen({super.key});

  @override
  State<CrearReservaManualScreen> createState() => _CrearReservaManualScreenState();
}

class _CrearReservaManualScreenState extends State<CrearReservaManualScreen> {
  final _nombreCtrl = TextEditingController();
  final _telCtrl = TextEditingController();
  final _notasCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _db = FirestoreService();

  CanchaModel? _cancha;
  DateTime _fecha = DateTime.now();
  String? _horaInicio;
  int _duracion = 1;

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _telCtrl.dispose();
    _notasCtrl.dispose();
    super.dispose();
  }

  Future<void> _crear() async {
    if (!_formKey.currentState!.validate() || _cancha == null || _horaInicio == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Completa todos los campos')));
      return;
    }
    final user = context.read<AppProvider>().user!;
    final ok = await context.read<ReservaProvider>().crearReservaManual(
      cancha: _cancha!,
      fecha: _fecha,
      horaInicio: _horaInicio!,
      duracion: _duracion,
      nombreCliente: _nombreCtrl.text.trim(),
      telefonoCliente: _telCtrl.text.trim(),
      creadoPorId: user.id,
      creadoPorNombre: user.nombre,
      notas: _notasCtrl.text.trim().isEmpty ? null : _notasCtrl.text.trim(),
    );
    if (ok && mounted) {
      _formKey.currentState!.reset();
      setState(() { _cancha = null; _horaInicio = null; _duracion = 1; });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Reserva manual creada'), backgroundColor: AppTheme.success));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReservaProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva Reserva Manual')),
      body: LoadingOverlay(
        isLoading: provider.isLoading,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Seleccionar cancha
                const SectionTitle(title: 'Cancha'),
                StreamBuilder<List<CanchaModel>>(
                  stream: _db.getCanchasActivasStream(),
                  builder: (context, snapshot) {
                    final canchas = snapshot.data ?? [];
                    return Wrap(
                      spacing: 8, runSpacing: 8,
                      children: canchas.map((c) => GestureDetector(
                        onTap: () => setState(() { _cancha = c; _horaInicio = null; }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: _cancha?.id == c.id ? AppTheme.primary : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: _cancha?.id == c.id ? AppTheme.primary : Colors.grey.shade300),
                          ),
                          child: Text('${c.emoji} ${c.nombre}', style: TextStyle(color: _cancha?.id == c.id ? Colors.white : Colors.black87, fontWeight: FontWeight.w600)),
                        ),
                      )).toList(),
                    );
                  },
                ),

                const SectionTitle(title: 'Fecha'),
                GestureDetector(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _fecha,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d != null) setState(() { _fecha = d; _horaInicio = null; });
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade300)),
                    child: Row(children: [
                      const Icon(Icons.calendar_today, color: AppTheme.primary, size: 20),
                      const SizedBox(width: 10),
                      Text(DateFormat('EEEE dd/MM/yyyy', 'es').format(_fecha), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),

                const SectionTitle(title: 'Duración'),
                Row(
                  children: AppConstants.duraciones.map((h) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setState(() { _duracion = h; _horaInicio = null; }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _duracion == h ? AppTheme.primary : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: _duracion == h ? AppTheme.primary : Colors.grey.shade300),
                          ),
                          child: Text('$h hora${h > 1 ? 's' : ''}', textAlign: TextAlign.center, style: TextStyle(color: _duracion == h ? Colors.white : Colors.black87, fontWeight: FontWeight.w600, fontSize: 13)),
                        ),
                      ),
                    ),
                  )).toList(),
                ),

                if (_cancha != null) ...[
                  const SectionTitle(title: 'Horario'),
                  StreamBuilder<List<String>>(
                    stream: context.read<ReservaProvider>().horariosOcupadosStream(_cancha!.id, _fecha),
                    builder: (context, snapshot) {
                      final ocupadas = snapshot.data ?? [];
                      return Wrap(
                        spacing: 8, runSpacing: 8,
                        children: AppConstants.horarios.map((hora) {
                          final horaInicioInt = int.parse(hora.split(':')[0]);
                          bool bloqueado = horaInicioInt + _duracion > 23;
                          if (!bloqueado) {
                            for (int i = 0; i < _duracion; i++) {
                              final h = horaInicioInt + i;
                              if (ocupadas.contains('${h.toString().padLeft(2, '0')}:00')) { bloqueado = true; break; }
                            }
                          }
                          final sel = _horaInicio == hora;
                          return GestureDetector(
                            onTap: bloqueado ? null : () => setState(() => _horaInicio = hora),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: bloqueado ? Colors.grey.shade200 : sel ? AppTheme.primary : Colors.green.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: bloqueado ? Colors.grey.shade300 : sel ? AppTheme.primary : Colors.green.shade300),
                              ),
                              child: Text(hora, style: TextStyle(color: bloqueado ? Colors.grey : sel ? Colors.white : Colors.green.shade700, fontWeight: FontWeight.w600, fontSize: 12)),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],

                const SectionTitle(title: 'Datos del cliente'),
                TextFormField(
                  controller: _nombreCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nombre', prefixIcon: Icon(Icons.person_outlined)),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _telCtrl,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Teléfono', prefixIcon: Icon(Icons.phone_outlined)),
                  validator: (v) => v == null || v.isEmpty ? 'Requerido' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notasCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Notas (opcional)', prefixIcon: Icon(Icons.note_outlined)),
                ),

                if (provider.error != null) ...[
                  const SizedBox(height: 12),
                  ErrorBanner(message: provider.error!, onDismiss: provider.clear),
                ],

                const SizedBox(height: 24),
                PrimaryButton(
                  text: 'Crear reserva manual',
                  onPressed: _crear,
                  isLoading: provider.isLoading,
                  icon: Icons.add_circle_outline,
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────── ADMIN PAGE ───────────────────────────
class _AdminPage extends StatelessWidget {
  const _AdminPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Administración')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _AdminTile(icon: Icons.group, title: 'Gestionar usuarios', subtitle: 'Cambiar roles, activar/desactivar', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GestionUsuariosScreen()))),
          _AdminTile(icon: Icons.sports_soccer, title: 'Gestionar canchas', subtitle: 'Precios, activar/desactivar', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GestionCanchasScreen()))),
          _AdminTile(icon: Icons.settings, title: 'Configuración', subtitle: 'Yape, horarios, estado del local', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ConfiguracionScreen()))),
          _AdminTile(icon: Icons.block, title: 'Bloquear días', subtitle: 'Marcar días sin atención', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BloquearDiasScreen()))),
          _AdminTile(icon: Icons.school, title: 'Horarios de academia', subtitle: 'Bloqueos recurrentes semanales', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HorariosAcademiaScreen()))),
        ],
      ),
    );
  }
}

class _AdminTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AdminTile({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: AppTheme.primary.withOpacity(0.1), shape: BoxShape.circle),
          child: Icon(icon, color: AppTheme.primary),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

// ─────────────────────────── GESTIÓN USUARIOS ───────────────────────────
class GestionUsuariosScreen extends StatelessWidget {
  const GestionUsuariosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = FirestoreService();
    return Scaffold(
      appBar: AppBar(title: const Text('Usuarios')),
      body: StreamBuilder<List<UserModel>>(
        stream: db.getAllUsersStream(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
          final users = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: users.length,
            itemBuilder: (_, i) {
              final u = users[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.primary.withOpacity(0.1),
                    child: Text(u.nombre.isNotEmpty ? u.nombre[0].toUpperCase() : '?', style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold)),
                  ),
                  title: Text(u.nombre),
                  subtitle: Text('${u.email}\n${u.rol}', style: const TextStyle(fontSize: 12)),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (rol) async {
                      await context.read<AppProvider>().cambiarRolUsuario(u.id, rol);
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'cliente', child: Text('Cliente')),
                      const PopupMenuItem(value: 'admin', child: Text('Admin')),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: u.rol == 'admin' ? AppTheme.error.withOpacity(0.1) : AppTheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(u.rol, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                        color: u.rol == 'admin' ? AppTheme.error : AppTheme.primary)),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ─────────────────────────── GESTIÓN CANCHAS ───────────────────────────
class GestionCanchasScreen extends StatelessWidget {
  const GestionCanchasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = FirestoreService();
    return Scaffold(
      appBar: AppBar(title: const Text('Canchas')),
      body: StreamBuilder<List<CanchaModel>>(
        stream: db.getCanchasStream(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
          final canchas = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: canchas.length,
            itemBuilder: (_, i) {
              final c = canchas[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Text(c.emoji, style: const TextStyle(fontSize: 28)),
                  title: Text(c.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('Día S/${c.precioHoraDiurno.toStringAsFixed(0)} • Noche S/${c.precioHoraNocturno.toStringAsFixed(0)} • ${c.tipoLabel}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: AppTheme.primary, size: 20),
                        onPressed: () => _editarPrecio(context, c),
                      ),
                      Switch(
                        value: c.activa,
                        activeColor: AppTheme.primary,
                        onChanged: (val) => db.updateCancha(c.id, {'activa': val}),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _editarPrecio(BuildContext context, CanchaModel cancha) {
    final ctrlDia = TextEditingController(text: cancha.precioHoraDiurno.toStringAsFixed(0));
    final ctrlNoche = TextEditingController(text: cancha.precioHoraNocturno.toStringAsFixed(0));
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Precios ${cancha.nombre}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: ctrlDia, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Precio diurno (07:00-18:00)', prefixText: 'S/ ')),
            const SizedBox(height: 12),
            TextField(controller: ctrlNoche, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Precio nocturno (18:00-23:00)', prefixText: 'S/ ')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              final precioDia = double.tryParse(ctrlDia.text);
              final precioNoche = double.tryParse(ctrlNoche.text);
              if (precioDia != null && precioNoche != null) {
                await FirestoreService().updateCancha(cancha.id, {
                  'precioHoraDiurno': precioDia,
                  'precioHoraNocturno': precioNoche,
                });
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── CONFIGURACIÓN ───────────────────────────
class ConfiguracionScreen extends StatefulWidget {
  const ConfiguracionScreen({super.key});

  @override
  State<ConfiguracionScreen> createState() => _ConfiguracionScreenState();
}

class _ConfiguracionScreenState extends State<ConfiguracionScreen> {
  final _yapeNumCtrl = TextEditingController();
  final _yapeNomCtrl = TextEditingController();
  final _mensajeCtrl = TextEditingController();
  bool _localAbierto = true;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      final config = context.read<AppProvider>().config;
      _yapeNumCtrl.text = config.numeroYape;
      _yapeNomCtrl.text = config.nombreYape;
      _mensajeCtrl.text = config.mensajeCierre ?? '';
      _localAbierto = config.localAbierto;
      _loaded = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionTitle(title: '💜 Datos Yape'),
            TextFormField(controller: _yapeNumCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Número Yape', prefixIcon: Icon(Icons.phone))),
            const SizedBox(height: 12),
            TextFormField(controller: _yapeNomCtrl, decoration: const InputDecoration(labelText: 'Nombre en Yape', prefixIcon: Icon(Icons.person))),
            const SizedBox(height: 24),
            const SectionTitle(title: '🏟️ Estado del local'),
            SwitchListTile(
              title: const Text('Local abierto'),
              subtitle: Text(_localAbierto ? 'Los clientes pueden reservar' : 'Reservas deshabilitadas'),
              value: _localAbierto,
              activeColor: AppTheme.primary,
              onChanged: (v) => setState(() => _localAbierto = v),
            ),
            if (!_localAbierto) ...[
              const SizedBox(height: 8),
              TextFormField(controller: _mensajeCtrl, decoration: const InputDecoration(labelText: 'Mensaje para clientes', prefixIcon: Icon(Icons.message))),
            ],
            const SizedBox(height: 24),
            PrimaryButton(
              text: 'Guardar configuración',
              onPressed: () async {
                await provider.updateConfig({
                  'numeroYape': _yapeNumCtrl.text.trim(),
                  'nombreYape': _yapeNomCtrl.text.trim(),
                  'localAbierto': _localAbierto,
                  'mensajeCierre': _mensajeCtrl.text.trim(),
                });
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Configuración guardada'), backgroundColor: AppTheme.success));
                }
              },
              icon: Icons.save,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────── HORARIOS ACADEMIA ───────────────────────────
class HorariosAcademiaScreen extends StatefulWidget {
  const HorariosAcademiaScreen({super.key});

  @override
  State<HorariosAcademiaScreen> createState() => _HorariosAcademiaScreenState();
}

class _HorariosAcademiaScreenState extends State<HorariosAcademiaScreen> {
  final _db = FirestoreService();
  final _nombreCtrl = TextEditingController();
  CanchaModel? _cancha;
  int _diaSemana = 2; // Martes por defecto
  String _horaInicio = '16:00';
  String _horaFin = '18:00';

  Future<void> _crear() async {
    if (_cancha == null || _nombreCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Completa todos los campos')));
      return;
    }
    await _db.crearHorarioAcademia(HorarioAcademiaModel(
      id: '',
      canchaId: _cancha!.id,
      canchaNombre: _cancha!.nombre,
      diaSemana: _diaSemana,
      horaInicio: _horaInicio,
      horaFin: _horaFin,
      nombreAcademia: _nombreCtrl.text.trim(),
    ));
    _nombreCtrl.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Horario de academia creado'), backgroundColor: AppTheme.success));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Horarios de Academia')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Nuevo bloqueo recurrente', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 4),
            const Text('Se repite automáticamente cada semana hasta que lo desactives', style: TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 16),

            const Text('Cancha', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 8),
            StreamBuilder<List<CanchaModel>>(
              stream: _db.getCanchasActivasStream(),
              builder: (context, snapshot) {
                final canchas = snapshot.data ?? [];
                return Wrap(
                  spacing: 8, runSpacing: 8,
                  children: canchas.map((c) => GestureDetector(
                    onTap: () => setState(() => _cancha = c),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: _cancha?.id == c.id ? AppTheme.primary : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _cancha?.id == c.id ? AppTheme.primary : Colors.grey.shade300),
                      ),
                      child: Text('${c.emoji} ${c.nombre}', style: TextStyle(color: _cancha?.id == c.id ? Colors.white : Colors.black87, fontWeight: FontWeight.w600)),
                    ),
                  )).toList(),
                );
              },
            ),

            const SizedBox(height: 16),
            const Text('Día de la semana', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: List.generate(7, (i) {
                final dia = i + 1;
                final sel = _diaSemana == dia;
                return GestureDetector(
                  onTap: () => setState(() => _diaSemana = dia),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: sel ? AppTheme.primary : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: sel ? AppTheme.primary : Colors.grey.shade300),
                    ),
                    child: Text(HorarioAcademiaModel.diasSemana[dia], style: TextStyle(color: sel ? Colors.white : Colors.black87, fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                );
              }),
            ),

            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Hora inicio', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: _horaInicio,
                        decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                        items: AppConstants.horarios.map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(),
                        onChanged: (v) => setState(() => _horaInicio = v!),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Hora fin', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: _horaFin,
                        decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                        items: AppConstants.horarios.map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(),
                        onChanged: (v) => setState(() => _horaFin = v!),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),
            TextField(controller: _nombreCtrl, decoration: const InputDecoration(labelText: 'Nombre academia (referencia interna)', prefixIcon: Icon(Icons.school_outlined))),

            const SizedBox(height: 20),
            PrimaryButton(text: 'Crear bloqueo recurrente', onPressed: _crear, icon: Icons.add),

            const SizedBox(height: 28),
            const Text('Horarios activos', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            StreamBuilder<List<HorarioAcademiaModel>>(
              stream: _db.horariosAcademiaStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const CircularProgressIndicator(color: AppTheme.primary);
                final horarios = snapshot.data!;
                if (horarios.isEmpty) return const Text('Sin horarios de academia configurados', style: TextStyle(color: Colors.grey));
                return Column(
                  children: horarios.map((h) => Card(
                    child: ListTile(
                      leading: Icon(Icons.school, color: h.activo ? AppTheme.primary : Colors.grey),
                      title: Text('${h.canchaNombre} • ${h.diaSemanaLabel}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${h.horaInicio} - ${h.horaFin} • ${h.nombreAcademia}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: h.activo,
                            activeColor: AppTheme.primary,
                            onChanged: (v) => _db.toggleHorarioAcademia(h.id, v),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: AppTheme.error, size: 20),
                            onPressed: () => _db.eliminarHorarioAcademia(h.id),
                          ),
                        ],
                      ),
                    ),
                  )).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
class BloquearDiasScreen extends StatefulWidget {
  const BloquearDiasScreen({super.key});

  @override
  State<BloquearDiasScreen> createState() => _BloquearDiasScreenState();
}

class _BloquearDiasScreenState extends State<BloquearDiasScreen> {
  final _db = FirestoreService();
  final _motivoCtrl = TextEditingController();
  DateTime _fecha = DateTime.now().add(const Duration(days: 1));

  Future<void> _bloquear() async {
    if (_motivoCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ingresa un motivo')));
      return;
    }
    final user = context.read<AppProvider>().user!;
    await _db.bloquearDia(DiaBloqueadoModel(
      id: '',
      fecha: _fecha,
      motivo: _motivoCtrl.text.trim(),
      diaCompleto: true,
      creadoPor: user.nombre,
    ));
    _motivoCtrl.clear();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Día bloqueado'), backgroundColor: AppTheme.success));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bloquear días')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Bloquear nuevo día', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _fecha,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (d != null) setState(() => _fecha = d);
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade300)),
                child: Row(children: [
                  const Icon(Icons.calendar_today, color: AppTheme.primary),
                  const SizedBox(width: 10),
                  Text(DateFormat('EEEE dd/MM/yyyy', 'es').format(_fecha), style: const TextStyle(fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            TextField(controller: _motivoCtrl, decoration: const InputDecoration(labelText: 'Motivo (ej: Feriado, Mantenimiento)', prefixIcon: Icon(Icons.info_outline))),
            const SizedBox(height: 16),
            PrimaryButton(text: 'Bloquear día', onPressed: _bloquear, icon: Icons.block, color: AppTheme.error),
            const SizedBox(height: 24),
            const Text('Días bloqueados', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            StreamBuilder<List<DiaBloqueadoModel>>(
              stream: _db.diasBloqueadosStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const CircularProgressIndicator(color: AppTheme.primary);
                final dias = snapshot.data!;
                if (dias.isEmpty) return const Text('No hay días bloqueados', style: TextStyle(color: Colors.grey));
                return Column(
                  children: dias.map((d) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.block, color: AppTheme.error),
                      title: Text(DateFormat('EEEE dd/MM/yyyy', 'es').format(d.fecha), style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(d.motivo),
                      trailing: IconButton(icon: const Icon(Icons.delete, color: AppTheme.error), onPressed: () => _db.desbloquearDia(d.id)),
                    ),
                  )).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
