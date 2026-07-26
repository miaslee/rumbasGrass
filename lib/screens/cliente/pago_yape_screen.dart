import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/models.dart';
import '../../repositories/app_provider.dart';
import '../../repositories/reserva_provider.dart';
import '../../services/firestore_service.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

// ─────────────────────────── PAGO YAPE ───────────────────────────
class PagoYapeScreen extends StatefulWidget {
  final String reservaId;
  final UserModel usuario;
  final double monto;
  final String canchaNombre;
  final String horaInicio;
  final String fechaTexto;

  const PagoYapeScreen({
    super.key,
    required this.reservaId,
    required this.usuario,
    required this.monto,
    required this.canchaNombre,
    required this.horaInicio,
    required this.fechaTexto,
  });

  @override
  State<PagoYapeScreen> createState() => _PagoYapeScreenState();
}

class _PagoYapeScreenState extends State<PagoYapeScreen> {
  File? _imagen;
  final _picker = ImagePicker();

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked != null) setState(() => _imagen = File(picked.path));
  }

  Future<void> _pickCamera() async {
    final picked = await _picker.pickImage(source: ImageSource.camera, imageQuality: 70);
    if (picked != null) setState(() => _imagen = File(picked.path));
  }

  Future<void> _enviar() async {
    if (_imagen == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Adjunta la captura del Yape')));
      return;
    }
    final ok = await context.read<ReservaProvider>().subirComprobante(
      widget.reservaId,
      _imagen!,
      widget.usuario,
      canchaNombre: widget.canchaNombre,
      horaInicio: widget.horaInicio,
      fecha: widget.fechaTexto,
    );
    if (ok && mounted) {
      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.homeCliente, (r) => false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Comprobante enviado. El administrador confirmará pronto.'), backgroundColor: AppTheme.success),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppProvider>().config;
    final provider = context.watch<ReservaProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Pago con Yape')),
      body: LoadingOverlay(
        isLoading: provider.isLoading,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Instrucciones Yape
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF6C1D8E).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF6C1D8E).withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    const Text('💜', style: TextStyle(fontSize: 48)),
                    const SizedBox(height: 8),
                    const Text('Yapea el adelanto', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    _InfoYape(label: 'Número', value: config.numeroYape),
                    const SizedBox(height: 8),
                    _InfoYape(label: 'Nombre', value: config.nombreYape),
                    const SizedBox(height: 8),
                    _InfoYape(label: 'Monto', value: 'S/ ${widget.monto.toStringAsFixed(0)}', isImportant: true),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(8)),
                      child: const Text(
                        '⚠️ El monto exacto es S/10 como adelanto para asegurar tu reserva. El resto lo pagas al llegar.',
                        style: TextStyle(fontSize: 12, color: Colors.orange),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),
              const Text('Adjunta la captura del Yape', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),

              // Imagen seleccionada
              if (_imagen != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(_imagen!, height: 200, width: double.infinity, fit: BoxFit.cover),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => setState(() => _imagen = null),
                  icon: const Icon(Icons.delete, color: AppTheme.error),
                  label: const Text('Eliminar imagen', style: TextStyle(color: AppTheme.error)),
                ),
              ] else ...[
                Container(
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
                  ),
                  child: const Center(child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.image_outlined, size: 48, color: Colors.grey),
                      SizedBox(height: 8),
                      Text('Sin imagen seleccionada', style: TextStyle(color: Colors.grey)),
                    ],
                  )),
                ),
              ],

              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: OutlinedButton.icon(onPressed: _pickCamera, icon: const Icon(Icons.camera_alt_outlined), label: const Text('Cámara'))),
                  const SizedBox(width: 12),
                  Expanded(child: OutlinedButton.icon(onPressed: _pickImage, icon: const Icon(Icons.photo_library_outlined), label: const Text('Galería'))),
                ],
              ),

              if (provider.error != null) ...[
                const SizedBox(height: 12),
                ErrorBanner(message: provider.error!),
              ],

              const SizedBox(height: 24),
              PrimaryButton(
                text: 'Enviar comprobante',
                onPressed: _enviar,
                isLoading: provider.isLoading,
                icon: Icons.send,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoYape extends StatelessWidget {
  final String label;
  final String value;
  final bool isImportant;

  const _InfoYape({required this.label, required this.value, this.isImportant = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
        Text(value, style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: isImportant ? 20 : 14,
          color: isImportant ? const Color(0xFF6C1D8E) : Colors.black87,
        )),
      ],
    );
  }
}

