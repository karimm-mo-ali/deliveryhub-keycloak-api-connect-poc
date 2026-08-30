import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/order.dart';
import '../../domain/usecases/create_order_usecase.dart';
import '../cubit/orders_cubit.dart';
import '../cubit/orders_state.dart';
import 'order_details_page.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  @override
  void initState() {
    super.initState();
    context.read<OrdersCubit>().loadOrders();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateOrderSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('New order'),
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<OrdersCubit>().loadOrders(),
        child: BlocBuilder<OrdersCubit, OrdersState>(
          builder: (context, state) {
            if (state is OrdersLoading || state is OrdersInitial) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state is OrdersError) {
              return _CenteredMessage(
                icon: Icons.error_outline,
                message: state.failure.message,
                actionLabel: 'Retry',
                onAction: () => context.read<OrdersCubit>().loadOrders(),
              );
            }
            if (state is OrdersEmpty) {
              return const _CenteredMessage(
                icon: Icons.inbox_outlined,
                message: 'No orders yet. Create your first one.',
              );
            }
            if (state is OrdersLoaded) {
              return ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: state.orders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final order = state.orders[index];
                  return _OrderTile(order: order);
                },
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  void _showCreateOrderSheet(BuildContext context) {
    final ordersCubit = context.read<OrdersCubit>();
    final destinationController = TextEditingController();
    final amountController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('New order', style: Theme.of(sheetContext).textTheme.titleLarge),
                const SizedBox(height: 16),
                TextFormField(
                  controller: destinationController,
                  decoration: const InputDecoration(labelText: 'Destination'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: amountController,
                  decoration: const InputDecoration(labelText: 'Amount (USD)'),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    if (double.tryParse(v) == null) return 'Enter a valid number';
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    ordersCubit.createOrder(
                      CreateOrderParams(
                        destination: destinationController.text.trim(),
                        totalAmount: double.parse(amountController.text),
                        currency: 'USD',
                      ),
                    );
                    Navigator.of(sheetContext).pop();
                  },
                  child: const Text('Create order'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OrderTile extends StatelessWidget {
  final Order order;
  const _OrderTile({required this.order});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(order.reference.isEmpty ? order.id : order.reference),
        subtitle: Text('${order.destination} · ${order.status.name}'),
        trailing: Text('${order.totalAmount.toStringAsFixed(2)} ${order.currency}'),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => OrderDetailsPage(orderId: order.id)),
        ),
      ),
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _CenteredMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 48),
                  const SizedBox(height: 12),
                  Text(message, textAlign: TextAlign.center),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: 16),
                    OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
