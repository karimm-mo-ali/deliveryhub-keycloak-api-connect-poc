import 'package:dio/dio.dart';

import '../../../../core/network/api_endpoints.dart';
import '../models/order_model.dart';

abstract class OrdersRemoteDataSource {
  Future<List<OrderModel>> getOrders();
  Future<OrderModel> getOrderDetails(String orderId);
  Future<OrderModel> createOrder(OrderModel draft);
}

class OrdersRemoteDataSourceImpl implements OrdersRemoteDataSource {
  final Dio _dio;
  OrdersRemoteDataSourceImpl(this._dio);

  @override
  Future<List<OrderModel>> getOrders() async {
    final response = await _dio.get<List<dynamic>>(ApiEndpoints.orders);
    final items = response.data ?? const [];
    return items
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<OrderModel> getOrderDetails(String orderId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiEndpoints.orderDetails(orderId),
    );
    return OrderModel.fromJson(response.data ?? const {});
  }

  @override
  Future<OrderModel> createOrder(OrderModel draft) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiEndpoints.orders,
      data: draft.toCreateJson(),
    );
    return OrderModel.fromJson(response.data ?? const {});
  }
}
