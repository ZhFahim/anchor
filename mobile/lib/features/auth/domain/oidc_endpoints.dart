/// The provider's endpoints, as the server found them, so the app needs no
/// discovery of its own.
class OidcEndpoints {
  const OidcEndpoints({
    required this.authorizationEndpoint,
    required this.tokenEndpoint,
  });

  final String authorizationEndpoint;
  final String tokenEndpoint;

  /// Null when [json] lacks either endpoint.
  static OidcEndpoints? fromJson(Object? json) {
    if (json is! Map) return null;
    final authorization = json['authorizationEndpoint'];
    final token = json['tokenEndpoint'];
    if (authorization is! String || token is! String) return null;
    return OidcEndpoints(
      authorizationEndpoint: authorization,
      tokenEndpoint: token,
    );
  }
}
