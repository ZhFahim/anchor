import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/network/connectivity_provider.dart';
import '../data/two_factor_repository.dart';
import '../domain/two_factor.dart';

part 'two_factor_status_provider.g.dart';

/// Asks again once the phone is back online.
@riverpod
Future<TwoFactorStatus> twoFactorStatus(Ref ref) {
  ref.watch(isOnlineProvider);
  return ref.watch(twoFactorRepositoryProvider).status();
}
