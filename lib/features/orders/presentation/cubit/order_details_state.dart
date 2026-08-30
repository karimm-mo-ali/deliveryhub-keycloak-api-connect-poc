import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/order.dart';

abstract class OrderDetailsState extends Equatable {
  const OrderDetailsState();
  @override
  List<Object?> get props => [];
}

class OrderDetailsLoading extends OrderDetailsState {
  const OrderDetailsLoading();
}

class OrderDetailsLoaded extends OrderDetailsState {
  final Order order;
  const OrderDetailsLoaded(this.order);
  @override
  List<Object?> get props => [order];
}

class OrderDetailsError extends OrderDetailsState {
  final Failure failure;
  const OrderDetailsError(this.failure);
  @override
  List<Object?> get props => [failure];
}
