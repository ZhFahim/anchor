// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'two_factor_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(twoFactorService)
final twoFactorServiceProvider = TwoFactorServiceProvider._();

final class TwoFactorServiceProvider
    extends
        $FunctionalProvider<
          TwoFactorService,
          TwoFactorService,
          TwoFactorService
        >
    with $Provider<TwoFactorService> {
  TwoFactorServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'twoFactorServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$twoFactorServiceHash();

  @$internal
  @override
  $ProviderElement<TwoFactorService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TwoFactorService create(Ref ref) {
    return twoFactorService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TwoFactorService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TwoFactorService>(value),
    );
  }
}

String _$twoFactorServiceHash() => r'5633864009228975644fca9e41b4216c02c56d2e';
