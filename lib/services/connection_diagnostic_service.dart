import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/app_options.dart';
import '../models/connection_check_result.dart';

/// خدمة فحص تشخيصي للاتصال بخادم Cloudflare Worker وإصدار تقرير عربي.
class ConnectionDiagnosticService {
  static const Map<String, String> _headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'User-Agent': 'AqsaMobileApp/1.0',
  };

  Future<ConnectionCheckResult> runDiagnostic() async {
    final devicesCheck = await _checkEndpoint(
      name: 'نقطة بيانات الأجهزة والتذاكر',
      url: kCloudVaultUrl,
    );
    final journalCheck = await _checkEndpoint(
      name: 'نقطة دفتر اليومية والفواتير',
      url: '$kCloudVaultUrl/journal',
    );

    return ConnectionCheckResult(
      checkedAt: DateTime.now(),
      endpoints: [devicesCheck, journalCheck],
    );
  }

  Future<EndpointCheckResult> _checkEndpoint({
    required String name,
    required String url,
  }) async {
    final stopwatch = Stopwatch()..start();
    try {
      final response = await http
          .get(Uri.parse(url), headers: _headers)
          .timeout(const Duration(seconds: 15));
      stopwatch.stop();

      if (response.statusCode == 200) {
        try {
          final decoded = json.decode(response.body);
          final count = decoded is List
              ? decoded.length
              : (decoded is Map ? decoded.length : 0);
          return EndpointCheckResult(
            name: name,
            url: url,
            success: true,
            statusCode: response.statusCode,
            latencyMs: stopwatch.elapsedMilliseconds,
            details: 'استجابة JSON صالحة ($count سجل/عنصر)',
          );
        } catch (_) {
          return EndpointCheckResult(
            name: name,
            url: url,
            success: false,
            statusCode: response.statusCode,
            latencyMs: stopwatch.elapsedMilliseconds,
            details: 'رد الخادم لا يحتوي على JSON صالح',
          );
        }
      }

      return EndpointCheckResult(
        name: name,
        url: url,
        success: false,
        statusCode: response.statusCode,
        latencyMs: stopwatch.elapsedMilliseconds,
        details: 'كود استجابة غير متوقع (${response.statusCode})',
      );
    } catch (e) {
      stopwatch.stop();
      return EndpointCheckResult(
        name: name,
        url: url,
        success: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        details: 'تعذر الوصول للخادم: $e',
      );
    }
  }
}
