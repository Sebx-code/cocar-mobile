class Payment {
  final int id;
  final int bookingId;
  final String payerId;
  final int amount;
  final String paymentMethod;
  final String status;
  final String? transactionId;
  final bool escrowReleased;
  final String? paidAt;
  final String? createdAt;

  Payment({
    required this.id,
    required this.bookingId,
    required this.payerId,
    required this.amount,
    required this.paymentMethod,
    required this.status,
    this.transactionId,
    required this.escrowReleased,
    this.paidAt,
    this.createdAt,
  });

  bool get isCompleted => status == 'completed';

  String get methodLabel {
    switch (paymentMethod) {
      case 'orange_money': return 'Orange Money';
      case 'mtn_money': return 'MTN Mobile Money';
      case 'cash': return 'Espèces';
      case 'wallet': return 'Portefeuille';
      case 'card': return 'Carte bancaire';
      default: return paymentMethod;
    }
  }

  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      id: json['id'] ?? 0,
      bookingId: json['booking_id'] ?? 0,
      payerId: json['payer_id']?.toString() ?? '',
      amount: json['amount'] ?? 0,
      paymentMethod: json['payment_method'] ?? 'cash',
      status: json['status'] ?? 'pending',
      transactionId: json['transaction_id'],
      escrowReleased: json['escrow_released'] == true,
      paidAt: json['paid_at'],
      createdAt: json['created_at'],
    );
  }
}

class WalletTransaction {
  final int id;
  final int walletId;
  final int amount;
  final String type;
  final String? description;
  final String reference;
  final String createdAt;

  WalletTransaction({
    required this.id,
    required this.walletId,
    required this.amount,
    required this.type,
    this.description,
    required this.reference,
    required this.createdAt,
  });

  bool get isCredit => amount > 0;

  String get typeLabel {
    switch (type) {
      case 'deposit': return 'Dépôt';
      case 'withdrawal': return 'Retrait';
      case 'escrow_in': return 'Paiement réservation';
      case 'escrow_release': return 'Paiement reçu';
      case 'escrow_refund': return 'Remboursement';
      case 'penalty': return 'Pénalité';
      case 'bonus': return 'Bonus';
      default: return type;
    }
  }

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      id: json['id'] ?? 0,
      walletId: json['wallet_id'] ?? 0,
      amount: json['amount'] ?? 0,
      type: json['type'] ?? '',
      description: json['description'],
      reference: json['reference'] ?? '',
      createdAt: json['created_at'] ?? '',
    );
  }
}
