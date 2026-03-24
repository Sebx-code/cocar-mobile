import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../services/trip_service.dart';
import '../../services/booking_service.dart';
import '../../services/notification_service.dart';
import '../../models/trip.dart';
import '../../models/booking.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Trip> _myTrips = [];
  List<Booking> _myBookings = [];
  int _unreadNotifs = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        TripService.getMyTrips(),
        BookingService.getMyBookings(),
        NotificationService.getUnreadCount(),
      ]);
      if (mounted) {
        setState(() {
          _myTrips = results[0] as List<Trip>;
          _myBookings = results[1] as List<Booking>;
          _unreadNotifs = results[2] as int;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final theme = Theme.of(context);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 160,
              floating: false,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                title: Text('Bonjour, ${user?.name.split(' ').first ?? ''}!'),
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary,
                        theme.colorScheme.secondary,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
              actions: [
                Stack(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.notifications_outlined),
                      onPressed: () => context.go('/notifications'),
                    ),
                    if (_unreadNotifs > 0)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.error,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$_unreadNotifs',
                            style: const TextStyle(
                                fontSize: 10, color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            if (_loading)
              const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()))
            else
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Stats rapides
                    Row(
                      children: [
                        _StatCard(
                          icon: Icons.directions_car,
                          label: 'Trajets',
                          value: '${_myTrips.length}',
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        _StatCard(
                          icon: Icons.bookmark,
                          label: 'Réservations',
                          value: '${_myBookings.length}',
                          color: theme.colorScheme.secondary,
                        ),
                        const SizedBox(width: 12),
                        _StatCard(
                          icon: Icons.star,
                          label: 'Note',
                          value: user?.rating.toStringAsFixed(1) ?? '—',
                          color: Colors.amber,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Actions rapides
                    Text('Actions rapides',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _ActionButton(
                            icon: Icons.search,
                            label: 'Chercher\nun trajet',
                            onTap: () => context.go('/search'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ActionButton(
                            icon: Icons.add_circle_outline,
                            label: 'Proposer\nun trajet',
                            onTap: () => context.go('/trips/create'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ActionButton(
                            icon: Icons.account_balance_wallet_outlined,
                            label: 'Mon\nwallet',
                            onTap: () => context.go('/wallet'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Mes derniers trajets
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Mes derniers trajets',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        TextButton(
                          onPressed: () => context.go('/my-trips'),
                          child: const Text('Voir tout'),
                        ),
                      ],
                    ),
                    if (_myTrips.isEmpty)
                      _EmptyCard(
                        message: 'Aucun trajet proposé',
                        icon: Icons.directions_car_outlined,
                        action: 'Proposer un trajet',
                        onTap: () => context.go('/trips/create'),
                      )
                    else
                      ..._myTrips.take(3).map((trip) => _TripMiniCard(trip: trip)),

                    const SizedBox(height: 24),

                    // Mes dernières réservations
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Mes réservations',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        TextButton(
                          onPressed: () => context.go('/my-bookings'),
                          child: const Text('Voir tout'),
                        ),
                      ],
                    ),
                    if (_myBookings.isEmpty)
                      _EmptyCard(
                        message: 'Aucune réservation',
                        icon: Icons.bookmark_outline,
                        action: 'Chercher un trajet',
                        onTap: () => context.go('/feed'),
                      )
                    else
                      ..._myBookings.take(3).map((b) => _BookingMiniCard(booking: b)),

                    const SizedBox(height: 32),
                  ]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _StatCard(
      {required this.icon,
      required this.label,
      required this.value,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              Text(label, style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ActionButton(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: theme.colorScheme.primary, size: 28),
            const SizedBox(height: 8),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _TripMiniCard extends StatelessWidget {
  final Trip trip;
  const _TripMiniCard({required this.trip});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.directions_car),
        title: Text('${trip.departureCity} → ${trip.arrivalCity}'),
        subtitle: Text(
            '${trip.departureDate} • ${trip.availableSeats} place(s) • ${NumberFormat('#,###').format(trip.pricePerSeat)} FCFA'),
        trailing: _StatusChip(status: trip.status),
        onTap: () => context.go('/trips/${trip.id}'),
      ),
    );
  }
}

class _BookingMiniCard extends StatelessWidget {
  final Booking booking;
  const _BookingMiniCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    final trip = booking.trip;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.bookmark),
        title: Text(trip != null
            ? '${trip.departureCity} → ${trip.arrivalCity}'
            : 'Réservation #${booking.id}'),
        subtitle: Text(
            '${booking.seatsBooked} place(s) • ${NumberFormat('#,###').format(booking.totalPrice)} FCFA'),
        trailing: _StatusChip(status: booking.status),
        onTap: () => context.go('/my-bookings'),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;
    switch (status) {
      case 'confirmed':
        color = Colors.green;
        label = 'Confirmé';
        break;
      case 'pending':
        color = Colors.orange;
        label = 'En attente';
        break;
      case 'cancelled':
        color = Colors.red;
        label = 'Annulé';
        break;
      case 'completed':
        color = Colors.blue;
        label = 'Terminé';
        break;
      case 'in_progress':
        color = Colors.purple;
        label = 'En cours';
        break;
      default:
        color = Colors.grey;
        label = status;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(label,
          style: TextStyle(color: color, fontSize: 10)),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String message;
  final IconData icon;
  final String action;
  final VoidCallback onTap;
  const _EmptyCard(
      {required this.message,
      required this.icon,
      required this.action,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(icon, size: 40, color: theme.colorScheme.outline),
            const SizedBox(height: 8),
            Text(message, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            TextButton(onPressed: onTap, child: Text(action)),
          ],
        ),
      ),
    );
  }
}
