import '../../../../core/utils/result.dart';
import '../entities/order.dart';

abstract class OrdersRepository {
  Future<Result<List<Order>>> getOrders();
  Future<Result<Order>> getOrderDetails(String orderId);
  Future<Result<Order>> createOrder({
    required String destination,
    required double totalAmount,
    required String currency,
  });
}
