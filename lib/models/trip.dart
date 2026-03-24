import 'user.dart';
import 'vehicle.dart';
import 'booking.dart';

class Trip {
  final int id;
  final String driverId; // UUID Supabase
  final int? vehicleId;
  final String departureCity;
  final String departureAddress;
  final double? departureLat;
  final double? departureLng;
  final String arrivalCity;
  final String arrivalAddress;
  final double? arrivalLat;
  final double? arrivalLng;
  final String departureDate;
  final String departureTime;
  final String? estimatedArrivalTime;
  final int availableSeats;
  final int totalSeats;
  final int pricePerSeat;
  final String? description;
  final bool luggageAllowed;
  final bool petsAllowed;
  final bool smokingAllowed;
  final bool musicAllowed;
  final bool airConditioning;
  final String status;
  final String? cancellationReason;
  final User? driver;
  final UserVehicle? vehicle;
  final List<Booking>? bookings;

  Trip({
    required this.id,
    required this.driverId,
    this.vehicleId,
    required this.departureCity,
    required this.departureAddress,
    this.departureLat,
    this.departureLng,
    required this.arrivalCity,
    required this.arrivalAddress,
    this.arrivalLat,
    this.arrivalLng,
    required this.departureDate,
    required this.departureTime,
    this.estimatedArrivalTime,
    required this.availableSeats,
    required this.totalSeats,
    required this.pricePerSeat,
    this.description,
    required this.luggageAllowed,
    required this.petsAllowed,
    required this.smokingAllowed,
    required this.musicAllowed,
    required this.airConditioning,
    required this.status,
    this.cancellationReason,
    this.driver,
    this.vehicle,
    this.bookings,
  });

  bool get isAvailable =>
      availableSeats > 0 &&
      (status == 'pending' || status == 'confirmed');

  factory Trip.fromJson(Map<String, dynamic> json) {
    // driver peut venir de profiles!trips_driver_id_fkey
    User? driver;
    if (json['driver'] != null) {
      driver = User.fromJson(json['driver'] is List
          ? (json['driver'] as List).first
          : json['driver']);
    }

    // vehicle peut venir de user_vehicles!trips_vehicle_id_fkey
    UserVehicle? vehicle;
    if (json['vehicle'] != null) {
      vehicle = UserVehicle.fromJson(json['vehicle'] is List
          ? (json['vehicle'] as List).first
          : json['vehicle']);
    }

    return Trip(
      id: json['id'] ?? 0,
      driverId: json['driver_id']?.toString() ?? '',
      vehicleId: json['vehicle_id'],
      departureCity: json['departure_city'] ?? '',
      departureAddress: json['departure_address'] ?? '',
      departureLat: json['departure_lat'] != null
          ? (json['departure_lat']).toDouble()
          : null,
      departureLng: json['departure_lng'] != null
          ? (json['departure_lng']).toDouble()
          : null,
      arrivalCity: json['arrival_city'] ?? '',
      arrivalAddress: json['arrival_address'] ?? '',
      arrivalLat: json['arrival_lat'] != null
          ? (json['arrival_lat']).toDouble()
          : null,
      arrivalLng: json['arrival_lng'] != null
          ? (json['arrival_lng']).toDouble()
          : null,
      departureDate: json['departure_date'] ?? '',
      departureTime: json['departure_time'] ?? '',
      estimatedArrivalTime: json['estimated_arrival_time'],
      availableSeats: json['available_seats'] ?? 0,
      totalSeats: json['total_seats'] ?? 0,
      pricePerSeat: json['price_per_seat'] ?? 0,
      description: json['description'],
      luggageAllowed: json['luggage_allowed'] == true,
      petsAllowed: json['pets_allowed'] == true,
      smokingAllowed: json['smoking_allowed'] == true,
      musicAllowed: json['music_allowed'] == true,
      airConditioning: json['air_conditioning'] == true,
      status: json['status'] ?? 'pending',
      cancellationReason: json['cancellation_reason'],
      driver: driver,
      vehicle: vehicle,
      bookings: json['bookings'] != null
          ? (json['bookings'] as List).map((b) => Booking.fromJson(b)).toList()
          : null,
    );
  }
}
