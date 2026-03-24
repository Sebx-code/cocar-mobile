import 'user.dart';
import 'trip.dart';
import 'payment.dart';

class Booking {
  final int id;
  final int tripId;
  final String passengerId; // UUID Supabase
  final int seatsBooked;
  final int totalPrice;
  final String status;
  final String? message;
  final String? driverResponse;
  final String? pickupPoint;
  final String? dropoffPoint;
  final int? passengerCode;
  final String? cancellationReason;
  final bool driverConfirmedDeparture;
  final bool passengerConfirmedDeparture;
  final bool tripStarted;
  final bool passengerNoShow;
  final bool driverNoShow;
  final Trip? trip;
  final User? passenger;
  final Payment? payment;

  Booking({
    required this.id,
    required this.tripId,
    required this.passengerId,
    required this.seatsBooked,
    required this.totalPrice,
    required this.status,
    this.message,
    this.driverResponse,
    this.pickupPoint,
    this.dropoffPoint,
    this.passengerCode,
    this.cancellationReason,
    required this.driverConfirmedDeparture,
    required this.passengerConfirmedDeparture,
    required this.tripStarted,
    required this.passengerNoShow,
    required this.driverNoShow,
    this.trip,
    this.passenger,
    this.payment,
  });

  bool get isPaid => payment != null && payment!.status == 'completed';
  bool get bothConfirmed => driverConfirmedDeparture && passengerConfirmedDeparture;

  String get statusLabel {
    switch (status) {
      case 'pending': return 'En attente';
      case 'confirmed': return 'Confirmée';
      case 'rejected': return 'Rejetée';
      case 'cancelled': return 'Annulée';
      case 'completed': return 'Terminée';
      case 'in_progress': return 'En cours';
      default: return status;
    }
  }

  factory Booking.fromJson(Map<String, dynamic> json) {
    // payment peut être une liste (select avec jointure) ou un objet
    Payment? payment;
    if (json['payment'] != null) {
      if (json['payment'] is List && (json['payment'] as List).isNotEmpty) {
        payment = Payment.fromJson((json['payment'] as List).first);
      } else if (json['payment'] is Map) {
        payment = Payment.fromJson(json['payment']);
      }
    }

    return Booking(
      id: json['id'] ?? 0,
      tripId: json['trip_id'] ?? 0,
      passengerId: json['passenger_id']?.toString() ?? '',
      seatsBooked: json['seats_booked'] ?? 1,
      totalPrice: json['total_price'] ?? 0,
      status: json['status'] ?? 'pending',
      message: json['message'],
      driverResponse: json['driver_response'],
      pickupPoint: json['pickup_point'],
      dropoffPoint: json['dropoff_point'],
      passengerCode: json['passenger_code'],
      cancellationReason: json['cancellation_reason'],
      driverConfirmedDeparture: json['driver_confirmed_departure'] == true,
      passengerConfirmedDeparture: json['passenger_confirmed_departure'] == true,
      tripStarted: json['trip_started'] == true,
      passengerNoShow: json['passenger_no_show'] == true,
      driverNoShow: json['driver_no_show'] == true,
      trip: json['trip'] != null ? Trip.fromJson(json['trip']) : null,
      passenger: json['passenger'] != null ? User.fromJson(json['passenger']) : null,
      payment: payment,
    );
  }
}
