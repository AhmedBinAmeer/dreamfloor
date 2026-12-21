import 'dart:convert';

import 'package:http/http.dart' as http;

/// An error with a message that is safe to show to the user.
class ApiException implements Exception {
  ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Makes GET requests to the Binance REST API.
/// Singleton pattern: the private constructor means the only object that can
/// exist is [ApiClient.instance], so the whole app shares one HTTP client.
class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  static const _host = 'api.binance.com';
  final http.Client _client = http.Client();

  /// Returns the decoded JSON (a Map or a List) from [path].
  Future<dynamic> get(String path, Map<String, String> query) async {
    final uri = Uri.https(_host, path, query);
    final http.Response response;
    try {
      // await pauses this function, not the app, until the reply arrives.
      response = await _client.get(uri).timeout(const Duration(seconds: 10));
    } catch (_) {
      // No internet, DNS failure or timeout.
      throw ApiException('Could not reach the market. Check your connection.');
    }
    if (response.statusCode != 200) {
      throw ApiException('The market returned error ${response.statusCode}.');
    }
    return jsonDecode(response.body);
  }
}
