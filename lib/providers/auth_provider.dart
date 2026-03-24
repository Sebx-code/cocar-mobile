import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user.dart' as model;
import '../services/supabase_service.dart';
import '../utils/supabase_config.dart';

class AuthProvider extends ChangeNotifier {
  model.User? _user;
  bool _isLoading = false;
  bool _isAuthenticated = false;
  String? _error;

  model.User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  String? get error => _error;

  /// Initialise l'auth en écoutant les changements de session Supabase
  Future<void> init() async {
    // Écouter les changements d'état d'authentification
    supabase.auth.onAuthStateChange.listen((data) async {
      final session = data.session;
      if (session != null) {
        await _fetchProfile(session.user.id);
        _isAuthenticated = true;
      } else {
        _user = null;
        _isAuthenticated = false;
      }
      notifyListeners();
    });

    // Vérifier la session existante
    final session = supabase.auth.currentSession;
    if (session != null) {
      await _fetchProfile(session.user.id);
      _isAuthenticated = true;
      notifyListeners();
    }
  }

  /// Connexion avec email + mot de passe
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final response = await supabase.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      if (response.user != null) {
        await _fetchProfile(response.user!.id);
        _isAuthenticated = true;
        _isLoading = false;
        notifyListeners();
        return true;
      }
      throw Exception('Connexion échouée');
    } on AuthException catch (e) {
      _error = _parseAuthError(e.message);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Une erreur est survenue. Vérifiez vos identifiants.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Inscription avec email + mot de passe + nom
  Future<bool> register(Map<String, dynamic> data) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final response = await supabase.auth.signUp(
        email: data['email'].toString().trim(),
        password: data['password'],
        data: {
          'name': data['name'],
          'phone': data['phone'] ?? '',
        },
        emailRedirectTo: 'io.supabase.cocar://login-callback',
      );

      if (response.user != null) {
        // Créer le profil dans la table profiles
        await supabase.from('profiles').upsert({
          'id': response.user!.id,
          'name': data['name'],
          'email': data['email'].toString().trim(),
          'phone': data['phone'] ?? '',
          'role': 'passenger',
          'credibility_score': 0,
        });

        // Si l'email est déjà confirmé (ex: confirmation désactivée dans Supabase)
        if (response.session != null) {
          await _fetchProfile(response.user!.id);
          _isAuthenticated = true;
          _isLoading = false;
          notifyListeners();
          return true;
        }

        // Sinon, l'email de confirmation a été envoyé
        _isLoading = false;
        _error = null;
        notifyListeners();
        // On retourne true mais avec session null → l'écran affichera un message
        return true;
      }
      throw Exception('Inscription échouée');
    } on AuthException catch (e) {
      _error = _parseAuthError(e.message);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = SupabaseService.parseError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Vérifie si l'utilisateur doit confirmer son email
  bool get needsEmailConfirmation =>
      supabase.auth.currentUser != null &&
      supabase.auth.currentSession == null;

  /// Déconnexion
  Future<void> logout() async {
    try {
      await supabase.auth.signOut();
    } catch (_) {}
    _user = null;
    _isAuthenticated = false;
    notifyListeners();
  }

  /// Mise à jour du profil
  Future<bool> updateProfile(Map<String, dynamic> data) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final userId = supabase.auth.currentUser!.id;
      await supabase.from('profiles').update(data).eq('id', userId);
      await _fetchProfile(userId);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = SupabaseService.parseError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Upload de l'avatar
  Future<bool> uploadAvatar(Uint8List bytes, String extension) async {
    try {
      final userId = supabase.auth.currentUser!.id;
      final path = '$userId/avatar.$extension';
      final url = await SupabaseService.uploadFile(
        bucket: SupabaseConfig.avatarsBucket,
        path: path,
        fileBytes: bytes,
        contentType: 'image/$extension',
      );
      await supabase.from('profiles').update({'avatar': url}).eq('id', userId);
      await _fetchProfile(userId);
      notifyListeners();
      return true;
    } catch (e) {
      _error = SupabaseService.parseError(e);
      notifyListeners();
      return false;
    }
  }

  /// Changement de mot de passe
  Future<bool> changePassword(String newPassword) async {
    try {
      await supabase.auth.updateUser(UserAttributes(password: newPassword));
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    }
  }

  /// Récupère le profil depuis Supabase
  Future<void> _fetchProfile(String userId) async {
    try {
      final data = await supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .single();
      _user = model.User.fromJson(data);
    } catch (e) {
      debugPrint('Erreur fetchProfile: $e');
    }
  }

  /// Traduit les erreurs Supabase Auth en français
  String _parseAuthError(String message) {
    if (message.contains('Invalid login credentials')) {
      return 'Email ou mot de passe incorrect.';
    }
    if (message.contains('Email not confirmed')) {
      return 'Veuillez confirmer votre email avant de vous connecter.';
    }
    if (message.contains('User already registered')) {
      return 'Cet email est déjà utilisé. Essayez de vous connecter.';
    }
    if (message.contains('Password should be')) {
      return 'Le mot de passe doit contenir au moins 6 caractères.';
    }
    if (message.contains('email rate limit exceeded') ||
        message.contains('rate limit') ||
        message.contains('over_email_send_rate_limit')) {
      return 'Trop de tentatives. Attendez quelques minutes avant de réessayer.';
    }
    if (message.contains('unable to validate email address')) {
      return 'Adresse email invalide ou non joignable.';
    }
    if (message.contains('signup is disabled')) {
      return 'Les inscriptions sont temporairement désactivées.';
    }
    return message;
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
