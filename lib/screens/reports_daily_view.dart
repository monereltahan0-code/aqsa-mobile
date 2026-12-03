import 'package:flutter/material.dart';
import '../models/app_options.dart';
import '../models/device_item.dart';

/// شاشة تقارير الأرباح والحسابات اليومية وحالات الأجهزة.
class ReportsDailyView extends StatefulWidget {
  final List<DeviceItem> devices;

  const ReportsDailyView({super.key, required this.devices});

  @override
  State<ReportsDailyView> createState() => _ReportsDailyViewState();
}

class _ReportsDailyViewState extends State<ReportsDailyView> {
  @override
  Widget build(BuildContext context) {
    final double totalRevenue =
        widget.devices.fold(0, (sum, d) => sum + d.cost);
    final double totalExtCost =
        widget.devices.fold(0, (sum, d) => sum + d.externalCost);
    final double netProfit = totalRevenue - totalExtCost;
    final int inProgress = widget.devices
        .where(
          (d) =>
              d.status != 'تم التسليم للعميل' &&
              d.status != 'تم الشراء' &&
              d.status != 'تعذر الإصلاح',
        )
        .length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'تقارير الأرباح والحسابات',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: kPrimaryColor,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _statCard(
                'إجمالي المحصل',
                '${totalRevenue.toStringAsFixed(0)} ج.م',
                Colors.teal,
                Icons.account_balance_wallet,
              ),
              const SizedBox(width: 10),
              _statCard(
                'صافي الأرباح',
                '${netProfit.toStringAsFixed(0)} ج.م',
                kPrimaryColor,
                Icons.trending_up,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _statCard(
                'أجهزة قيد العمل',
                '$inProgress جهاز',
                Colors.amber.shade800,
                Icons.hourglass_top,
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'سجل كافة الأجهزة المسجلة:',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 10),
          widget.devices.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(
                    child: Text(
                      'لا توجد بيانات مسجلة',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                )
              : Column(
                  children: widget.devices
                      .map(
                        (d) => Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: Icon(
                              d.status == 'تم التسليم للعميل' ||
                                      d.status == 'تم الشراء'
                                  ? Icons.check_circle
                                  : Icons.pending,
                              color: d.status == 'تم التسليم للعميل' ||
                                      d.status == 'تم الشراء'
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                            title: Text(
                              '#${d.id} - ${d.clientName} (${d.deviceType})',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              'الحالة: ${d.status} | الوقت: ${d.formattedDateTime}',
                            ),
                            trailing: Text(
                              '${d.cost.toStringAsFixed(0)} ج.م',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.teal,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(fontSize: 11, color: Colors.blueGrey),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
