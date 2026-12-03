import 'package:flutter/material.dart';
import '../models/app_options.dart';
import '../models/device_item.dart';

/// بطاقة عرض بيانات تذكرة الجهاز داخل قائمة الأجهزة.
class DeviceCard extends StatelessWidget {
  final DeviceItem device;
  final bool isSelected;
  final bool isMultiSelecting;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final ValueChanged<bool?> onSelectionChanged;
  final VoidCallback onCall;
  final VoidCallback onSendWhatsApp;

  const DeviceCard({
    super.key,
    required this.device,
    required this.isSelected,
    required this.isMultiSelecting,
    required this.onTap,
    required this.onLongPress,
    required this.onSelectionChanged,
    required this.onCall,
    required this.onSendWhatsApp,
  });

  @override
  Widget build(BuildContext context) {
    final d = device;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1.5,
      color: isSelected ? Colors.blue.shade50 : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? kPrimaryColor : Colors.transparent,
          width: isSelected ? 2 : 0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: kPrimaryColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '#${d.id}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      d.clientName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    d.formattedDateTime,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (d.isOfflinePending)
                    Container(
                      margin: const EdgeInsets.only(left: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade100,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'محلي ⏳',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.brown,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  if (isMultiSelecting)
                    Checkbox(
                      value: isSelected,
                      onChanged: onSelectionChanged,
                    )
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.call,
                            color: Colors.blue,
                            size: 20,
                          ),
                          tooltip: 'اتصال هاتفي',
                          onPressed: onCall,
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.receipt_long,
                            color: Colors.green,
                            size: 20,
                          ),
                          tooltip: 'إرسال التذكرة للعميل',
                          onPressed: onSendWhatsApp,
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: getDeviceStatusBgColor(d.status),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      d.status,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'الموقع: ${d.location}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.blueGrey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'الجهاز: ${d.deviceType} | الملحقات: ${d.accessories}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              Text(
                'العطل: ${d.problem}',
                style: const TextStyle(
                  color: Color(0xFF374151),
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (d.notes.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'ملاحظات: ${d.notes}',
                  style: const TextStyle(
                    color: Colors.brown,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
              const Divider(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'الحساب: ${d.cost.toStringAsFixed(0)} ج.م',
                    style: const TextStyle(
                      color: Colors.teal,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    'خارجي: ${d.externalCost.toStringAsFixed(0)} ج.م',
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    'الصافي: ${d.netProfit.toStringAsFixed(0)} ج.م',
                    style: const TextStyle(
                      color: kPrimaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
