import 'dart:typed_data';
import '../models/vehicle.dart';
import '../utils/supabase_config.dart';
import 'supabase_service.dart';

class VehicleService {
  static final _db = SupabaseService.client;

  /// Récupère les véhicules de l'utilisateur connecté
  static Future<List<UserVehicle>> getMyVehicles() async {
    final userId = SupabaseService.currentUserId!;
    final data = await _db
        .from('user_vehicles')
        .select('*, photos:user_vehicle_photos(*)')
        .eq('user_id', userId)
        .order('is_default', ascending: false)
        .order('created_at', ascending: false);

    return (data as List).map((e) => UserVehicle.fromJson(e)).toList();
  }

  /// Récupère un véhicule par ID
  static Future<UserVehicle> getVehicleById(dynamic vehicleId) async {
    final data = await _db
        .from('user_vehicles')
        .select('*, photos:user_vehicle_photos(*)')
        .eq('id', vehicleId)
        .single();
    return UserVehicle.fromJson(data);
  }

  /// Crée un véhicule
  static Future<UserVehicle> createVehicle(Map<String, dynamic> vehicleData) async {
    final userId = SupabaseService.currentUserId!;

    // Si c'est le premier véhicule, le mettre par défaut
    final existing = await _db
        .from('user_vehicles')
        .select('id')
        .eq('user_id', userId);

    final isFirst = (existing as List).isEmpty;

    final data = await _db
        .from('user_vehicles')
        .insert({
          ...vehicleData,
          'user_id': userId,
          'is_default': isFirst ? true : (vehicleData['is_default'] ?? false),
        })
        .select('*, photos:user_vehicle_photos(*)')
        .single();

    return UserVehicle.fromJson(data);
  }

  /// Met à jour un véhicule
  static Future<UserVehicle> updateVehicle(
      dynamic vehicleId, Map<String, dynamic> data) async {
    final result = await _db
        .from('user_vehicles')
        .update(data)
        .eq('id', vehicleId)
        .eq('user_id', SupabaseService.currentUserId!)
        .select('*, photos:user_vehicle_photos(*)')
        .single();
    return UserVehicle.fromJson(result);
  }

  /// Supprime un véhicule
  static Future<void> deleteVehicle(dynamic vehicleId) async {
    await _db
        .from('user_vehicles')
        .delete()
        .eq('id', vehicleId)
        .eq('user_id', SupabaseService.currentUserId!);
  }

  /// Définit un véhicule comme véhicule par défaut
  static Future<void> setDefaultVehicle(dynamic vehicleId) async {
    final userId = SupabaseService.currentUserId!;
    // Retirer le défaut de tous les véhicules
    await _db
        .from('user_vehicles')
        .update({'is_default': false})
        .eq('user_id', userId);
    // Définir le nouveau défaut
    await _db
        .from('user_vehicles')
        .update({'is_default': true})
        .eq('id', vehicleId)
        .eq('user_id', userId);
  }

  /// Upload une photo de véhicule
  static Future<String> uploadVehiclePhoto(
      dynamic vehicleId, Uint8List bytes, String extension) async {
    final userId = SupabaseService.currentUserId!;
    final path =
        '$userId/$vehicleId/${DateTime.now().millisecondsSinceEpoch}.$extension';

    final url = await SupabaseService.uploadFile(
      bucket: SupabaseConfig.vehiclesBucket,
      path: path,
      fileBytes: bytes,
      contentType: 'image/$extension',
    );

    // Enregistrer la photo en base
    await _db.from('user_vehicle_photos').insert({
      'vehicle_id': vehicleId,
      'photo_url': url,
    });

    return url;
  }

  /// Supprime une photo de véhicule
  static Future<void> deleteVehiclePhoto(dynamic photoId, String photoUrl) async {
    await _db.from('user_vehicle_photos').delete().eq('id', photoId);
    // Extraire le path du storage depuis l'URL
    final uri = Uri.parse(photoUrl);
    final segments = uri.pathSegments;
    final storageIndex =
        segments.indexWhere((s) => s == SupabaseConfig.vehiclesBucket);
    if (storageIndex >= 0 && storageIndex < segments.length - 1) {
      final storagePath = segments.sublist(storageIndex + 1).join('/');
      await SupabaseService.deleteFile(
          bucket: SupabaseConfig.vehiclesBucket, path: storagePath);
    }
  }
}
