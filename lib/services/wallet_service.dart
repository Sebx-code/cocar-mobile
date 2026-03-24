import '../models/payment.dart';
import 'supabase_service.dart';

class WalletService {
  static final _db = SupabaseService.client;

  /// Récupère le wallet de l'utilisateur connecté
  static Future<Map<String, dynamic>> getMyWallet() async {
    final userId = SupabaseService.currentUserId!;
    final data = await _db
        .from('wallets')
        .select()
        .eq('user_id', userId)
        .single();
    return data;
  }

  /// Récupère l'historique des transactions
  static Future<List<WalletTransaction>> getTransactions({
    int page = 1,
    int limit = 20,
  }) async {
    final userId = SupabaseService.currentUserId!;
    final offset = (page - 1) * limit;

    // Récupérer d'abord le wallet_id
    final wallet = await _db
        .from('wallets')
        .select('id')
        .eq('user_id', userId)
        .single();

    final data = await _db
        .from('wallet_transactions')
        .select()
        .eq('wallet_id', wallet['id'])
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);

    return (data as List).map((e) => WalletTransaction.fromJson(e)).toList();
  }

  /// Effectue un paiement d'une réservation (escrow)
  static Future<Payment> payBooking({
    required dynamic bookingId,
    required int amount,
    required String paymentMethod,
    String? phoneNumber,
  }) async {
    final userId = SupabaseService.currentUserId!;

    // Créer le paiement
    final paymentData = await _db
        .from('payments')
        .insert({
          'booking_id': bookingId,
          'payer_id': userId,
          'amount': amount,
          'currency': 'XAF',
          'payment_method': paymentMethod,
          'status': paymentMethod == 'cash' ? 'completed' : 'pending',
          'phone_number': phoneNumber,
          'transaction_id': 'TXN_${DateTime.now().millisecondsSinceEpoch}',
          'paid_at': paymentMethod == 'cash' ? DateTime.now().toIso8601String() : null,
        })
        .select()
        .single();

    // Si paiement wallet, déduire le solde
    if (paymentMethod == 'wallet') {
      await _deductFromWallet(userId, amount, bookingId);
    }

    return Payment.fromJson(paymentData);
  }

  /// Dépôt vers le wallet (via Mobile Money)
  static Future<void> deposit({
    required int amount,
    required String paymentMethod,
    String? phoneNumber,
  }) async {
    final userId = SupabaseService.currentUserId!;

    // Récupérer le wallet
    final wallet = await _db
        .from('wallets')
        .select()
        .eq('user_id', userId)
        .single();

    final newBalance = (wallet['balance'] as int) + amount;

    // Mettre à jour le solde
    await _db
        .from('wallets')
        .update({'balance': newBalance})
        .eq('user_id', userId);

    // Enregistrer la transaction
    await _db.from('wallet_transactions').insert({
      'wallet_id': wallet['id'],
      'type': 'deposit',
      'amount': amount,
      'balance_after': newBalance,
      'description': 'Dépôt via $paymentMethod',
      'reference': 'DEP_${DateTime.now().millisecondsSinceEpoch}',
    });
  }

  /// Retrait depuis le wallet
  static Future<void> withdraw({
    required int amount,
    required String paymentMethod,
    required String phoneNumber,
  }) async {
    final userId = SupabaseService.currentUserId!;

    final wallet = await _db
        .from('wallets')
        .select()
        .eq('user_id', userId)
        .single();

    final currentBalance = wallet['balance'] as int;
    if (currentBalance < amount) {
      throw Exception('Solde insuffisant');
    }

    final newBalance = currentBalance - amount;

    await _db
        .from('wallets')
        .update({'balance': newBalance})
        .eq('user_id', userId);

    await _db.from('wallet_transactions').insert({
      'wallet_id': wallet['id'],
      'type': 'withdrawal',
      'amount': -amount,
      'balance_after': newBalance,
      'description': 'Retrait vers $paymentMethod ($phoneNumber)',
      'reference': 'WIT_${DateTime.now().millisecondsSinceEpoch}',
    });
  }

  /// Déduit le montant du wallet (paiement escrow)
  static Future<void> _deductFromWallet(
      String userId, int amount, dynamic bookingId) async {
    final wallet = await _db
        .from('wallets')
        .select()
        .eq('user_id', userId)
        .single();

    final currentBalance = wallet['balance'] as int;
    if (currentBalance < amount) throw Exception('Solde insuffisant');

    final newBalance = currentBalance - amount;
    final newPending = (wallet['pending_balance'] as int) + amount;

    await _db.from('wallets').update({
      'balance': newBalance,
      'pending_balance': newPending,
    }).eq('user_id', userId);

    await _db.from('wallet_transactions').insert({
      'wallet_id': wallet['id'],
      'booking_id': bookingId,
      'type': 'escrow_in',
      'amount': -amount,
      'balance_after': newBalance,
      'description': 'Paiement réservation (séquestre)',
      'reference': 'ESC_${DateTime.now().millisecondsSinceEpoch}',
    });
  }

  /// Libère l'escrow vers le conducteur
  static Future<void> releaseEscrow(dynamic paymentId, dynamic bookingId) async {
    final payment = await _db
        .from('payments')
        .select('amount, payer_id')
        .eq('id', paymentId)
        .single();

    // Récupérer le conducteur via la réservation
    final booking = await _db
        .from('bookings')
        .select('trip:trips(driver_id)')
        .eq('id', bookingId)
        .single();

    final driverId = booking['trip']['driver_id'];
    final amount = payment['amount'] as int;

    // Wallet conducteur
    final driverWallet = await _db
        .from('wallets')
        .select()
        .eq('user_id', driverId)
        .single();

    final newBalance = (driverWallet['balance'] as int) + amount;

    await _db.from('wallets').update({'balance': newBalance}).eq('user_id', driverId);

    await _db.from('wallet_transactions').insert({
      'wallet_id': driverWallet['id'],
      'payment_id': paymentId,
      'booking_id': bookingId,
      'type': 'escrow_release',
      'amount': amount,
      'balance_after': newBalance,
      'description': 'Paiement reçu pour trajet',
      'reference': 'REL_${DateTime.now().millisecondsSinceEpoch}',
    });

    // Marquer paiement comme libéré
    await _db.from('payments').update({
      'escrow_released': true,
      'escrow_released_at': DateTime.now().toIso8601String(),
      'status': 'completed',
    }).eq('id', paymentId);
  }
}
