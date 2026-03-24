import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../models/booking.dart';
import '../../services/booking_service.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});
  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  List<Booking> _bookings = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final bookings = await BookingService.getMyBookings();
      if (mounted) setState(() { _bookings = bookings; _loading = false; });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancel(Booking b) async {
    final ctrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Annuler la réservation'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'Raison (optionnel)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Retour')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Annuler la réservation'),
          ),
        ],
      ),
    );
    if (reason == null) return;
    try {
      await BookingService.cancelBooking(b.id, reason: reason);
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Mes réservations')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _bookings.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.bookmark_outline, size: 64, color: theme.colorScheme.outline),
                          const SizedBox(height: 12),
                          const Text('Aucune réservation'),
                          const SizedBox(height: 16),
                          FilledButton(onPressed: () => context.go('/feed'), child: const Text('Chercher un trajet')),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _bookings.length,
                      itemBuilder: (ctx, i) {
                        final b = _bookings[i];
                        final trip = b.trip;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        trip != null ? '${trip.departureCity} → ${trip.arrivalCity}' : 'Réservation #${b.id}',
                                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    _StatusBadge(status: b.status),
                                  ],
                                ),
                                if (trip != null) ...[
                                  const SizedBox(height: 6),
                                  Text('${trip.departureDate} à ${trip.departureTime}',
                                      style: theme.textTheme.bodySmall),
                                ],
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(Icons.event_seat, size: 14, color: theme.colorScheme.outline),
                                    const SizedBox(width: 4),
                                    Text('${b.seatsBooked} place(s)'),
                                    const SizedBox(width: 16),
                                    Icon(Icons.payments_outlined, size: 14, color: theme.colorScheme.outline),
                                    const SizedBox(width: 4),
                                    Text('${NumberFormat('#,###').format(b.totalPrice)} FCFA',
                                        style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                if (b.status == 'confirmed' && b.passengerCode != null) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: Colors.green),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.qr_code, color: Colors.green),
                                        const SizedBox(width: 8),
                                        Text('Code passager: ${b.passengerCode}',
                                            style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 16)),
                                      ],
                                    ),
                                  ),
                                ],
                                if (b.status == 'pending' || b.status == 'confirmed') ...[
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      if (trip != null)
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: () => context.go('/trips/${trip.id}'),
                                            child: const Text('Voir trajet'),
                                          ),
                                        ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: OutlinedButton(
                                          style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                                          onPressed: () => _cancel(b),
                                          child: const Text('Annuler'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});
  @override
  Widget build(BuildContext context) {
    Color color;
    String label;
    switch (status) {
      case 'pending': color = Colors.orange; label = 'En attente'; break;
      case 'confirmed': color = Colors.green; label = 'Confirmée'; break;
      case 'rejected': color = Colors.red; label = 'Refusée'; break;
      case 'cancelled': color = Colors.grey; label = 'Annulée'; break;
      case 'completed': color = Colors.blue; label = 'Terminée'; break;
      default: color = Colors.grey; label = status;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 11)),
    );
  }
}
