import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/booking.dart';
import 'supabase_service.dart';

class BookingService {
  static final _db = SupabaseService.client;

  static const _bookingSelect = '''
    *,
    trip:trips(
      *,
      driver:profiles!trips_driver_id_fkey(*),
      vehicle:user_vehicles!trips_vehicle_id_fkey(*)
    ),
    passenger:profiles!bookings_passenger_id_fkey(*),
    payment:payments(*)
  ''';

  /// Récupère les réservations du passager connecté
  static Future<List<Booking>> getMyBookings() async {
    final userId = SupabaseService.currentUserId!;
    final data = await _db
        .from('bookings')
        .select(_bookingSelect)
        .eq('passenger_id', userId)
        .order('created_at', ascending: false);

    return (data as List).map((e) => Booking.fromJson(e)).toList();
  }

  /// Récupère les réservations pour les trajets du conducteur connecté
  static Future<List<Booking>> getDriverBookings() async {
    final userId = SupabaseService.currentUserId!;

    // D'abord récupérer les IDs des trajets du conducteur
    final trips = await _db
        .from('trips')
        .select('id')
        .eq('driver_id', userId);

    final tripIds = (trips as List).map((t) => t['id']).toList();
    if (tripIds.isEmpty) return [];

    final data = await _db
        .from('bookings')
        .select(_bookingSelect)
        .inFilter('trip_id', tripIds)
        .order('created_at', ascending: false);

    return (data as List).map((e) => Booking.fromJson(e)).toList();
  }

  /// Récupère une réservation par ID
  static Future<Booking> getBookingById(dynamic bookingId) async {
    final data = await _db
        .from('bookings')
        .select(_bookingSelect)
        .eq('id', bookingId)
        .single();

    return Booking.fromJson(data);
  }

  /// Crée une réservation
  static Future<Booking> createBooking({
    required dynamic tripId,
    required int seatsBooked,
    required int totalPrice,
    String? message,
    String? pickupPoint,
    String? dropoffPoint,
  }) async {
    final userId = SupabaseService.currentUserId!;
    // Générer un code passager à 4 chiffres
    final passengerCode = 1000 + Random().nextInt(9000);

    final data = await _db
        .from('bookings')
        .insert({
          'trip_id': tripId,
          'passenger_id': userId,
          'seats_booked': seatsBooked,
          'total_price': totalPrice,
          'message': message,
          'pickup_point': pickupPoint,
          'dropoff_point': dropoffPoint,
          'passenger_code': passengerCode,
          'status': 'pending',
        })
        .select(_bookingSelect)
        .single();

    return Booking.fromJson(data);
  }

  /// Accepte une réservation (conducteur)
  static Future<Booking> acceptBooking(dynamic bookingId, {String? response}) async {
    final data = await _db
        .from('bookings')
        .update({
          'status': 'confirmed',
          'driver_response': response,
        })
        .eq('id', bookingId)
        .select(_bookingSelect)
        .single();

    // Créer une notification pour le passager
    final booking = Booking.fromJson(data);
    await _createNotification(
      userId: booking.passengerId.toString(),
      type: 'booking_confirmed',
      title: 'Réservation confirmée !',
      message: 'Votre réservation a été acceptée par le conducteur.',
      data: {'booking_id': bookingId},
    );

    return booking;
  }

  /// Rejette une réservation (conducteur)
  static Future<Booking> rejectBooking(dynamic bookingId, {String? reason}) async {
    final data = await _db
        .from('bookings')
        .update({
          'status': 'rejected',
          'driver_response': reason,
        })
        .eq('id', bookingId)
        .select(_bookingSelect)
        .single();

    final booking = Booking.fromJson(data);
    await _createNotification(
      userId: booking.passengerId.toString(),
      type: 'booking_rejected',
      title: 'Réservation refusée',
      message: 'Votre réservation a été refusée par le conducteur.',
      data: {'booking_id': bookingId},
    );

    return booking;
  }

  /// Annule une réservation (passager)
  static Future<Booking> cancelBooking(dynamic bookingId, {String? reason}) async {
    final data = await _db
        .from('bookings')
        .update({
          'status': 'cancelled',
          'cancellation_reason': reason,
        })
        .eq('id', bookingId)
        .eq('passenger_id', SupabaseService.currentUserId!)
        .select(_bookingSelect)
        .single();

    return Booking.fromJson(data);
  }

  /// Confirmation de départ par le conducteur
  static Future<void> driverConfirmDeparture(dynamic bookingId) async {
    await _db
        .from('bookings')
        .update({'driver_confirmed_departure': true})
        .eq('id', bookingId);
  }

  /// Confirmation de départ par le passager (avec code)
  static Future<bool> passengerConfirmDeparture(dynamic bookingId, int code) async {
    // Vérifier le code passager
    final booking = await _db
        .from('bookings')
        .select('passenger_code')
        .eq('id', bookingId)
        .single();

    if (booking['passenger_code'] != code) return false;

    await _db
        .from('bookings')
        .update({
          'passenger_confirmed_departure': true,
          'trip_started': true,
        })
        .eq('id', bookingId);

    return true;
  }

  /// Marquer no-show passager
  static Future<void> markPassengerNoShow(dynamic bookingId) async {
    await _db
        .from('bookings')
        .update({'passenger_no_show': true})
        .eq('id', bookingId);
  }

  /// Terminer une réservation
  static Future<void> completeBooking(dynamic bookingId) async {
    await _db
        .from('bookings')
        .update({'status': 'completed'})
        .eq('id', bookingId);
  }

  /// Écoute en temps réel les réservations d'un trajet
  static RealtimeChannel watchTripBookings(
      dynamic tripId, void Function(Map<String, dynamic>) onEvent) {
    return _db
        .channel('trip_bookings_$tripId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'bookings',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'trip_id',
            value: tripId,
          ),
          callback: (payload) => onEvent(payload.newRecord),
        )
        .subscribe();
  }

  /// Helper pour créer une notification
  static Future<void> _createNotification({
    required String userId,
    required String type,
    required String title,
    required String message,
    Map<String, dynamic>? data,
  }) async {
    try {
      await _db.from('notifications').insert({
        'user_id': userId,
        'type': type,
        'title': title,
        'message': message,
        'data': data,
        'is_read': false,
      });
    } catch (_) {}
  }
}
