import 'package:flutter/material.dart';
import '../models/app_options.dart';
import '../services/update_service.dart';

/// نافذة عرض تفاصيل التحديث المتاح وتحميل وتثبيت ملف APK بنقرة واحدة.
Future<void> showAppUpdateDialog({
  required BuildContext context,
  required UpdateCheckResult checkResult,
  required UpdateService updateService,
}) async {
  final release = checkResult.latestRelease;
  if (release == null) return;

  bool isDownloading = false;
  double progress = 0.0;
  int receivedBytes = 0;
  int totalBytes = release.assetSizeBytes;
  String? errorMessage;

  String formatMb(int bytes) {
    if (bytes <= 0) return '0.0';
    return (bytes / (1024 * 1024)).toStringAsFixed(1);
  }

  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (dialogCtx, setDState) {
        Future<void> startDownloadAndInstall() async {
          setDState(() {
            isDownloading = true;
            progress = 0.0;
            receivedBytes = 0;
            errorMessage = null;
          });

          try {
            final apkPath = await updateService.downloadApk(
              url: release.downloadUrl,
              fileName: 'aqsa_update_${release.version}.apk',
              onProgress: (p, rec, tot) {
                if (!dialogCtx.mounted) return;
                setDState(() {
                  progress = p;
                  receivedBytes = rec;
                  if (tot > 0) totalBytes = tot;
                });
              },
            );

            final installError = await updateService.installApk(apkPath);
            if (!dialogCtx.mounted) return;

            if (installError == null) {
              Navigator.pop(dialogCtx);
            } else {
              setDState(() {
                isDownloading = false;
                errorMessage =
                    'تعذر فتح مثبت النظام ($installError). يرجى السماح بتثبيت التطبيقات من الإعدادات.';
              });
            }
          } catch (e) {
            if (!dialogCtx.mounted) return;
            setDState(() {
              isDownloading = false;
              errorMessage = 'فشل تحميل التحديث: $e';
            });
          }
        }

        final percentText =
            progress >= 0 ? '${(progress * 100).toStringAsFixed(0)}%' : '...';

        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: kPrimaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.system_update,
                    color: kPrimaryColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تحديث جديد متاح (${release.tagName})',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'الحالي: v${checkResult.currentVersion}  ←  الجديد: v${release.version}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.blueGrey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ما الجديد في هذا الإصدار:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxHeight: 170),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: SingleChildScrollView(
                        child: Text(
                          release.releaseNotes,
                          style: const TextStyle(fontSize: 12.5, height: 1.5),
                        ),
                      ),
                    ),
                    if (isDownloading) ...[
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'جاري تحميل التحديث... $percentText',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: kPrimaryColor,
                            ),
                          ),
                          Text(
                            totalBytes > 0
                                ? '${formatMb(receivedBytes)} / ${formatMb(totalBytes)} MB'
                                : '${formatMb(receivedBytes)} MB',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.blueGrey,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: progress >= 0 ? progress : null,
                          minHeight: 8,
                          color: kPrimaryColor,
                        ),
                      ),
                    ],
                    if (errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Text(
                          errorMessage!,
                          style: TextStyle(
                            color: Colors.red.shade800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isDownloading ? null : () => Navigator.pop(dialogCtx),
                child: const Text('لاحقاً'),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: isDownloading ? null : startDownloadAndInstall,
                icon: isDownloading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.download, size: 18),
                label: Text(
                  isDownloading
                      ? 'جاري التحميل...'
                      : 'تحميل وتثبيت التحديث الآن',
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
