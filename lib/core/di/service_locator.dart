import 'package:get_it/get_it.dart';

import '../data/firebase_repositories.dart';
import '../domain/repositories.dart';

final getIt = GetIt.instance;

void configureDependencies() {
  getIt.registerLazySingleton<AuthRepository>(() => FirebaseAuthRepository());
  getIt.registerLazySingleton<ProfileRepository>(
    () => FirebaseProfileRepository(),
  );
  getIt.registerLazySingleton<DiscoverRepository>(
    () => FirebaseDiscoverRepository(),
  );
  getIt.registerLazySingleton<MatchRepository>(() => FirebaseMatchRepository());
}
