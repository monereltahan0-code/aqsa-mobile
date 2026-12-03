/// نموذج نتيجة فحص الاتصال بنقطة نهاية سحابية (Cloudflare Worker).
class EndpointCheckResult {
  final String name;
  final String url;
  final bool success;
  final int? statusCode;
  final int latencyMs;
  final String details;

  const EndpointCheckResult({
    required this.name,
    required this.url,
    required this.success,
    this.statusCode,
    required this.latencyMs,
    required this.details,
  });
}

/// نموذج تقرير فحص الاتصال الشامل بالخادم السحابي باللغة العربية.
class ConnectionCheckResult {
  final DateTime checkedAt;
  final List<EndpointCheckResult> endpoints;

  const ConnectionCheckResult({
    required this.checkedAt,
    required this.endpoints,
  });

  bool get allPassed =>
      endpoints.isNotEmpty && endpoints.every((e) => e.success);

  String toArabicReport() {
    final buffer = StringBuffer();
    buffer.writeln(
      allPassed
          ? '✅ حالة الاتصال العامة: متصل بنجاح'
          : '⚠️ حالة الاتصال العامة: توجد مشكلة في الاتصال',
    );
    buffer.writeln('────────────────────────');
    for (final ep in endpoints) {
      final icon = ep.success ? '🟢' : '🔴';
      final codeText = ep.statusCode != null ? 'HTTP ${ep.statusCode}' : 'بدون رد';
      buffer.writeln('$icon ${ep.name}');
      buffer.writeln('   • الرابط: ${ep.url}');
      buffer.writeln('   • الحالة: $codeText | زمن الاستجابة: ${ep.latencyMs} مللي ثانية');
      buffer.writeln('   • التفاصيل: ${ep.details}');
    }
    return buffer.toString().trim();
  }
}
