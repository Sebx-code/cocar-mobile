import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/trip.dart';

import '../../providers/auth_provider.dart';
import '../../services/trip_service.dart';
import '../../services/booking_service.dart';
import '../../services/message_service.dart';
import '../../utils/app_theme.dart';

class TripDetailScreen extends StatefulWidget {
  final int tripId;
  const TripDetailScreen({super.key, required this.tripId});
  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen> {
  Trip? _trip;
  bool _loading = true;
  int _seats = 1;
  String _paymentMethod = 'cash';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final trip = await TripService.getTripById(widget.tripId);
      if (mounted) setState(() { _trip = trip; _loading = false; });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _book() async {
    if (_trip == null) return;
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    // Vérifier si déjà réservé
    final myBooking = _trip!.bookings?.where((b) => b.passengerId == user.id).firstOrNull;
    if (myBooking != null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vous avez déjà réservé ce trajet')));
      return;
    }

    final totalPrice = _trip!.pricePerSeat * _seats;
    final confirm = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _BookingSheet(
        trip: _trip!,
        seats: _seats,
        totalPrice: totalPrice,
        paymentMethod: _paymentMethod,
        onSeatsChanged: (s) => setState(() => _seats = s),
        onMethodChanged: (m) => setState(() => _paymentMethod = m),
      ),
    );

    if (confirm == true && mounted) {
      try {
        await BookingService.createBooking(
          tripId: _trip!.id,
          seatsBooked: _seats,
          totalPrice: totalPrice,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Réservation envoyée ! En attente de confirmation.')));
          context.go('/my-bookings');
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
      }
    }
  }

  Future<void> _contactDriver() async {
    if (_trip?.driver == null) return;
    try {
      final conv = await MessageService.getOrCreateConversation(
        tripId: _trip!.id,
        otherUserId: _trip!.driver!.id,
      );
      if (mounted) context.go('/conversations/${conv.id}');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = context.watch<AuthProvider>().user;
    final isDriver = _trip?.driverId == user?.id;
    final fmt = NumberFormat('#,###');

    return Scaffold(
      appBar: AppBar(title: const Text('Détail du trajet')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _trip == null
              ? const Center(child: Text('Trajet introuvable'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Route principale
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.trip_origin, color: AppTheme.primary),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(_trip!.departureCity,
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(fontWeight: FontWeight.bold)),
                                        Text(_trip!.departureAddress,
                                            style: theme.textTheme.bodySmall),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.location_on, color: AppTheme.error),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(_trip!.arrivalCity,
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(fontWeight: FontWeight.bold)),
                                        Text(_trip!.arrivalAddress,
                                            style: theme.textTheme.bodySmall),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  const Icon(Icons.calendar_today, size: 16),
                                  const SizedBox(width: 8),
                                  Text('${_trip!.departureDate} à ${_trip!.departureTime}'),
                                  const Spacer(),
                                  Text('${fmt.format(_trip!.pricePerSeat)} FCFA/place',
                                      style: TextStyle(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Conducteur
                      if (_trip!.driver != null)
                        Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundImage: _trip!.driver!.avatar != null
                                  ? NetworkImage(_trip!.driver!.avatar!)
                                  : null,
                              child: _trip!.driver!.avatar == null
                                  ? Text(_trip!.driver!.name.substring(0, 1))
                                  : null,
                            ),
                            title: Text(_trip!.driver!.name,
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Row(
                              children: [
                                ...List.generate(
                                    _trip!.driver!.credibilityStars,
                                    (_) => const Icon(Icons.star, color: Colors.amber, size: 14)),
                                const SizedBox(width: 4),
                                Text(_trip!.driver!.rating.toStringAsFixed(1)),
                              ],
                            ),
                            trailing: !isDriver
                                ? IconButton(
                                    icon: const Icon(Icons.chat_outlined),
                                    onPressed: _contactDriver,
                                  )
                                : null,
                          ),
                        ),
                      const SizedBox(height: 12),

                      // Infos
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Informations', style: theme.textTheme.titleSmall),
                              const SizedBox(height: 12),
                              _InfoRow(icon: Icons.event_seat,
                                  label: '${_trip!.availableSeats} place(s) disponible(s)'),
                              if (_trip!.vehicle != null)
                                _InfoRow(icon: Icons.directions_car,
                                    label: '${_trip!.vehicle!.brand} ${_trip!.vehicle!.model ?? ''} - ${_trip!.vehicle!.color}'),
                              if (_trip!.description != null && _trip!.description!.isNotEmpty)
                                _InfoRow(icon: Icons.notes, label: _trip!.description!),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Options
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _OptionChip(icon: Icons.luggage, label: 'Bagages', enabled: _trip!.luggageAllowed),
                              _OptionChip(icon: Icons.pets, label: 'Animaux', enabled: _trip!.petsAllowed),
                              _OptionChip(icon: Icons.music_note, label: 'Musique', enabled: _trip!.musicAllowed),
                              _OptionChip(icon: Icons.ac_unit, label: 'Climatisation', enabled: _trip!.airConditioning),
                              _OptionChip(icon: Icons.smoke_free, label: 'Fumeurs', enabled: _trip!.smokingAllowed),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Bouton réserver
                      if (!isDriver && _trip!.isAvailable)
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _book,
                            icon: const Icon(Icons.bookmark_add),
                            label: const Text('Réserver ce trajet'),
                          ),
                        ),

                      if (isDriver)
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => context.go('/driver-bookings'),
                            icon: const Icon(Icons.people),
                            label: const Text('Voir les réservations'),
                          ),
                        ),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoRow({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Theme.of(context).colorScheme.outline),
          const SizedBox(width: 8),
          Expanded(child: Text(label)),
        ],
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  const _OptionChip({required this.icon, required this.label, required this.enabled});
  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 14, color: enabled ? Colors.green : Colors.grey),
      label: Text(label, style: TextStyle(color: enabled ? null : Colors.grey, fontSize: 12)),
      backgroundColor: enabled
          ? Colors.green.withValues(alpha: 0.1)
          : Theme.of(context).colorScheme.surfaceContainerHighest,
    );
  }
}

