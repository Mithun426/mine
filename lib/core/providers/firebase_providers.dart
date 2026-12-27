import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../di/service_locator.dart';
import '../domain/repositories.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => getIt<AuthRepository>(),
);
final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => getIt<ProfileRepository>(),
);
final discoverRepositoryProvider = Provider<DiscoverRepository>(
  (ref) => getIt<DiscoverRepository>(),
);
final matchRepositoryProvider = Provider<MatchRepository>(
  (ref) => getIt<MatchRepository>(),
);

final authStateChangesProvider = StreamProvider<String?>(
  (ref) => ref.watch(authRepositoryProvider).watchUserId(),
);
