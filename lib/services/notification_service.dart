import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/notification.dart';
import 'supabase_service.dart';

class NotificationService {
  static final _db = SupabaseService.client;

  /// Récupère les notifications de l'utilisateur connecté
  static Future<List<AppNotification>> getNotifications({
    int page = 1,
    int limit = 30,
  }) async {
    final userId = SupabaseService.currentUserId!;
    final offset = (page - 1) * limit;

    final data = await _db
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);

    return (data as List).map((e) => AppNotification.fromJson(e)).toList();
  }

  /// Compte les notifications non lues
  static Future<int> getUnreadCount() async {
    final userId = SupabaseService.currentUserId!;
    final result = await _db
        .from('notifications')
        .select('id')
        .eq('user_id', userId)
        .eq('is_read', false);
    return (result as List).length;
  }

  /// Marque une notification comme lue
  static Future<void> markAsRead(dynamic notificationId) async {
    await _db
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId)
        .eq('user_id', SupabaseService.currentUserId!);
  }

  /// Marque toutes les notifications comme lues
  static Future<void> markAllAsRead() async {
    await _db
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', SupabaseService.currentUserId!)
        .eq('is_read', false);
  }

  /// Supprime une notification
  static Future<void> deleteNotification(dynamic notificationId) async {
    await _db
        .from('notifications')
        .delete()
        .eq('id', notificationId)
        .eq('user_id', SupabaseService.currentUserId!);
  }

  /// Écoute les nouvelles notifications en temps réel
  static RealtimeChannel watchNotifications(
      void Function(AppNotification) onNotification) {
    final userId = SupabaseService.currentUserId!;
    return _db
        .channel('notifications_$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (payload) {
            onNotification(AppNotification.fromJson(payload.newRecord));
          },
        )
        .subscribe();
  }

  /// Crée une notification (utilitaire)
  static Future<void> create({
    required String userId,
    required String type,
    required String title,
    required String message,
    Map<String, dynamic>? data,
  }) async {
    await _db.from('notifications').insert({
      'user_id': userId,
      'type': type,
      'title': title,
      'message': message,
      'data': data,
      'is_read': false,
    });
  }
}
