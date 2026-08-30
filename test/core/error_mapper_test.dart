import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:delivery_hub/core/error/error_mapper.dart';
import 'package:delivery_hub/core/error/failures.dart';

DioException _responseError(int statusCode, {dynamic data}) {
  final requestOptions = RequestOptions(path: '/test');
  return DioException(
    requestOptions: requestOptions,
    type: DioExceptionType.badResponse,
    response: Response(
      requestOptions: requestOptions,
      statusCode: statusCode,
      data: data,
    ),
  );
}

void main() {
  group('ErrorMapper.fromDioException', () {
    test('401 maps to UnauthenticatedFailure', () {
      expect(ErrorMapper.fromDioException(_responseError(401)),
          isA<UnauthenticatedFailure>());
    });

    test('403 maps to ForbiddenFailure', () {
      expect(ErrorMapper.fromDioException(_responseError(403)),
          isA<ForbiddenFailure>());
    });

    test('404 maps to NotFoundFailure', () {
      expect(ErrorMapper.fromDioException(_responseError(404)), isA<NotFoundFailure>());
    });

    test('409 maps to ConflictFailure', () {
      expect(ErrorMapper.fromDioException(_responseError(409)), isA<ConflictFailure>());
    });

    test('422 maps to ValidationFailure and extracts field errors', () {
      final failure = ErrorMapper.fromDioException(
        _responseError(422, data: {
          'message': 'Invalid payload',
          'errors': {
            'destination': ['must not be empty']
          },
        }),
      );
      expect(failure, isA<ValidationFailure>());
      final validation = failure as ValidationFailure;
      expect(validation.fieldErrors?['destination'], contains('must not be empty'));
    });

    test('429 maps to RateLimitedFailure', () {
      expect(ErrorMapper.fromDioException(_responseError(429)),
          isA<RateLimitedFailure>());
    });

    test('500 maps to ServerFailure', () {
      expect(ErrorMapper.fromDioException(_responseError(500)), isA<ServerFailure>());
    });

    test('502 and 503 map to ServiceUnavailableFailure', () {
      expect(ErrorMapper.fromDioException(_responseError(502)),
          isA<ServiceUnavailableFailure>());
      expect(ErrorMapper.fromDioException(_responseError(503)),
          isA<ServiceUnavailableFailure>());
    });

    test('connection timeout maps to TimeoutFailure', () {
      final requestOptions = RequestOptions(path: '/test');
      final error = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.connectionTimeout,
      );
      expect(ErrorMapper.fromDioException(error), isA<TimeoutFailure>());
    });

    test('connection error maps to NetworkFailure', () {
      final requestOptions = RequestOptions(path: '/test');
      final error = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.connectionError,
      );
      expect(ErrorMapper.fromDioException(error), isA<NetworkFailure>());
    });
  });
}
