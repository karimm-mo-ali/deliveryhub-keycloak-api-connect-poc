import '../../../../core/utils/result.dart';
import '../entities/order.dart';
import '../repositories/orders_repository.dart';

class CreateOrderParams {
  final String destination;
  final double totalAmount;
  final String currency;

  const CreateOrderParams({
    required this.destination,
    required this.totalAmount,
    required this.currency,
  });
}

class CreateOrderUseCase {
  final OrdersRepository _repository;
  const CreateOrderUseCase(this._repository);

  Future<Result<Order>> call(CreateOrderParams params) => _repository.createOrder(
        destination: params.destination,
        totalAmount: params.totalAmount,
        currency: params.currency,
      );
}
