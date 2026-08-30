import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/create_order_usecase.dart';
import '../../domain/usecases/get_orders_usecase.dart';
import 'orders_state.dart';

class OrdersCubit extends Cubit<OrdersState> {
  final GetOrdersUseCase _getOrdersUseCase;
  final CreateOrderUseCase _createOrderUseCase;

  OrdersCubit({
    required GetOrdersUseCase getOrdersUseCase,
    required CreateOrderUseCase createOrderUseCase,
  })  : _getOrdersUseCase = getOrdersUseCase,
        _createOrderUseCase = createOrderUseCase,
        super(const OrdersInitial());

  Future<void> loadOrders() async {
    emit(const OrdersLoading());
    final result = await _getOrdersUseCase();
    result.fold(
      (failure) => emit(OrdersError(failure)),
      (orders) => emit(orders.isEmpty ? const OrdersEmpty() : OrdersLoaded(orders)),
    );
  }

  Future<void> createOrder(CreateOrderParams params) async {
    final result = await _createOrderUseCase(params);
    result.fold(
      (failure) => emit(OrdersError(failure)),
      (_) => loadOrders(),
    );
  }
}
