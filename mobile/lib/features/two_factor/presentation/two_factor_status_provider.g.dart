// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'two_factor_status_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Asks again once the phone is back online.

@ProviderFor(twoFactorStatus)
final twoFactorStatusProvider = TwoFactorStatusProvider._();

/// Asks again once the phone is back online.

final class TwoFactorStatusProvider
    extends
        $FunctionalProvider<
          AsyncValue<TwoFactorStatus>,
          TwoFactorStatus,
          FutureOr<TwoFactorStatus>
        >
    with $FutureModifier<TwoFactorStatus>, $FutureProvider<TwoFactorStatus> {
  /// Asks again once the phone is back online.
  TwoFactorStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'twoFactorStatusProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$twoFactorStatusHash();

  @$internal
  @override
  $FutureProviderElement<TwoFactorStatus> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<TwoFactorStatus> create(Ref ref) {
    return twoFactorStatus(ref);
  }
}

String _$twoFactorStatusHash() => r'11198701b792ed56d9fd3fbd0bd5b6efa24f7d33';
