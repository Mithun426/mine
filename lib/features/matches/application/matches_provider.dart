import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/entities.dart';
import '../../../core/providers/firebase_providers.dart';

typedef MatchProfile = MatchProfileEntity;
final matchesProvider = StreamProvider.family<List<MatchProfile>, String>((
  ref,
  uid,
) {
  return ref.watch(matchRepositoryProvider).watchMatches(uid);
});
