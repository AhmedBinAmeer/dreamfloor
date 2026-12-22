import 'dart:convert';

import 'package:http/http.dart' as http;

/// How many Pakistani rupees one US dollar is worth, from a free public API
/// that needs no key (open.er-api.com). USDT is treated as one dollar.
class ExchangeRateService {
  /// Null if the rate could not be fetched.
  Future<double?> fetchPkrPerUsd() async {
    try {
      final response = await http
          .get(Uri.https('open.er-api.com', '/v6/latest/USD'))
          .timeout(const Duration(seconds: 10));
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final rates = json['rates'] as Map<String, dynamic>;
      final rate = (rates['PKR'] as num).toDouble();
      return rate > 0 ? rate : null;
    } catch (_) {
      return null;
    }
  }
}
