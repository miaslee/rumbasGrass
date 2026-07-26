import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../../models/models.dart';
import '../../repositories/app_provider.dart';
import '../../repositories/reserva_provider.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';
import '../cliente/pago_yape_screen.dart';

class HorariosBottomSheet extends StatefulWidget {
  final CanchaModel cancha;

  const HorariosBottomSheet({super.key, required this.cancha});

  @override
  State<HorariosBottomSheet> createState() => _HorariosBottomSheetState();
}

class _HorariosBottomSheetState extends State<HorariosBottomSheet> {
  DateTime _fecha = DateTime.now();
  String? _horaSeleccionada;
  int _duracion = 1;

  String get _horaFin {
    if (_horaSeleccionada == null) return '';
    final h = int.parse(_horaSeleccionada!.split(':')[0]) + _duracion;
    return '${h.toString().padLeft(2, '0')}:00';
  }

  double get _precioTotal => widget.cancha.calcularPrecioTotal(_horaSeleccionada ?? '07:00', _duracion);

  Future<void> _confirmar(BuildContext context) async {
    final user = context.read<AppProvider>().user!;
    final provider = context.read<ReservaProvider>();

    if (widget.cancha.isVoley) {
      final ok = await provider.crearReservaVoley(
        usuario: user,
        cancha: widget.cancha,
        fecha: _fecha,
        horaInicio: _horaSeleccionada!,
        duracion: _duracion,
      );
      if (ok && context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ ¡Reserva confirmada!'), backgroundColor: AppTheme.success),
        );
      }
    } else {
      // Fútbol → pantalla de pago Yape
      final reservaId = await provider.crearReservaFutbol(
        usuario: user,
        cancha: widget.cancha,
        fecha: _fecha,
        horaInicio: _horaSeleccionada!,
        duracion: _duracion,
      );
      if (reservaId != null && context.mounted) {
        Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => PagoYapeScreen(
            reservaId: reservaId,
            usuario: user,
            monto: AppConstants.adelantoFutbol,
            canchaNombre: widget.cancha.nombre,
            horaInicio: _horaSeleccionada!,
            fechaTexto: '${_fecha.day}/${_fecha.month}/${_fecha.year}',
          ),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Text(widget.cancha.emoji, style: const TextStyle(fontSize: 32)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.cancha.nombre, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        Text('S/${widget.cancha.precioHoraDiurno.toStringAsFixed(0)} día • S/${widget.cancha.precioHoraNocturno.toStringAsFixed(0)} noche', style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w600, fontSize: 12)),
                      ],
                    ),
                  ),
                  if (widget.cancha.isFutbol)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: AppTheme.warning.withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: AppTheme.warning)),
                      child: const Text('Requiere Yape S/10', style: TextStyle(color: AppTheme.warning, fontSize: 11, fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  // Calendario compacto
                  TableCalendar(
                    firstDay: DateTime.now(),
                    lastDay: DateTime.now().add(const Duration(days: 60)),
                    focusedDay: _fecha,
                    selectedDayPredicate: (d) => isSameDay(d, _fecha),
                    calendarFormat: CalendarFormat.week,
                    availableCalendarFormats: const {CalendarFormat.week: 'Semana', CalendarFormat.month: 'Mes'},
                    startingDayOfWeek: StartingDayOfWeek.monday,
                    calendarStyle: const CalendarStyle(
                      selectedDecoration: BoxDecoration(color: AppTheme.primary, shape: BoxShape.circle),
                      todayDecoration: BoxDecoration(color: AppTheme.primaryLight, shape: BoxShape.circle),
                    ),
                    headerStyle: const HeaderStyle(formatButtonVisible: true, titleCentered: true, formatButtonDecoration: BoxDecoration(color: AppTheme.primary, borderRadius: BorderRadius.all(Radius.circular(8))), formatButtonTextStyle: TextStyle(color: Colors.white, fontSize: 11)),
                    onDaySelected: (selected, focused) {
                      setState(() {
                        _fecha = DateTime(selected.year, selected.month, selected.day);
                        _horaSeleccionada = null;
                      });
                    },
                  ),

                  const SizedBox(height: 16),

                  // Duración
                  const Text('Duración', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  Row(
                    children: AppConstants.duraciones.map((h) => Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setState(() { _duracion = h; _horaSeleccionada = null; }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: _duracion == h ? AppTheme.primary : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: _duracion == h ? AppTheme.primary : Colors.grey.shade300),
                            ),
                            child: Text('$h hora${h > 1 ? 's' : ''}', textAlign: TextAlign.center,
                              style: TextStyle(color: _duracion == h ? Colors.white : Colors.black87, fontWeight: FontWeight.w600, fontSize: 13)),
                          ),
                        ),
                      ),
                    )).toList(),
                  ),

                  const SizedBox(height: 16),
                  const Text('Horarios disponibles', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),

                  // Horarios
                  StreamBuilder<List<String>>(
                    stream: context.read<ReservaProvider>().horariosOcupadosStream(widget.cancha.id, _fecha),
                    builder: (context, snapshot) {
                      final ocupadas = snapshot.data ?? [];
                      return Wrap(
                        spacing: 8, runSpacing: 8,
                        children: AppConstants.horarios.map((hora) {
                          final horaInicioInt = int.parse(hora.split(':')[0]);

                          // Bloquear si la reserva (con esta duración) excede el cierre (23:00)
                          bool excedeCierre = horaInicioInt + _duracion > 23;

                          // Verificar si alguna hora en el rango de duración está ocupada
                          bool bloqueado = excedeCierre;
                          if (!bloqueado) {
                            for (int i = 0; i < _duracion; i++) {
                              final h = horaInicioInt + i;
                              if (ocupadas.contains('${h.toString().padLeft(2, '0')}:00')) {
                                bloqueado = true;
                                break;
                              }
                            }
                          }
                          final seleccionado = _horaSeleccionada == hora;

                          return GestureDetector(
                            onTap: bloqueado ? null : () => setState(() => _horaSeleccionada = hora),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                              decoration: BoxDecoration(
                                color: bloqueado ? Colors.grey.shade200 : seleccionado ? AppTheme.primary : AppTheme.success.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: bloqueado ? Colors.grey.shade300 : seleccionado ? AppTheme.primary : AppTheme.success.withOpacity(0.4)),
                              ),
                              child: Column(
                                children: [
                                  Text(hora, style: TextStyle(
                                    color: bloqueado ? Colors.grey.shade400 : seleccionado ? Colors.white : AppTheme.success,
                                    fontWeight: FontWeight.w600, fontSize: 13,
                                  )),
                                  Text(bloqueado ? '🔒' : '✓', style: const TextStyle(fontSize: 10)),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // Resumen y botón
                  if (_horaSeleccionada != null) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.primary.withOpacity(0.2)),
                      ),
                      child: Column(
                        children: [
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            const Text('Fecha:', style: TextStyle(color: Colors.grey)),
                            Text(DateFormat('dd/MM/yyyy').format(_fecha), style: const TextStyle(fontWeight: FontWeight.w600)),
                          ]),
                          const SizedBox(height: 4),
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            const Text('Horario:', style: TextStyle(color: Colors.grey)),
                            Text('$_horaSeleccionada - $_horaFin', style: const TextStyle(fontWeight: FontWeight.w600)),
                          ]),
                          const SizedBox(height: 4),
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            const Text('Total:', style: TextStyle(color: Colors.grey)),
                            Text('S/ ${_precioTotal.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary, fontSize: 16)),
                          ]),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  Consumer<ReservaProvider>(
                    builder: (_, p, __) => PrimaryButton(
                      text: _horaSeleccionada == null
                          ? 'Selecciona un horario'
                          : widget.cancha.isFutbol
                              ? 'Continuar con pago Yape'
                              : 'Confirmar reserva',
                      onPressed: _horaSeleccionada != null ? () => _confirmar(context) : null,
                      isLoading: p.isLoading,
                      icon: widget.cancha.isFutbol ? Icons.payment : Icons.check_circle_outline,
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
