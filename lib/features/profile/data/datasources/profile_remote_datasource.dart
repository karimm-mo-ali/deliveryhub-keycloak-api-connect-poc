import 'package:dio/dio.dart';

import '../../../../core/network/api_endpoints.dart';
import '../models/user_model.dart';

abstract class ProfileRemoteDataSource {
  Future<UserModel> getCurrentUserProfile();
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  final Dio _dio;
  ProfileRemoteDataSourceImpl(this._dio);

  @override
  Future<UserModel> getCurrentUserProfile() async {
    // Any DioException here (401/403/timeout/etc.) propagates up to the
    // repository, which is the layer responsible for mapping it to a
    // Failure — this data source deliberately does no error handling of
    // its own.
    final response = await _dio.get<Map<String, dynamic>>(ApiEndpoints.profile);
    return UserModel.fromJson(response.data ?? const {});
  }
}
