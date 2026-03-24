import 'package:flutter/material.dart';
import '../../models/trip.dart';

import '../../utils/app_theme.dart';

class TripCard extends StatelessWidget {
  final Trip trip;
  final VoidCallback onTap;
  const TripCard({super.key, required this.trip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Route
            Row(children: [
              const Icon(Icons.location_on, color: AppTheme.primary, size: 16),
              const SizedBox(width: 6),
              Text(trip.departureCity, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.arrow_forward, color: AppTheme.textMuted, size: 14)),
              const Icon(Icons.location_on, color: AppTheme.error, size: 16),
              const SizedBox(width: 6),
              Text(trip.arrivalCity, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
            ]),
            const SizedBox(height: 10),
            // Date & time
            Row(children: [
              const Icon(Icons.calendar_today_outlined, color: AppTheme.textMuted, size: 14),
              const SizedBox(width: 6),
              Text(trip.departureDate, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
              const SizedBox(width: 12),
              const Icon(Icons.access_time, color: AppTheme.textMuted, size: 14),
              const SizedBox(width: 6),
              Text(trip.departureTime, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
            ]),
            const SizedBox(height: 12),
            const Divider(color: AppTheme.border, height: 1),
            const SizedBox(height: 12),
            // Driver & price
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              if (trip.driver != null)
                Row(children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppTheme.primary,
                    backgroundImage: trip.driver!.avatar != null
                        ? NetworkImage(trip.driver!.avatar!)
                        : null,
                    child: trip.driver!.avatar == null
                        ? Text(trip.driver!.name.isNotEmpty ? trip.driver!.name[0].toUpperCase() : 'D',
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700))
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(trip.driver!.name, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
                    Row(children: [
                      ...List.generate(trip.driver!.credibilityStars, (_) => const Icon(Icons.star, color: Colors.amber, size: 11)),
                      const SizedBox(width: 4),
                      Text(trip.driver!.rating.toStringAsFixed(1), style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                    ]),
                  ]),
                ]),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${trip.pricePerSeat} FCFA', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
                Text('${trip.availableSeats} place${trip.availableSeats > 1 ? 's' : ''} dispo.', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
              ]),
            ]),
            // Amenities
            if (trip.luggageAllowed || trip.petsAllowed || trip.airConditioning || trip.musicAllowed) ...[
              const SizedBox(height: 10),
              Wrap(spacing: 6, children: [
                if (trip.luggageAllowed) const _Chip(icon: Icons.luggage_outlined, label: 'Bagages'),
                if (trip.petsAllowed) const _Chip(icon: Icons.pets, label: 'Animaux'),
                if (trip.airConditioning) const _Chip(icon: Icons.ac_unit, label: 'Clim'),
                if (trip.musicAllowed) const _Chip(icon: Icons.music_note_outlined, label: 'Musique'),
              ]),
            ],
          ]),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Chip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: AppTheme.surfaceLight, borderRadius: BorderRadius.circular(6)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 11, color: AppTheme.textMuted),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
      ]),
    );
  }
}
