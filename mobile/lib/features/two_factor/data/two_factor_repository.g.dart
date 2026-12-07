// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'two_factor_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(twoFactorRepository)
final twoFactorRepositoryProvider = TwoFactorRepositoryProvider._();

final class TwoFactorRepositoryProvider
    extends
        $FunctionalProvider<
          TwoFactorRepository,
          TwoFactorRepository,
          TwoFactorRepository
        >
    with $Provider<TwoFactorRepository> {
  TwoFactorRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'twoFactorRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$twoFactorRepositoryHash();

  @$internal
  @override
  $ProviderElement<TwoFactorRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TwoFactorRepository create(Ref ref) {
    return twoFactorRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TwoFactorRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TwoFactorRepository>(value),
    );
  }
}

String _$twoFactorRepositoryHash() =>
    r'b8c93472e83f40d54192218cb68ffbfec1c920bb';
