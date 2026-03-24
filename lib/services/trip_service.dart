import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/trip.dart';
import 'supabase_service.dart';

class TripService {
  static final _db = SupabaseService.client;

  /// Récupère le fil d'actualité des trajets disponibles
  static Future<List<Trip>> getFeed({int page = 1, int limit = 20}) async {
    final offset = (page - 1) * limit;
    final now = DateTime.now();
    final today = '${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}';

    final data = await _db
        .from('trips')
        .select('''
          *,
          driver:profiles!trips_driver_id_fkey(*),
          vehicle:user_vehicles!trips_vehicle_id_fkey(*)
        ''')
        .gte('departure_date', today)
        .inFilter('status', ['pending', 'confirmed'])
        .gt('available_seats', 0)
        .order('departure_date', ascending: true)
        .order('departure_time', ascending: true)
        .range(offset, offset + limit - 1);

    return (data as List).map((e) => Trip.fromJson(e)).toList();
  }

  /// Recherche des trajets selon critères
  static Future<List<Trip>> searchTrips({
    required String departureCity,
    required String arrivalCity,
    String? date,
    int seats = 1,
  }) async {
    var query = _db
        .from('trips')
        .select('''
          *,
          driver:profiles!trips_driver_id_fkey(*),
          vehicle:user_vehicles!trips_vehicle_id_fkey(*)
        ''')
        .ilike('departure_city', '%$departureCity%')
        .ilike('arrival_city', '%$arrivalCity%')
        .inFilter('status', ['pending', 'confirmed'])
        .gte('available_seats', seats);

    if (date != null && date.isNotEmpty) {
      query = query.eq('departure_date', date);
    }

    final data = await query
        .order('departure_date', ascending: true)
        .order('departure_time', ascending: true);

    return (data as List).map((e) => Trip.fromJson(e)).toList();
  }

  /// Récupère les détails d'un trajet
  static Future<Trip> getTripById(dynamic tripId) async {
    final data = await _db
        .from('trips')
        .select('''
          *,
          driver:profiles!trips_driver_id_fkey(*),
          vehicle:user_vehicles!trips_vehicle_id_fkey(*),
          bookings(
            *,
            passenger:profiles!bookings_passenger_id_fkey(*),
            payment:payments(*)
          )
        ''')
        .eq('id', tripId)
        .single();

    return Trip.fromJson(data);
  }

  /// Récupère les trajets du conducteur connecté
  static Future<List<Trip>> getMyTrips() async {
    final userId = SupabaseService.currentUserId!;
    final data = await _db
        .from('trips')
        .select('''
          *,
          vehicle:user_vehicles!trips_vehicle_id_fkey(*),
          bookings(*, passenger:profiles!bookings_passenger_id_fkey(*))
        ''')
        .eq('driver_id', userId)
        .order('departure_date', ascending: false);

    return (data as List).map((e) => Trip.fromJson(e)).toList();
  }

  /// Crée un nouveau trajet
  static Future<Trip> createTrip(Map<String, dynamic> tripData) async {
    final userId = SupabaseService.currentUserId!;
    final payload = {
      ...tripData,
      'driver_id': userId,
      'available_seats': tripData['total_seats'],
    };

    final data = await _db
        .from('trips')
        .insert(payload)
        .select('''
          *,
          driver:profiles!trips_driver_id_fkey(*),
          vehicle:user_vehicles!trips_vehicle_id_fkey(*)
        ''')
        .single();

    return Trip.fromJson(data);
  }

  /// Met à jour un trajet
  static Future<Trip> updateTrip(dynamic tripId, Map<String, dynamic> data) async {
    final result = await _db
        .from('trips')
        .update(data)
        .eq('id', tripId)
        .eq('driver_id', SupabaseService.currentUserId!)
        .select('''
          *,
          driver:profiles!trips_driver_id_fkey(*),
          vehicle:user_vehicles!trips_vehicle_id_fkey(*)
        ''')
        .single();

    return Trip.fromJson(result);
  }

  /// Annule un trajet
  static Future<void> cancelTrip(dynamic tripId, String reason) async {
    await _db
        .from('trips')
        .update({'status': 'cancelled', 'cancellation_reason': reason})
        .eq('id', tripId)
        .eq('driver_id', SupabaseService.currentUserId!);
  }

  /// Démarre un trajet (passe en in_progress)
  static Future<void> startTrip(dynamic tripId) async {
    await _db
        .from('trips')
        .update({'status': 'in_progress'})
        .eq('id', tripId)
        .eq('driver_id', SupabaseService.currentUserId!);
  }

  /// Termine un trajet
  static Future<void> completeTrip(dynamic tripId) async {
    await _db
        .from('trips')
        .update({'status': 'completed'})
        .eq('id', tripId)
        .eq('driver_id', SupabaseService.currentUserId!);
  }

  /// Écoute en temps réel les mises à jour d'un trajet
  static RealtimeChannel watchTrip(dynamic tripId, void Function(Trip) onUpdate) {
    return _db
        .channel('trip_$tripId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'trips',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: tripId,
          ),
          callback: (payload) async {
            final trip = await getTripById(tripId);
            onUpdate(trip);
          },
        )
        .subscribe();
  }
}