class _BookingSheet extends StatefulWidget {
  final Trip trip;
  final int seats;
  final int totalPrice;
  final String paymentMethod;
  final void Function(int) onSeatsChanged;
  final void Function(String) onMethodChanged;
  const _BookingSheet({
    required this.trip,
    required this.seats,
    required this.totalPrice,
    required this.paymentMethod,
    required this.onSeatsChanged,
    required this.onMethodChanged,
  });
  @override
  State<_BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends State<_BookingSheet> {
  late int _seats;
  late String _method;

  @override
  void initState() {
    super.initState();
    _seats = widget.seats;
    _method = widget.paymentMethod;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalPrice = widget.trip.pricePerSeat * _seats;
    final fmt = NumberFormat('#,###');

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Réserver ce trajet',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),

            // Nombre de places
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Nombre de places'),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: _seats > 1 ? () => setState(() => _seats--) : null,
                    ),
                    Text('$_seats', style: theme.textTheme.titleMedium),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: _seats < widget.trip.availableSeats
                          ? () => setState(() => _seats++)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Mode de paiement
            DropdownButtonFormField<String>(
              initialValue: _method,
              decoration: const InputDecoration(labelText: 'Mode de paiement'),
              items: const [
                DropdownMenuItem(value: 'cash', child: Text('Espèces')),
                DropdownMenuItem(value: 'mtn_money', child: Text('MTN Mobile Money')),
                DropdownMenuItem(value: 'orange_money', child: Text('Orange Money')),
                DropdownMenuItem(value: 'wallet', child: Text('Portefeuille CoCar')),
              ],
              onChanged: (v) { if (v != null) setState(() => _method = v); },
            ),
            const SizedBox(height: 20),

            // Total
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total à payer'),
                  Text('${fmt.format(totalPrice)} FCFA',
                      style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 20)),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Annuler'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Confirmer'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
