class User {
  final String id; // UUID Supabase
  final String name;
  final String email;
  final String? phone;
  final String role;
  final String? avatar;
  final String? bio;
  final bool isVerified;
  final double rating;
  final int credibilityPoints;
  final int totalPositivePoints;
  final int totalNegativePoints;
  final int totalTripsAsDriver;
  final int totalTripsAsPassenger;
  final String? verificationStatus;

  User({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    required this.role,
    this.avatar,
    this.bio,
    required this.isVerified,
    required this.rating,
    required this.credibilityPoints,
    required this.totalPositivePoints,
    required this.totalNegativePoints,
    required this.totalTripsAsDriver,
    required this.totalTripsAsPassenger,
    this.verificationStatus,
  });

  bool get isAdmin => role == 'admin';

  int get credibilityStars {
    if (credibilityPoints >= 400) return 5;
    if (credibilityPoints >= 200) return 4;
    if (credibilityPoints >= 100) return 3;
    if (credibilityPoints >= 50) return 2;
    return 1;
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'],
      role: json['role'] ?? 'user',
      avatar: json['avatar'],
      bio: json['bio'],
      isVerified: json['is_verified'] == true,
      rating: (json['rating'] ?? 0.0).toDouble(),
      credibilityPoints: json['credibility_points'] ?? 100,
      totalPositivePoints: json['total_positive_points'] ?? 0,
      totalNegativePoints: json['total_negative_points'] ?? 0,
      totalTripsAsDriver: json['total_trips_as_driver'] ?? 0,
      totalTripsAsPassenger: json['total_trips_as_passenger'] ?? 0,
      verificationStatus: json['verification_status'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'role': role,
    'avatar': avatar,
    'bio': bio,
    'is_verified': isVerified,
    'rating': rating,
    'credibility_points': credibilityPoints,
  };
}
