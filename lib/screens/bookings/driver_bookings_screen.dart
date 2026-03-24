import 'package:flutter/material.dart';

import 'package:intl/intl.dart';
import '../../models/booking.dart';
import '../../services/booking_service.dart';

class DriverBookingsScreen extends StatefulWidget {
  const DriverBookingsScreen({super.key});
  @override
  State<DriverBookingsScreen> createState() => _DriverBookingsScreenState();
}

class _DriverBookingsScreenState extends State<DriverBookingsScreen> {
  List<Booking> _bookings = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final bookings = await BookingService.getDriverBookings();
      if (mounted) setState(() { _bookings = bookings; _loading = false; });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _accept(Booking b) async {
    final ctrl = TextEditingController();
    final response = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Accepter la réservation'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Message au passager (optionnel)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Retour')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('Accepter')),
        ],
      ),
    );
    if (response == null) return;
    try {
      await BookingService.acceptBooking(b.id, response: response);
      _load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Réservation acceptée !')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }

  Future<void> _reject(Booking b) async {
    final ctrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Refuser la réservation'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Raison du refus')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Retour')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Refuser'),
          ),
        ],
      ),
    );
    if (reason == null) return;
    try {
      await BookingService.rejectBooking(b.id, reason: reason);
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pending = _bookings.where((b) => b.status == 'pending').toList();
    final others = _bookings.where((b) => b.status != 'pending').toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Réservations reçues')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _bookings.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.people_outline, size: 64, color: theme.colorScheme.outline),
                          const SizedBox(height: 12),
                          const Text('Aucune réservation reçue'),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        if (pending.isNotEmpty) ...[
                          Text('En attente (${pending.length})',
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          ...pending.map((b) => _BookingCard(booking: b, onAccept: () => _accept(b), onReject: () => _reject(b))),
                          const SizedBox(height: 16),
                        ],
                        if (others.isNotEmpty) ...[
                          Text('Autres', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          ...others.map((b) => _BookingCard(booking: b)),
                        ],
                      ],
                    ),
            ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final Booking booking;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  const _BookingCard({required this.booking, this.onAccept, this.onReject});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final b = booking;
    final passenger = b.passenger;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundImage: passenger?.avatar != null ? NetworkImage(passenger!.avatar!) : null,
                  child: passenger?.avatar == null ? Text(passenger?.name.substring(0, 1) ?? '?') : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(passenger?.name ?? 'Passager', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                      if (b.trip != null)
                        Text('${b.trip!.departureCity} → ${b.trip!.arrivalCity}', style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                _StatusBadge(status: b.status),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.event_seat, size: 14),
                const SizedBox(width: 4),
                Text('${b.seatsBooked} place(s)'),
                const SizedBox(width: 16),
                const Icon(Icons.payments_outlined, size: 14),
                const SizedBox(width: 4),
                Text('${NumberFormat('#,###').format(b.totalPrice)} FCFA',
                    style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
              ],
            ),
            if (b.message != null && b.message!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('"${b.message}"', style: theme.textTheme.bodySmall),
              ),
            ],
            if (b.status == 'pending') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: onAccept,
                      child: const Text('Accepter'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                      onPressed: onReject,
                      child: const Text('Refuser'),
                    ),
                  ),
                ],
              ),
            ],
          ],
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 10)),
    );
  }
}
