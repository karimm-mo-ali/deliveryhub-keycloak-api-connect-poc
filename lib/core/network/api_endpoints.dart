/// Relative paths behind the IBM API Connect gateway
/// (`AppConfig.apiGatewayBaseUrl`). Flutter only ever knows about these
/// gateway-facing paths — routing to whatever backend actually serves them
/// is entirely an API Connect / backend concern.
///
/// TODO(API_CONNECT): Confirm these paths match the published API product
/// exactly (including versioning — e.g. is `/v1` part of the base URL or
/// repeated per-path?).
class ApiEndpoints {
  ApiEndpoints._();

  static const String profile = '/profile';

  static const String orders = '/orders';
  static String orderDetails(String orderId) => '/orders/$orderId';
}
