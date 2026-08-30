import 'package:dartz/dartz.dart';

import '../error/failures.dart';

/// Standard return type for every repository/use case in the app:
/// `Left(Failure)` on error, `Right(T)` on success.
///
/// Using `Either` (rather than throwing) forces callers — cubits — to
/// explicitly handle both outcomes, which keeps error handling consistent
/// across the whole codebase instead of relying on scattered try/catch.
typedef Result<T> = Either<Failure, T>;