// ─────────────────────────── MIS RESERVAS ───────────────────────────
class MisReservasScreen extends StatelessWidget {
  const MisReservasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AppProvider>().user?.id ?? '';
    final db = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: const Text('Mis Reservas')),
      body: StreamBuilder<List<ReservaModel>>(
        stream: db.misReservasStream(userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
          }
          final reservas = snapshot.data ?? [];
          if (reservas.isEmpty) {
            return const EmptyState(icon: Icons.calendar_today, title: 'Sin reservas aún', subtitle: 'Reserva una cancha desde el mapa');
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: reservas.length,
            itemBuilder: (_, i) => _ReservaCard(reserva: reservas[i]),
          );
        },
      ),
    );
  }
}

class _ReservaCard extends StatelessWidget {
  final ReservaModel reserva;

  const _ReservaCard({required this.reserva});

  Future<void> _cancelar(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('¿Cancelar reserva?'),
        content: const Text('Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      await context.read<ReservaProvider>().cancelarReserva(reserva);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  Text(reserva.canchaTipo == 'futbol' ? '⚽' : '🏐', style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 8),
                  Text(reserva.canchaNombre, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ]),
                EstadoChip(estado: reserva.estado),
              ],
            ),
            const SizedBox(height: 10),
            _Row(icon: Icons.calendar_today, text: DateFormat('EEEE dd/MM/yyyy', 'es').format(reserva.fecha)),
            const SizedBox(height: 4),
            _Row(icon: Icons.access_time, text: '${reserva.horaInicio} - ${reserva.horaFin}'),
            const SizedBox(height: 4),
            _Row(icon: Icons.attach_money, text: 'S/ ${reserva.precioTotal.toStringAsFixed(0)}', color: AppTheme.primary),
            if (reserva.isManual)
              const Padding(padding: EdgeInsets.only(top: 4), child: _Row(icon: Icons.edit, text: 'Reserva manual', color: Colors.blueGrey)),
            if (reserva.motivoRechazo != null)
              Padding(padding: const EdgeInsets.only(top: 4), child: _Row(icon: Icons.info_outline, text: 'Motivo: ${reserva.motivoRechazo}', color: AppTheme.error)),

            // Botón cancelar
            if (reserva.puedeCancel && reserva.isProxima) ...[
              const Divider(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _cancelar(context),
                  icon: const Icon(Icons.cancel_outlined, color: AppTheme.error, size: 18),
                  label: const Text('Cancelar reserva', style: TextStyle(color: AppTheme.error)),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: AppTheme.error), padding: const EdgeInsets.symmetric(vertical: 10)),
                ),
              ),
            ],

            // Subir comprobante si fútbol pendiente sin comprobante
            if (reserva.isFutbol && reserva.isPendiente && reserva.comprobanteUrl == null) ...[
              const Divider(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    final user = context.read<AppProvider>().user!;
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => PagoYapeScreen(
                        reservaId: reserva.id,
                        usuario: user,
                        monto: AppConstants.adelantoFutbol,
                        canchaNombre: reserva.canchaNombre,
                        horaInicio: reserva.horaInicio,
                        fechaTexto: '${reserva.fecha.day}/${reserva.fecha.month}/${reserva.fecha.year}',
                      ),
                    ));
                  },
                  icon: const Icon(Icons.upload, size: 18),
                  label: const Text('Subir comprobante Yape'),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C1D8E)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;

  const _Row({required this.icon, required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(icon, size: 15, color: color ?? Colors.grey.shade500),
      const SizedBox(width: 6),
      Expanded(child: Text(text, style: TextStyle(fontSize: 13, color: color ?? Colors.grey.shade700))),
    ]);
  }
}

// ─────────────────────────── PERFIL CLIENTE ───────────────────────────
class PerfilClienteScreen extends StatelessWidget {
  const PerfilClienteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppProvider>().user;
    if (user == null) return const SizedBox();

    return Scaffold(
      appBar: AppBar(title: const Text('Mi Perfil')),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 32),
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppTheme.primary, AppTheme.primaryDark])),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 45,
                    backgroundColor: Colors.white,
                    child: Text(user.nombre[0].toUpperCase(), style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: AppTheme.primary)),
                  ),
                  const SizedBox(height: 12),
                  Text(user.nombre, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  Text(user.email, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  ListTile(leading: const Icon(Icons.person, color: AppTheme.primary), title: const Text('Nombre'), subtitle: Text(user.nombre)),
                  const Divider(height: 1),
                  ListTile(leading: const Icon(Icons.email, color: AppTheme.primary), title: const Text('Correo'), subtitle: Text(user.email)),
                  const Divider(height: 1),
                  ListTile(leading: const Icon(Icons.phone, color: AppTheme.primary), title: const Text('Teléfono'), subtitle: Text(user.telefono)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: OutlinedButton.icon(
                onPressed: () async {
                  await context.read<AppProvider>().logout();
                  if (context.mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
                },
                icon: const Icon(Icons.logout, color: AppTheme.error),
                label: const Text('Cerrar sesión', style: TextStyle(color: AppTheme.error)),
                style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 52), side: const BorderSide(color: AppTheme.error)),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
