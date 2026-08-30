import '../../domain/entities/order.dart';

/// TODO(BACKEND): Confirm the exact `/orders` response contract — field
/// names and the set of valid `status` values below are a reasonable
/// guess and should be reconciled with the real API.
class OrderModel extends Order {
  const OrderModel({
    required super.id,
    required super.reference,
    required super.status,
    required super.destination,
    required super.totalAmount,
    required super.currency,
    required super.createdAt,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: (json['id'] ?? '').toString(),
      reference: (json['reference'] ?? json['id'] ?? '').toString(),
      status: _statusFromString(json['status'] as String?),
      destination: (json['destination'] ?? '').toString(),
      totalAmount: (json['total_amount'] is num)
          ? (json['total_amount'] as num).toDouble()
          : double.tryParse('${json['total_amount']}') ?? 0,
      currency: (json['currency'] ?? 'USD').toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  static OrderStatus _statusFromString(String? raw) {
    switch (raw) {
      case 'pending':
        return OrderStatus.pending;
      case 'confirmed':
        return OrderStatus.confirmed;
      case 'in_transit':
        return OrderStatus.inTransit;
      case 'delivered':
        return OrderStatus.delivered;
      case 'cancelled':
        return OrderStatus.cancelled;
      default:
        return OrderStatus.unknown;
    }
  }

  Map<String, dynamic> toCreateJson() => {
        'destination': destination,
        'total_amount': totalAmount,
        'currency': currency,
      };
}
