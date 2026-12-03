import 'package:flutter/material.dart';

/// شريط أدوات المزامنة السحابية وتصدير البيانات المشترك أعلى الشاشات.
class GlobalCloudToolbar extends StatelessWidget {
  final bool isSyncing;
  final VoidCallback onPull;
  final VoidCallback onPush;
  final VoidCallback onRefresh;
  final VoidCallback onExportCsv;

  const GlobalCloudToolbar({
    super.key,
    required this.isSyncing,
    required this.onPull,
    required this.onPush,
    required this.onRefresh,
    required this.onExportCsv,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      color: Colors.white,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: isSyncing ? null : onPull,
                  icon: isSyncing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.cloud_download, size: 18),
                  label: const Text(
                    'جلب البيانات',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: isSyncing ? null : onPush,
                  icon: const Icon(Icons.cloud_upload, size: 18),
                  label: const Text(
                    'رفع البيانات',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo.shade700,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: isSyncing ? null : onRefresh,
                  icon: isSyncing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.refresh, size: 18),
                  label: const Text(
                    'تحديث (Refresh)',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.blueGrey.shade700,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: onExportCsv,
                  icon: const Icon(Icons.table_chart, size: 18),
                  label: const Text(
                    'تصدير Excel',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
