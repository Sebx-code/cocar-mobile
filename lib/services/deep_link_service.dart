import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Service de gestion des Deep Links entrants.
///
/// Gère 3 types de liens :
///   1. io.supabase.cocar://login-callback  → Auth Supabase (OAuth, magic link, reset password)
///   2. cocar://trips/42                    → Navigation dans l'app (custom scheme)
///   3. https://cocar.cm/trips/42           → Navigation dans l'app (Universal Link)
///
/// GoRouter intercepte automatiquement les types 2 et 3 grâce à
/// la configuration dans AndroidManifest.xml et Info.plist.
/// Ce service gère les callbacks Supabase Auth (type 1).
class DeepLinkService {
  static final DeepLinkService _instance = DeepLinkService._internal();
  factory DeepLinkService() => _instance;
  DeepLinkService._internal();

  /// Callback appelé quand un deep link de navigation est reçu.
  /// Retourne le path GoRouter à naviguer (ex: '/trips/42').
  ValueChanged<String>? onNavigationDeepLink;

  /// Initialise l'écoute des deep links Supabase Auth.
  /// À appeler dans main() après Supabase.initialize().
  void init() {
    // Supabase Flutter gère automatiquement les callbacks Auth
    // (io.supabase.cocar://login-callback) en interne via le SDK.
    // On écoute les changements d'état d'auth pour réagir.
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      final event = data.event;
      debugPrint('[DeepLinkService] Auth event: $event');

      switch (event) {
        case AuthChangeEvent.passwordRecovery:
          // L'utilisateur a cliqué sur "Réinitialiser le mot de passe"
          // Naviguer vers l'écran de changement de mot de passe
          onNavigationDeepLink?.call('/settings?action=reset-password');
          break;
        case AuthChangeEvent.signedIn:
          // Connexion réussie (après OAuth ou magic link)
          onNavigationDeepLink?.call('/dashboard');
          break;
        case AuthChangeEvent.userUpdated:
          debugPrint('[DeepLinkService] Utilisateur mis à jour');
          break;
        default:
          break;
      }
    });
  }

  /// Convertit une URL deep link en path GoRouter.
  ///
  /// Exemples :
  ///   cocar://trips/42            →  /trips/42
  ///   cocar://search?dep=Douala   →  /search?dep=Douala
  ///   cocar://profile             →  /profile
  ///   https://cocar.cm/trips/42   →  /trips/42
  static String? urlToPath(String url) {
    try {
      final uri = Uri.parse(url);

      // Custom scheme cocar://
      if (uri.scheme == 'cocar') {
        final path = uri.host.isNotEmpty ? '/${uri.host}${uri.path}' : uri.path;
        final query = uri.query.isNotEmpty ? '?${uri.query}' : '';
        return '$path$query';
      }

      // Universal Links https://cocar.cm/
      if (uri.scheme == 'https' &&
          (uri.host == 'cocar.cm' || uri.host == 'www.cocar.cm')) {
        final query = uri.query.isNotEmpty ? '?${uri.query}' : '';
        return '${uri.path}$query';
      }

      return null;
    } catch (_) {
      return null;
    }
  }
}
