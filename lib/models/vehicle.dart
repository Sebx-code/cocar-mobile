class UserVehicle {
  final int id;
  final String userId;
  final String brand;
  final String? model;
  final String color;
  final String registrationNumber;
  final int seats;
  final int? year;
  final bool isDefault;
  final List<VehiclePhoto>? photos;

  UserVehicle({
    required this.id,
    required this.userId,
    required this.brand,
    this.model,
    required this.color,
    required this.registrationNumber,
    required this.seats,
    this.year,
    required this.isDefault,
    this.photos,
  });

  String get displayName => '$brand ${model ?? ''}'.trim();

  String? get primaryPhotoUrl {
    if (photos == null || photos!.isEmpty) return null;
    return photos!.first.photoUrl;
  }

  factory UserVehicle.fromJson(Map<String, dynamic> json) {
    return UserVehicle(
      id: json['id'] ?? 0,
      userId: json['user_id']?.toString() ?? '',
      brand: json['brand'] ?? '',
      model: json['model'],
      color: json['color'] ?? '',
      registrationNumber: json['registration_number'] ?? '',
      seats: json['seats'] ?? 4,
      year: json['year'],
      isDefault: json['is_default'] == true,
      photos: json['photos'] != null
          ? (json['photos'] as List).map((p) => VehiclePhoto.fromJson(p)).toList()
          : null,
    );
  }
}

class VehiclePhoto {
  final int id;
  final int vehicleId;
  final String photoUrl;

  VehiclePhoto({
    required this.id,
    required this.vehicleId,
    required this.photoUrl,
  });

  factory VehiclePhoto.fromJson(Map<String, dynamic> json) {
    return VehiclePhoto(
      id: json['id'] ?? 0,
      vehicleId: json['vehicle_id'] ?? 0,
      photoUrl: json['photo_url'] ?? '',
    );
  }
}
