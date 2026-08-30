import '../../../../core/utils/result.dart';
import '../../../auth/domain/entities/user.dart';
import '../repositories/profile_repository.dart';

class GetProfileUseCase {
  final ProfileRepository _repository;
  const GetProfileUseCase(this._repository);

  Future<Result<User>> call() => _repository.getCurrentUserProfile();
}
