import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/app_bootstrap.dart';
import '../logging/app_logger.dart';
import '../logging/log_tags.dart';
import '../storage/preferences_repository.dart';
import '../storage/secure_storage_provider.dart';
import '../storage/storage_keys.dart';
import 'custom_headers.dart';
import 'server_address.dart';

part 'server_config_provider.g.dart';

@Riverpod(keepAlive: true)
class ServerConfig extends _$ServerConfig {
  @override
  FutureOr<String?> build() => ref.watch(appBootstrapProvider).serverUrl;

  Future<void> setServerUrl(String url) async {
    final normalizedUrl = normalizeServerUrl(url) ?? url.trim();
    await ref
        .read(secureStorageProvider)
        .write(key: StorageKeys.serverUrl, value: normalizedUrl);
    state = AsyncData(normalizedUrl);
  }
}

@Riverpod(keepAlive: true)
String? serverUrl(Ref ref) {
  final config = ref.watch(serverConfigProvider);
  return config.value;
}

@Riverpod(keepAlive: true)
class AllowSelfSignedCert extends _$AllowSelfSignedCert {
  @override
  FutureOr<bool> build() => ref.watch(appBootstrapProvider).allowSelfSignedCert;

  Future<void> toggle(bool value) async {
    state = AsyncData(value);
    try {
      await ref
          .read(preferencesRepositoryProvider)
          .setAllowSelfSignedCert(value);
    } catch (error) {
      AppLogger.instance.warn(
        LogTags.settings,
        'Saving the self-signed setting failed',
        error: error,
      );
    }
  }
}

@Riverpod(keepAlive: true)
class CustomHeaders extends _$CustomHeaders {
  @override
  FutureOr<List<CustomHeader>> build() =>
      ref.watch(appBootstrapProvider).customHeaders;

  Future<void> set(List<CustomHeader> headers) async {
    state = AsyncData(headers);
    try {
      await ref.read(preferencesRepositoryProvider).setCustomHeaders(headers);
    } catch (error) {
      AppLogger.instance.warn(
        LogTags.settings,
        'Saving the custom headers failed',
        error: error,
      );
    }
  }
}
