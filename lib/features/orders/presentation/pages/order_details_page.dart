import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../domain/usecases/get_order_details_usecase.dart';
import '../cubit/order_details_cubit.dart';
import '../cubit/order_details_state.dart';

class OrderDetailsPage extends StatelessWidget {
  final String orderId;
  const OrderDetailsPage({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => OrderDetailsCubit(sl<GetOrderDetailsUseCase>())..load(orderId),
      child: Scaffold(
        appBar: AppBar(title: const Text('Order details')),
        body: BlocBuilder<OrderDetailsCubit, OrderDetailsState>(
          builder: (context, state) {
            if (state is OrderDetailsLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state is OrderDetailsError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, size: 48),
                      const SizedBox(height: 12),
                      Text(state.failure.message, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      OutlinedButton(
                        onPressed: () =>
                            context.read<OrderDetailsCubit>().load(orderId),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }
            if (state is OrderDetailsLoaded) {
              final order = state.order;
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text('Reference', style: Theme.of(context).textTheme.labelMedium),
                  Text(order.reference.isEmpty ? order.id : order.reference),
                  const SizedBox(height: 16),
                  Text('Status', style: Theme.of(context).textTheme.labelMedium),
                  Chip(label: Text(order.status.name)),
                  const SizedBox(height: 16),
                  Text('Destination', style: Theme.of(context).textTheme.labelMedium),
                  Text(order.destination),
                  const SizedBox(height: 16),
                  Text('Amount', style: Theme.of(context).textTheme.labelMedium),
                  Text('${order.totalAmount.toStringAsFixed(2)} ${order.currency}'),
                  const SizedBox(height: 16),
                  Text('Created', style: Theme.of(context).textTheme.labelMedium),
                  Text(order.createdAt.toLocal().toString()),
                ],
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
