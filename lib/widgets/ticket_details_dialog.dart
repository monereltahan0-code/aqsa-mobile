import 'package:flutter/material.dart';
import '../models/app_options.dart';
import '../models/device_item.dart';

/// نافذة عرض وتعديل تفاصيل تذكرة الصيانة أو الشراء.
Future<void> showTicketDetailsDialog({
  required BuildContext context,
  required DeviceItem device,
  required VoidCallback onDelete,
  required VoidCallback onCall,
  required VoidCallback onSendWhatsApp,
  required VoidCallback onSave,
}) async {
  final fKey = GlobalKey<FormState>();
  String clientName = device.clientName;
  String phone = device.phone;
  String city = device.city;
  String deviceType = device.deviceType;
  String problem = device.problem;
  String accessories = device.accessories;
  String currentStatus = device.status;
  String currentLocation = device.location;
  String maintenanceType = device.maintenanceType;
  String receiver = device.receiver;
  final costCtrl = TextEditingController(text: device.cost.toStringAsFixed(0));
  final extCostCtrl =
      TextEditingController(text: device.externalCost.toStringAsFixed(0));
  final reportCtrl = TextEditingController(text: device.techReport);
  final notesCtrl = TextEditingController(text: device.notes);

  await showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setDState) {
        final bool isPurchase = device.deviceType.contains('[شراء]');
        final List<String> availableStatuses =
            isPurchase ? kPurchaseStatuses : kDeviceStatuses;

        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'تعديل التذكرة #${device.id}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: kPrimaryColor,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () {
                    Navigator.pop(ctx);
                    onDelete();
                  },
                ),
              ],
            ),
            content: SizedBox(
              width: 540,
              child: SingleChildScrollView(
                child: Form(
                  key: fKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'وقت الاستلام: ${device.formattedDateTime}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueGrey,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: clientName,
                        decoration: const InputDecoration(
                          labelText: 'اسم العميل',
                          prefixIcon: Icon(Icons.person),
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                        onSaved: (v) => clientName = v!,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: phone,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'رقم الهاتف',
                          prefixIcon: Icon(Icons.phone),
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                        onSaved: (v) => phone = v!,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: city,
                        decoration: const InputDecoration(
                          labelText: 'البلد / المدينة',
                          prefixIcon: Icon(Icons.location_city),
                          border: OutlineInputBorder(),
                        ),
                        onSaved: (v) => city = v ?? '',
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: deviceType,
                        decoration: const InputDecoration(
                          labelText: 'نوع الجهاز',
                          prefixIcon: Icon(Icons.devices),
                          border: OutlineInputBorder(),
                        ),
                        onSaved: (v) => deviceType = v ?? '',
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: problem,
                        decoration: const InputDecoration(
                          labelText: 'وصف العطل / الجهاز',
                          prefixIcon: Icon(Icons.build),
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                        onSaved: (v) => problem = v!,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: notesCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'ملاحظات التذكرة',
                          prefixIcon: Icon(Icons.note),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: accessories,
                        decoration: const InputDecoration(
                          labelText: 'الملحقات المستلمة',
                          prefixIcon: Icon(Icons.cable),
                          border: OutlineInputBorder(),
                        ),
                        onSaved: (v) => accessories = v ?? '',
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: receiver,
                        decoration: const InputDecoration(
                          labelText: 'الموظف المستلم',
                          prefixIcon: Icon(Icons.badge),
                          border: OutlineInputBorder(),
                        ),
                        onSaved: (v) => receiver = v ?? '',
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'حالة الفحص / الطلب',
                          prefixIcon: Icon(Icons.timeline),
                          border: OutlineInputBorder(),
                        ),
                        initialValue: availableStatuses.contains(currentStatus)
                            ? currentStatus
                            : availableStatuses.first,
                        isExpanded: true,
                        items: availableStatuses
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(
                                  s,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setDState(() => currentStatus = v!),
                      ),
                      const SizedBox(height: 10),
                      Builder(
                        builder: (context) {
                          final locationOptions = [
                            ...kStorageLocations,
                            if (!kStorageLocations.contains(currentLocation))
                              currentLocation,
                          ];
                          return DropdownButtonFormField<String>(
                            decoration: const InputDecoration(
                              labelText: 'مكان الحفظ والتخزين',
                              prefixIcon: Icon(Icons.shelves),
                              border: OutlineInputBorder(),
                            ),
                            initialValue: currentLocation,
                            isExpanded: true,
                            items: locationOptions
                                .map(
                                  (l) => DropdownMenuItem(
                                    value: l,
                                    child: Text(
                                      l.isEmpty ? 'غير محدد' : l,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setDState(() => currentLocation = v!),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: costCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'المبلغ المستحق (ج.م)',
                                prefixIcon: Icon(Icons.attach_money),
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          if (!isPurchase) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: extCostCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'تكلفة المركز الخارجي',
                                  prefixIcon: Icon(Icons.money_off),
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: reportCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'التقرير الفني',
                          prefixIcon: Icon(Icons.note_alt_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.call, color: Colors.blue),
                        tooltip: 'اتصال هاتفي',
                        onPressed: onCall,
                      ),
                      IconButton(
                        icon:
                            const Icon(Icons.receipt_long, color: Colors.green),
                        tooltip: 'إرسال التذكرة للعميل عبر الواتساب',
                        onPressed: onSendWhatsApp,
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('إلغاء'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimaryColor,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          if (fKey.currentState!.validate()) {
                            fKey.currentState!.save();
                            device.clientName = clientName;
                            device.phone = phone;
                            device.city = city;
                            device.deviceType = deviceType;
                            device.problem = problem;
                            device.notes = notesCtrl.text.trim();
                            device.accessories = accessories;
                            device.status = currentStatus;
                            device.location = currentLocation;
                            device.maintenanceType = maintenanceType;
                            device.receiver = receiver;
                            device.cost =
                                double.tryParse(costCtrl.text) ?? device.cost;
                            device.externalCost =
                                double.tryParse(extCostCtrl.text) ??
                                    device.externalCost;
                            device.techReport = reportCtrl.text.trim();
                            device.isOfflinePending = true;

                            Navigator.pop(ctx);
                            onSave();
                          }
                        },
                        child: const Text('حفظ التعديلات'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}
