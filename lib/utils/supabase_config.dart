/// Configuration Supabase
/// Remplace ces valeurs par celles de ton projet Supabase
/// Dashboard: https://app.supabase.com → Settings → API
class SupabaseConfig {
  // URL du projet Supabase (ex: https://xyzcompany.supabase.co)
  static const String supabaseUrl = 'https://jxlgssjndbjfrfomcuyl.supabase.co';

  // Clé publique anon (safe à exposer dans le client)
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imp4bGdzc2puZGJqZnJmb21jdXlsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzIwMDk2ODgsImV4cCI6MjA4NzU4NTY4OH0.yvphNpoiPEAwQwLFpTHxGtM-Mx_ZBofVroq0lMQsUSA';

  // Bucket Supabase Storage pour les avatars et photos de véhicules
  static const String avatarsBucket = 'avatars';
  static const String vehiclesBucket = 'vehicles';
}
