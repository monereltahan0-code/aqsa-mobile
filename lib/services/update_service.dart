import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// معلومات أحدث إصدار متاح على GitHub Releases.
class AppReleaseInfo {
  final String tagName;
  final String version;
  final String releaseNotes;
  final String downloadUrl;
  final String assetName;
  final int assetSizeBytes;

  const AppReleaseInfo({
    required this.tagName,
    required this.version,
    required this.releaseNotes,
    required this.downloadUrl,
    required this.assetName,
    required this.assetSizeBytes,
  });
}

/// نتيجة فحص التحديثات مقارنةً بالإصدار المثبت حالياً.
class UpdateCheckResult {
  final String currentVersion;
  final bool hasUpdate;
  final AppReleaseInfo? latestRelease;
  final bool noReleasePublishedYet;

  const UpdateCheckResult({
    required this.currentVersion,
    required this.hasUpdate,
    this.latestRelease,
    this.noReleasePublishedYet = false,
  });
}

/// خدمة التحقق من تحديثات التطبيق وتحميل ملف APK وتثبيته عبر GitHub Releases.
class UpdateService {
  static const String latestReleaseApiUrl =
      'https://api.github.com/repos/monereltahan0-code/aqsa-mobile/releases/latest';

  static const Map<String, String> _githubHeaders = {
    'Accept': 'application/vnd.github+json',
    'User-Agent': 'AqsaMobileApp/1.0',
  };

  /// قراءة رقم الإصدار المثبت حالياً (مثل 1.0.0).
  Future<String> getCurrentAppVersion() async {
    final info = await PackageInfo.fromPlatform();
    return info.version.trim();
  }

  /// تنظيف رقم الإصدار من بادئة v وأرقام البناء (+build).
  static String normalizeVersion(String raw) {
    var cleaned = raw.trim();
    if (cleaned.startsWith('v') || cleaned.startsWith('V')) {
      cleaned = cleaned.substring(1);
    }
    final plusIdx = cleaned.indexOf('+');
    if (plusIdx != -1) {
      cleaned = cleaned.substring(0, plusIdx);
    }
    final dashIdx = cleaned.indexOf('-');
    if (dashIdx != -1) {
      cleaned = cleaned.substring(0, dashIdx);
    }
    return cleaned.trim();
  }

  /// مقارنة إصدارين بنظام SemVer وإرجاع true إذا كان latest أحدث من current.
  static bool isNewerVersion(String latestRaw, String currentRaw) {
    final latestParts = normalizeVersion(latestRaw)
        .split('.')
        .map((e) => int.tryParse(e.replaceAll(RegExp(r'\D'), '')) ?? 0)
        .toList();
    final currentParts = normalizeVersion(currentRaw)
        .split('.')
        .map((e) => int.tryParse(e.replaceAll(RegExp(r'\D'), '')) ?? 0)
        .toList();

    final maxLen = latestParts.length > currentParts.length
        ? latestParts.length
        : currentParts.length;

    for (int i = 0; i < maxLen; i++) {
      final l = i < latestParts.length ? latestParts[i] : 0;
      final c = i < currentParts.length ? currentParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    return false;
  }

  /// التحقق من توفر إصدار أحدث على GitHub Releases.
  Future<UpdateCheckResult> checkForUpdates() async {
    final currentVersion = await getCurrentAppVersion();
    final response = await http
        .get(Uri.parse(latestReleaseApiUrl), headers: _githubHeaders)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 404) {
      return UpdateCheckResult(
        currentVersion: currentVersion,
        hasUpdate: false,
        noReleasePublishedYet: true,
      );
    }

    if (response.statusCode != 200) {
      throw Exception('تعذر الاتصال بخادم التحديثات (HTTP ${response.statusCode})');
    }

    final decoded = json.decode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('استجابة غير متوقعة من GitHub Releases');
    }

    final tagName = (decoded['tag_name'] ?? '').toString().trim();
    final latestVersion = normalizeVersion(tagName);
    final body = (decoded['body'] ?? '').toString().trim();
    final assets = decoded['assets'];

    String downloadUrl = '';
    String assetName = 'app-release.apk';
    int assetSize = 0;

    if (assets is List) {
      for (final asset in assets) {
        if (asset is Map) {
          final name = (asset['name'] ?? '').toString();
          final url = (asset['browser_download_url'] ?? '').toString();
          if (name.toLowerCase().endsWith('.apk') && url.isNotEmpty) {
            assetName = name;
            downloadUrl = url;
            assetSize = (asset['size'] is num)
                ? (asset['size'] as num).toInt()
                : 0;
            break;
          }
        }
      }
    }

    if (tagName.isEmpty || downloadUrl.isEmpty) {
      return UpdateCheckResult(
        currentVersion: currentVersion,
        hasUpdate: false,
      );
    }

    final releaseInfo = AppReleaseInfo(
      tagName: tagName,
      version: latestVersion,
      releaseNotes:
          body.isNotEmpty ? body : 'تحسينات في الأداء وإصلاحات عامة.',
      downloadUrl: downloadUrl,
      assetName: assetName,
      assetSizeBytes: assetSize,
    );

    final newer = isNewerVersion(latestVersion, currentVersion);
    return UpdateCheckResult(
      currentVersion: currentVersion,
      hasUpdate: newer,
      latestRelease: releaseInfo,
    );
  }

  /// تحميل ملف APK إلى مجلد الكاش المؤقت مع تحديث نسبة التقدم.
  Future<String> downloadApk({
    required String url,
    required String fileName,
    required void Function(double progress, int receivedBytes, int totalBytes)
        onProgress,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final filePath = '${tempDir.path}/$safeName';
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }

    final client = http.Client();
    IOSink? sink;
    try {
      final request = http.Request('GET', Uri.parse(url));
      request.headers['User-Agent'] = 'AqsaMobileApp/1.0';
      final streamed = await client.send(request).timeout(
            const Duration(minutes: 5),
          );

      if (streamed.statusCode != 200) {
        throw Exception('فشل تحميل ملف التحديث (HTTP ${streamed.statusCode})');
      }

      final totalBytes = streamed.contentLength ?? 0;
      int receivedBytes = 0;
      sink = file.openWrite();

      await for (final chunk in streamed.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        final progress = totalBytes > 0 ? receivedBytes / totalBytes : -1.0;
        onProgress(progress.clamp(-1.0, 1.0), receivedBytes, totalBytes);
      }

      await sink.flush();
      await sink.close();
      sink = null;

      if (!await file.exists() || await file.length() == 0) {
        throw Exception('ملف التحديث المحمل فارغ أو تالف.');
      }

      return filePath;
    } catch (e) {
      await sink?.close();
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {}
      }
      rethrow;
    } finally {
      client.close();
    }
  }

  /// طلب إذن تثبيت الحزم عند الحاجة وفتح مثبت الأندرويد عبر FileProvider.
  /// يعيد null عند النجاح أو رسالة الخطأ عند الفشل.
  Future<String?> installApk(String filePath) async {
    if (Platform.isAndroid) {
      final installPerm = await Permission.requestInstallPackages.status;
      if (!installPerm.isGranted) {
        await Permission.requestInstallPackages.request();
      }
    }
    final result = await OpenFilex.open(
      filePath,
      type: 'application/vnd.android.package-archive',
    );
    if (result.type == ResultType.done) {
      return null;
    }
    return result.message;
  }
}
