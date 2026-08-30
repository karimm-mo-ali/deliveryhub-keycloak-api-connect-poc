import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../network/dio_client.dart';
import '../network/session_expiry_notifier.dart';
import '../network/token_refresh_coordinator.dart';
import '../storage/token_storage_service.dart';

import '../../features/auth/data/datasources/keycloak_auth_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/login_usecase.dart';
import '../../features/auth/domain/usecases/logout_usecase.dart';
import '../../features/auth/domain/usecases/refresh_token_usecase.dart';
import '../../features/auth/domain/usecases/restore_session_usecase.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';

import '../../features/profile/data/datasources/profile_remote_datasource.dart';
import '../../features/profile/data/repositories/profile_repository_impl.dart';
import '../../features/profile/domain/repositories/profile_repository.dart';
import '../../features/profile/domain/usecases/get_profile_usecase.dart';
import '../../features/profile/presentation/cubit/profile_cubit.dart';

import '../../features/orders/data/datasources/orders_remote_datasource.dart';
import '../../features/orders/data/repositories/orders_repository_impl.dart';
import '../../features/orders/domain/repositories/orders_repository.dart';
import '../../features/orders/domain/usecases/create_order_usecase.dart';
import '../../features/orders/domain/usecases/get_order_details_usecase.dart';
import '../../features/orders/domain/usecases/get_orders_usecase.dart';
import '../../features/orders/presentation/cubit/orders_cubit.dart';

/// Global service locator. A manual get_it setup was chosen over
/// injectable/build_runner code generation deliberately — it keeps the
/// wiring explicit and readable in a POC with no build pipeline attached,
/// and makes the two-step Dio/AuthRepository wiring below (Dio needs a
/// refresh callback that itself needs the repository, which is built
/// after Dio in most setups) easy to see and reason about.
final GetIt sl = GetIt.instance;

Future<void> initDependencies() async {
  // ---- Core -------------------------------------------------------------
  sl.registerLazySingleton<TokenStorageService>(() => TokenStorageService());
  sl.registerLazySingleton<TokenRefreshCoordinator>(() => TokenRefreshCoordinator());
  sl.registerLazySingleton<SessionExpiryNotifier>(() => SessionExpiryNotifier());

  // ---- Auth data layer (needed before Dio, since Dio's interceptor
  // calls back into AuthRepository.refreshTokens) -------------------------
  sl.registerLazySingleton<KeycloakAuthDataSource>(
    () => KeycloakAuthDataSourceImpl(),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      authDataSource: sl(),
      tokenStorage: sl(),
    ),
  );

  // ---- Networking ---------------------------------------------------------
  sl.registerLazySingleton<Dio>(
    () => DioClientFactory.create(
      tokenStorage: sl(),
      refreshCoordinator: sl(),
      sessionExpiryNotifier: sl(),
      refreshTokens: () async {
        final result = await sl<AuthRepository>().refreshTokens();
        return result.isRight();
      },
    ),
  );

  // ---- Auth use cases / cubit --------------------------------------------
  sl.registerLazySingleton(() => LoginUseCase(sl()));
  sl.registerLazySingleton(() => LogoutUseCase(sl()));
  sl.registerLazySingleton(() => RefreshTokenUseCase(sl()));
  sl.registerLazySingleton(() => RestoreSessionUseCase(sl()));

  sl.registerLazySingleton(
    () => AuthCubit(
      loginUseCase: sl(),
      logoutUseCase: sl(),
      restoreSessionUseCase: sl(),
      sessionExpiryNotifier: sl(),
    ),
  );

  // ---- Profile feature ------------------------------------------------
  sl.registerLazySingleton<ProfileRemoteDataSource>(
    () => ProfileRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<ProfileRepository>(
    () => ProfileRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetProfileUseCase(sl()));
  sl.registerFactory(() => ProfileCubit(sl()));

  // ---- Orders feature -------------------------------------------------
  sl.registerLazySingleton<OrdersRemoteDataSource>(
    () => OrdersRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<OrdersRepository>(
    () => OrdersRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetOrdersUseCase(sl()));
  sl.registerLazySingleton(() => GetOrderDetailsUseCase(sl()));
  sl.registerLazySingleton(() => CreateOrderUseCase(sl()));
  sl.registerFactory(
    () => OrdersCubit(getOrdersUseCase: sl(), createOrderUseCase: sl()),
  );
}
