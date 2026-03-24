
import 'supabase_service.dart';

class RatingService {
  static final _db = SupabaseService.client;

  /// Soumet une évaluation
  static Future<void> submitRating({
    required dynamic tripId,
    required String ratedUserId,
    required int rating,
    required String ratingType,
    String? comment,
    int? punctuality,
    int? communication,
    int? comfort,
  }) async {
    final raterId = SupabaseService.currentUserId!;

    await _db.from('ratings').insert({
      'trip_id': tripId,
      'rater_id': raterId,
      'rated_user_id': ratedUserId,
      'rating': rating,
      'rating_type': ratingType,
      'comment': comment,
      'punctuality': punctuality,
      'communication': communication,
      'comfort': comfort,
    });

    // Mettre à jour la note moyenne de l'utilisateur évalué
    await _updateUserRating(ratedUserId);
  }

  /// Récupère les évaluations d'un utilisateur
  static Future<List<Map<String, dynamic>>> getUserRatings(String userId) async {
    final data = await _db
        .from('ratings')
        .select('''
          *,
          rater:profiles!ratings_rater_id_fkey(id, name, avatar)
        ''')
        .eq('rated_user_id', userId)
        .order('created_at', ascending: false);
    return (data as List).cast<Map<String, dynamic>>();
  }

  /// Vérifie si l'utilisateur a déjà évalué quelqu'un pour ce trajet
  static Future<bool> hasRated({
    required dynamic tripId,
    required String ratedUserId,
  }) async {
    final raterId = SupabaseService.currentUserId!;
    final result = await _db
        .from('ratings')
        .select('id')
        .eq('trip_id', tripId)
        .eq('rater_id', raterId)
        .eq('rated_user_id', ratedUserId);
    return (result as List).isNotEmpty;
  }

  /// Met à jour la note moyenne d'un utilisateur
  static Future<void> _updateUserRating(String userId) async {
    final ratings = await _db
        .from('ratings')
        .select('rating')
        .eq('rated_user_id', userId);

    if ((ratings as List).isEmpty) return;

    final sum = ratings.fold<int>(0, (s, r) => s + (r['rating'] as int));
    final avg = sum / ratings.length;

    await _db.from('profiles').update({
      'rating': avg.toStringAsFixed(2),
    }).eq('id', userId);
  }
}
