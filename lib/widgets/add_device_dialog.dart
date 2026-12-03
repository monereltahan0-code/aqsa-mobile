import 'package:flutter/material.dart';
import '../models/app_options.dart';
import '../models/device_item.dart';

/// نافذة إضافة إيصال / جهاز صيانة أو شراء جديد.
Future<void> showAddDeviceDialog({
  required BuildContext context,
  required String currentEmployeeDeviceName,
  required List<DeviceItem> existingDevices,
  required ValueChanged<DeviceItem> onSave,
}) async {
  final fKey = GlobalKey<FormState>();
  String cName = '';
  String phone = '';
  String city = '';
  String problem = '';
  String notes = '';
  String location = kStorageLocations.first;
  String operationType = 'صيانة';
  String deviceTypeMain = kDeviceTypesList.first;
  String deviceTypeSub = 'HP';
  final List<String> selectedAccessories = [];
  String maintenanceType = 'صيانة داخلية';
  String receiver = currentEmployeeDeviceName;
  double cost = 0.0;
  double extCost = 0.0;
  String currentStatus = 'قيد الفحص (بالمحل)';

  await showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setDState) {
        final subs = getDeviceSubTypes(deviceTypeMain);

        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Row(
              children: [
                Icon(Icons.add_circle, color: kPrimaryColor),
                SizedBox(width: 8),
                Text(
                  'إضافة إيصال / جهاز جديد',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Form(
                  key: fKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'اسم العميل',
                          prefixIcon: Icon(Icons.person),
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                        onSaved: (v) => cName = v!,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'رقم الهاتف',
                          prefixIcon: Icon(Icons.phone),
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                        keyboardType: TextInputType.phone,
                        onSaved: (v) => phone = v!,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'البلد / المدينة',
                          prefixIcon: Icon(Icons.location_city),
                          border: OutlineInputBorder(),
                        ),
                        onSaved: (v) => city = v ?? '',
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'نوع العملية',
                          prefixIcon: Icon(Icons.category),
                          border: OutlineInputBorder(),
                        ),
                        initialValue: operationType,
                        items: const [
                          DropdownMenuItem(value: 'صيانة', child: Text('صيانة')),
                          DropdownMenuItem(
                            value: 'شراء',
                            child: Text('شراء من عميل'),
                          ),
                        ],
                        onChanged: (v) {
                          setDState(() {
                            operationType = v!;
                            if (operationType == 'شراء') {
                              currentStatus = 'تحت الاختبار';
                            } else {
                              currentStatus = 'قيد الفحص (بالمحل)';
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'نوع الجهاز الرئيسي',
                          prefixIcon: Icon(Icons.devices),
                          border: OutlineInputBorder(),
                        ),
                        initialValue: deviceTypeMain,
                        items: kDeviceTypesList
                            .map(
                              (dt) => DropdownMenuItem(
                                value: dt,
                                child: Text(dt),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          setDState(() {
                            deviceTypeMain = v!;
                            final nextSubs = getDeviceSubTypes(deviceTypeMain);
                            if (nextSubs.isNotEmpty) {
                              deviceTypeSub = nextSubs.first;
                            }
                          });
                        },
                      ),
                      if (subs.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            labelText: 'الماركة / الفئة الفرعية',
                            prefixIcon: Icon(Icons.branding_watermark),
                            border: OutlineInputBorder(),
                          ),
                          initialValue: subs.contains(deviceTypeSub)
                              ? deviceTypeSub
                              : subs.first,
                          items: subs
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setDState(() => deviceTypeSub = v!),
                        ),
                      ],
                      const SizedBox(height: 10),
                      TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'وصف العطل أو مواصفات الجهاز',
                          prefixIcon: Icon(Icons.build),
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                        onSaved: (v) => problem = v!,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'ملاحظات التذكرة',
                          prefixIcon: Icon(Icons.note),
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 2,
                        onSaved: (v) => notes = v ?? '',
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'الملحقات المستلمة:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 4.0,
                        children: kCommonAccessoriesList.map((acc) {
                          final isChecked = selectedAccessories.contains(acc);
                          return FilterChip(
                            label: Text(
                              acc,
                              style: const TextStyle(fontSize: 12),
                            ),
                            selected: isChecked,
                            onSelected: (bool selected) {
                              setDState(() {
                                if (selected) {
                                  selectedAccessories.add(acc);
                                } else {
                                  selectedAccessories.remove(acc);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: receiver,
                        decoration: const InputDecoration(
                          labelText: 'اسم الموظف المستلم',
                          prefixIcon: Icon(Icons.badge),
                          border: OutlineInputBorder(),
                        ),
                        onSaved: (v) =>
                            receiver = v ?? currentEmployeeDeviceName,
                      ),
                      if (operationType == 'صيانة') ...[
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            labelText: 'نوع الصيانة',
                            prefixIcon: Icon(Icons.handyman),
                            border: OutlineInputBorder(),
                          ),
                          initialValue: maintenanceType,
                          items: const [
                            DropdownMenuItem(
                              value: 'صيانة داخلية',
                              child: Text('صيانة داخلية'),
                            ),
                            DropdownMenuItem(
                              value: 'صيانة خارجية',
                              child: Text('صيانة خارجية'),
                            ),
                          ],
                          onChanged: (v) =>
                              setDState(() => maintenanceType = v!),
                        ),
                      ],
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'مكان الحفظ والتخزين',
                          prefixIcon: Icon(Icons.shelves),
                          border: OutlineInputBorder(),
                        ),
                        initialValue: location,
                        isExpanded: true,
                        items: kStorageLocations
                            .map(
                              (l) => DropdownMenuItem(
                                value: l,
                                child: Text(
                                  l,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setDState(() => location = v!),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              decoration: InputDecoration(
                                labelText: operationType == 'شراء'
                                    ? 'سعر الشراء (ج.م)'
                                    : 'حساب العميل المستحق (ج.م)',
                                prefixIcon: const Icon(Icons.attach_money),
                                border: const OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.number,
                              onSaved: (v) =>
                                  cost = double.tryParse(v ?? '0') ?? 0.0,
                            ),
                          ),
                          if (operationType == 'صيانة' &&
                              maintenanceType == 'صيانة خارجية') ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextFormField(
                                decoration: const InputDecoration(
                                  labelText: 'تكلفة المركز الخارجي',
                                  prefixIcon: Icon(Icons.money_off),
                                  border: OutlineInputBorder(),
                                ),
                                keyboardType: TextInputType.number,
                                onSaved: (v) =>
                                    extCost = double.tryParse(v ?? '0') ?? 0.0,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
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

                    int maxId = 0;
                    for (final d in existingDevices) {
                      final int parsed = int.tryParse(d.id) ?? 0;
                      if (parsed > maxId) maxId = parsed;
                    }
                    final newId = (maxId + 1).toString();

                    final accessoriesString = selectedAccessories.isEmpty
                        ? 'بدون ملحقات'
                        : selectedAccessories.join('، ');
                    final subText =
                        subs.isNotEmpty ? ' ($deviceTypeSub)' : '';
                    final finalDeviceTypeName =
                        '[$operationType] $deviceTypeMain$subText';

                    final newItem = DeviceItem(
                      id: newId,
                      clientName: cName,
                      phone: phone,
                      city: city,
                      deviceType: finalDeviceTypeName,
                      problem: problem,
                      accessories: accessoriesString,
                      notes: notes,
                      location: location,
                      status: currentStatus,
                      maintenanceType:
                          operationType == 'شراء' ? 'شراء' : maintenanceType,
                      receiver: receiver,
                      externalCost: extCost,
                      cost: cost,
                      date: DateTime.now(),
                      isOfflinePending: true,
                    );

                    Navigator.pop(ctx);
                    onSave(newItem);
                  }
                },
                child: const Text('حفظ وإصدار التذكرة'),
              ),
            ],
          ),
        );
      },
    ),
  );
}
