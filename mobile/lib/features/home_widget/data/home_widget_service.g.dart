// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_widget_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Keeps the widgets' snapshot in step with the notes.

@ProviderFor(HomeWidgetSync)
final homeWidgetSyncProvider = HomeWidgetSyncProvider._();

/// Keeps the widgets' snapshot in step with the notes.
final class HomeWidgetSyncProvider
    extends $NotifierProvider<HomeWidgetSync, void> {
  /// Keeps the widgets' snapshot in step with the notes.
  HomeWidgetSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeWidgetSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeWidgetSyncHash();

  @$internal
  @override
  HomeWidgetSync create() => HomeWidgetSync();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$homeWidgetSyncHash() => r'9043e273972ee74eb1979507aabdc8a5a3a97ed8';

/// Keeps the widgets' snapshot in step with the notes.

abstract class _$HomeWidgetSync extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Applies the ticks people made on the widgets: when the app starts, comes
/// back, and on Android as soon as a widget saves one.

@ProviderFor(HomeWidgetActions)
final homeWidgetActionsProvider = HomeWidgetActionsProvider._();

/// Applies the ticks people made on the widgets: when the app starts, comes
/// back, and on Android as soon as a widget saves one.
final class HomeWidgetActionsProvider
    extends $NotifierProvider<HomeWidgetActions, void> {
  /// Applies the ticks people made on the widgets: when the app starts, comes
  /// back, and on Android as soon as a widget saves one.
  HomeWidgetActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeWidgetActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeWidgetActionsHash();

  @$internal
  @override
  HomeWidgetActions create() => HomeWidgetActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$homeWidgetActionsHash() => r'd85372f46fc326453238d2edb98c2a8bea0cea93';

/// Applies the ticks people made on the widgets: when the app starts, comes
/// back, and on Android as soon as a widget saves one.

abstract class _$HomeWidgetActions extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Cold-start taps go through `initializeApp`.

@ProviderFor(HomeWidgetLaunchHandler)
final homeWidgetLaunchHandlerProvider = HomeWidgetLaunchHandlerProvider._();

/// Cold-start taps go through `initializeApp`.
final class HomeWidgetLaunchHandlerProvider
    extends $NotifierProvider<HomeWidgetLaunchHandler, void> {
  /// Cold-start taps go through `initializeApp`.
  HomeWidgetLaunchHandlerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeWidgetLaunchHandlerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeWidgetLaunchHandlerHash();

  @$internal
  @override
  HomeWidgetLaunchHandler create() => HomeWidgetLaunchHandler();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$homeWidgetLaunchHandlerHash() =>
    r'9687c037be9b550cb7cb662d4f20ee79c2c1474e';

/// Cold-start taps go through `initializeApp`.

abstract class _$HomeWidgetLaunchHandler extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
