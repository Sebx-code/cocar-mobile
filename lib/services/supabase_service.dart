import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/supabase_config.dart';

/// Client Supabase global - accès depuis n'importe où dans l'app
final supabase = Supabase.instance.client;

/// Service de base Supabase avec helpers communs
class SupabaseService {
  static SupabaseClient get client => Supabase.instance.client;
  static User? get currentUser => client.auth.currentUser;
  static String? get currentUserId => currentUser?.id;

  /// Initialise Supabase (à appeler dans main())
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: SupabaseConfig.supabaseUrl,
      anonKey: SupabaseConfig.supabaseAnonKey,
      // Le SDK Supabase Flutter intercepte automatiquement
      // io.supabase.cocar://login-callback grâce au scheme
      // déclaré dans AndroidManifest.xml et Info.plist
      realtimeClientOptions: const RealtimeClientOptions(
        logLevel: RealtimeLogLevel.info,
      ),
      debug: false,
    );
  }

  /// Upload une image vers Supabase Storage
  /// Retourne l'URL publique du fichier uploadé
  static Future<String> uploadFile({
    required String bucket,
    required String path,
    required Uint8List fileBytes,
    String contentType = 'image/jpeg',
  }) async {
    await client.storage.from(bucket).uploadBinary(
      path,
      fileBytes,
      fileOptions: FileOptions(contentType: contentType, upsert: true),
    );
    return client.storage.from(bucket).getPublicUrl(path);
  }

  /// Supprime un fichier du storage
  static Future<void> deleteFile({
    required String bucket,
    required String path,
  }) async {
    await client.storage.from(bucket).remove([path]);
  }

  /// Retourne l'URL publique d'un fichier storage
  static String getPublicUrl(String bucket, String path) {
    return client.storage.from(bucket).getPublicUrl(path);
  }

  /// Parse une erreur Supabase en message lisible
  static String parseError(dynamic e) {
    if (e is PostgrestException) {
      switch (e.code) {
        case '23505': return 'Cette donnée existe déjà.';
        case '23503': return 'Référence invalide.';
        case '42501': return 'Permission refusée.';
        default: return e.message;
      }
    }
    if (e is AuthException) return e.message;
    return e.toString();
  }
}
