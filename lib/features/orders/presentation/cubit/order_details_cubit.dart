import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/get_order_details_usecase.dart';
import 'order_details_state.dart';

class OrderDetailsCubit extends Cubit<OrderDetailsState> {
  final GetOrderDetailsUseCase _getOrderDetailsUseCase;

  OrderDetailsCubit(this._getOrderDetailsUseCase) : super(const OrderDetailsLoading());

  Future<void> load(String orderId) async {
    emit(const OrderDetailsLoading());
    final result = await _getOrderDetailsUseCase(orderId);
    result.fold(
      (failure) => emit(OrderDetailsError(failure)),
      (order) => emit(OrderDetailsLoaded(order)),
    );
  }
}
