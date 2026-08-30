import 'package:dartz/dartz.dart' hide Order;
import 'package:dio/dio.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/orders_repository.dart';
import '../datasources/orders_remote_datasource.dart';
import '../models/order_model.dart';

class OrdersRepositoryImpl implements OrdersRepository {
  final OrdersRemoteDataSource _remote;
  OrdersRepositoryImpl(this._remote);

  @override
  Future<Result<List<Order>>> getOrders() async {
    try {
      final orders = await _remote.getOrders();
      return Right(orders);
    } on DioException catch (e) {
      return Left(ErrorMapper.fromDioException(e));
    } catch (e) {
      return Left(ErrorMapper.fromException(e));
    }
  }

  @override
  Future<Result<Order>> getOrderDetails(String orderId) async {
    try {
      final order = await _remote.getOrderDetails(orderId);
      return Right(order);
    } on DioException catch (e) {
      return Left(ErrorMapper.fromDioException(e));
    } catch (e) {
      return Left(ErrorMapper.fromException(e));
    }
  }

  @override
  Future<Result<Order>> createOrder({
    required String destination,
    required double totalAmount,
    required String currency,
  }) async {
    try {
      final draft = OrderModel(
        id: '',
        reference: '',
        status: OrderStatus.pending,
        destination: destination,
        totalAmount: totalAmount,
        currency: currency,
        createdAt: DateTime.now(),
      );
      final created = await _remote.createOrder(draft);
      return Right(created);
    } on DioException catch (e) {
      return Left(ErrorMapper.fromDioException(e));
    } catch (e) {
      return Left(ErrorMapper.fromException(e));
    }
  }
}
