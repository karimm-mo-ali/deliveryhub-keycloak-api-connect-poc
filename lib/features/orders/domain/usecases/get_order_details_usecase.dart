import '../../../../core/utils/result.dart';
import '../entities/order.dart';
import '../repositories/orders_repository.dart';

class GetOrderDetailsUseCase {
  final OrdersRepository _repository;
  const GetOrderDetailsUseCase(this._repository);

  Future<Result<Order>> call(String orderId) => _repository.getOrderDetails(orderId);
}
