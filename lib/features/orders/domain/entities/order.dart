import 'package:equatable/equatable.dart';

enum OrderStatus { pending, confirmed, inTransit, delivered, cancelled, unknown }

class Order extends Equatable {
  final String id;
  final String reference;
  final OrderStatus status;
  final String destination;
  final double totalAmount;
  final String currency;
  final DateTime createdAt;

  const Order({
    required this.id,
    required this.reference,
    required this.status,
    required this.destination,
    required this.totalAmount,
    required this.currency,
    required this.createdAt,
  });

  @override
  List<Object?> get props =>
      [id, reference, status, destination, totalAmount, currency, createdAt];
}
