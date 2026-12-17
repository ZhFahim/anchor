// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'server_config_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(ServerConfig)
final serverConfigProvider = ServerConfigProvider._();

final class ServerConfigProvider
    extends $AsyncNotifierProvider<ServerConfig, String?> {
  ServerConfigProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'serverConfigProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$serverConfigHash();

  @$internal
  @override
  ServerConfig create() => ServerConfig();
}

String _$serverConfigHash() => r'd61f5a7d42f7afe256805beac71665e765d2c764';

abstract class _$ServerConfig extends $AsyncNotifier<String?> {
  FutureOr<String?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<String?>, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<String?>, String?>,
              AsyncValue<String?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(serverUrl)
final serverUrlProvider = ServerUrlProvider._();

final class ServerUrlProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  ServerUrlProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'serverUrlProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$serverUrlHash();

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    return serverUrl(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$serverUrlHash() => r'd4257305921fa0bbecbe8621dc4adc024d756f1c';

@ProviderFor(AllowSelfSignedCert)
final allowSelfSignedCertProvider = AllowSelfSignedCertProvider._();

final class AllowSelfSignedCertProvider
    extends $AsyncNotifierProvider<AllowSelfSignedCert, bool> {
  AllowSelfSignedCertProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'allowSelfSignedCertProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$allowSelfSignedCertHash();

  @$internal
  @override
  AllowSelfSignedCert create() => AllowSelfSignedCert();
}

String _$allowSelfSignedCertHash() =>
    r'779f00bfab7f1a5d7d9233e846a3c9e4b6112bc0';

abstract class _$AllowSelfSignedCert extends $AsyncNotifier<bool> {
  FutureOr<bool> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<bool>, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<bool>, bool>,
              AsyncValue<bool>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(CustomHeaders)
final customHeadersProvider = CustomHeadersProvider._();

final class CustomHeadersProvider
    extends $AsyncNotifierProvider<CustomHeaders, List<CustomHeader>> {
  CustomHeadersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'customHeadersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$customHeadersHash();

  @$internal
  @override
  CustomHeaders create() => CustomHeaders();
}

String _$customHeadersHash() => r'31ec17a29ce9654154cb48a0e17d14c3cff3ee5e';

abstract class _$CustomHeaders extends $AsyncNotifier<List<CustomHeader>> {
  FutureOr<List<CustomHeader>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<CustomHeader>>, List<CustomHeader>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<CustomHeader>>, List<CustomHeader>>,
              AsyncValue<List<CustomHeader>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
