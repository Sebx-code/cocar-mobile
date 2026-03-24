import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../models/trip.dart';
import '../../services/trip_service.dart';

class MyTripsScreen extends StatefulWidget {
  const MyTripsScreen({super.key});
  @override
  State<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends State<MyTripsScreen> {
  List<Trip> _trips = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  Future<void> _loadTrips() async {
    try {
      final trips = await TripService.getMyTrips();
      if (mounted) setState(() { _trips = trips; _loading = false; });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancelTrip(Trip trip) async {
    final reason = await _showReasonDialog();
    if (reason == null) return;
    try {
      await TripService.cancelTrip(trip.id, reason);
      _loadTrips();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur: $e')));
      }
    }
  }

  Future<String?> _showReasonDialog() async {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Raison d\'annulation'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'Entrez la raison...'),
          maxLines: 3,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Mes trajets')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/trips/create'),
        icon: const Icon(Icons.add),
        label: const Text('Nouveau trajet'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadTrips,
              child: _trips.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.directions_car_outlined,
                              size: 64, color: theme.colorScheme.outline),
                          const SizedBox(height: 12),
                          const Text('Aucun trajet proposé'),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: () => context.go('/trips/create'),
                            child: const Text('Proposer un trajet'),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _trips.length,
                      itemBuilder: (context, i) {
                        final trip = _trips[i];
                        final bookingsCount = trip.bookings?.length ?? 0;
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
                                        '${trip.departureCity} → ${trip.arrivalCity}',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    _StatusBadge(status: trip.status),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(Icons.calendar_today, size: 14),
                                    const SizedBox(width: 4),
                                    Text('${trip.departureDate} à ${trip.departureTime}'),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.event_seat, size: 14),
                                    const SizedBox(width: 4),
                                    Text('${trip.availableSeats}/${trip.totalSeats} places'),
                                    const SizedBox(width: 16),
                                    const Icon(Icons.people, size: 14),
                                    const SizedBox(width: 4),
                                    Text('$bookingsCount réservation(s)'),
                                    const Spacer(),
                                    Text(
                                      '${NumberFormat('#,###').format(trip.pricePerSeat)} FCFA',
                                      style: TextStyle(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => context.go('/trips/${trip.id}'),
                                        child: const Text('Détails'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => context.go('/driver-bookings'),
                                        child: const Text('Réservations'),
                                      ),
                                    ),
                                    if (trip.status == 'pending' || trip.status == 'confirmed')
                                      ...[
                                        const SizedBox(width: 8),
                                        IconButton(
                                          icon: const Icon(Icons.cancel_outlined,
                                              color: Colors.red),
                                          onPressed: () => _cancelTrip(trip),
                                        ),
                                      ],
                                  ],
                                ),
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
      case 'confirmed': color = Colors.green; label = 'Confirmé'; break;
      case 'in_progress': color = Colors.blue; label = 'En cours'; break;
      case 'completed': color = Colors.grey; label = 'Terminé'; break;
      case 'cancelled': color = Colors.red; label = 'Annulé'; break;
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
