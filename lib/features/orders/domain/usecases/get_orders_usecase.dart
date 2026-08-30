import '../../../../core/utils/result.dart';
import '../entities/order.dart';
import '../repositories/orders_repository.dart';

class GetOrdersUseCase {
  final OrdersRepository _repository;
  const GetOrdersUseCase(this._repository);

  Future<Result<List<Order>>> call() => _repository.getOrders();
}
