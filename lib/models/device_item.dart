import 'package:intl/intl.dart' as intl;

/// نموذج تذكرة الجهاز (صيانة أو شراء) المتوافق مع التخزين المحلي والسحابي.
class DeviceItem {
  String id;
  String clientName;
  String phone;
  String city;
  String deviceType;
  String problem;
  String accessories;
  String notes;
  String techReport;
  String location;
  String status;
  String maintenanceType;
  String receiver;
  double externalCost;
  double cost;
  DateTime date;
  String entryDate;
  String sentOutDate;
  String returnedDate;
  String deliveredDate;
  List<String> journeyLog;
  bool isOfflinePending;

  DeviceItem({
    required this.id,
    required this.clientName,
    required this.phone,
    this.city = '',
    required this.deviceType,
    required this.problem,
    this.accessories = 'بدون ملحقات',
    this.notes = '',
    this.techReport = '',
    required this.location,
    required this.status,
    this.maintenanceType = 'صيانة داخلية',
    this.receiver = '',
    this.externalCost = 0.0,
    required this.cost,
    required this.date,
    this.entryDate = '',
    this.sentOutDate = '',
    this.returnedDate = '',
    this.deliveredDate = '',
    List<String>? journeyLog,
    this.isOfflinePending = false,
  }) : journeyLog = journeyLog ?? ['استلام الجهاز ودخوله المركز'];

  double get netProfit => cost - externalCost;

  String get formattedDateTime {
    try {
      return intl.DateFormat('yyyy/MM/dd hh:mm a', 'ar').format(date);
    } catch (_) {
      return intl.DateFormat('yyyy/MM/dd hh:mm a').format(date);
    }
  }

  static double _parseDouble(dynamic value, [double fallback = 0.0]) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim()) ?? fallback;
  }

  static String _parseString(dynamic value, [String fallback = '']) {
    if (value == null) return fallback;
    return value.toString();
  }

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    return value?.toString().trim().toLowerCase() == 'true';
  }

  static List<String> _parseStringList(
    dynamic value,
    List<String> fallback,
  ) {
    if (value is List) {
      return value.map((e) => e?.toString() ?? '').where((e) => e.isNotEmpty).toList();
    }
    return List<String>.from(fallback);
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id.toString(),
      'client_name': clientName,
      'client_phone': phone,
      'client_city': city,
      'device_type': deviceType,
      'issue': problem,
      'accessories': accessories,
      'notes': notes,
      'techReport': techReport,
      'storage_location': location,
      'status': status,
      'maintenance_type': maintenanceType,
      'received_by': receiver,
      'total_external_cost': externalCost,
      'cost': cost,
      'created_at': date.toIso8601String(),
      'entry_date': entryDate,
      'sent_out_date': sentOutDate,
      'returned_date': returnedDate,
      'delivered_date': deliveredDate,
      'journeyLog': journeyLog,
      'isOfflinePending': isOfflinePending,
    };
  }

  factory DeviceItem.fromJson(Map<String, dynamic> map) {
    DateTime parsedDate = DateTime.now();
    final rawCreatedAt = map['created_at'] ?? map['entry_date'];
    if (rawCreatedAt != null && rawCreatedAt.toString().trim().isNotEmpty) {
      parsedDate =
          DateTime.tryParse(rawCreatedAt.toString().trim()) ?? DateTime.now();
    }
    final parsedLog = _parseStringList(map['journeyLog'], ['استلام الجهاز']);
    return DeviceItem(
      id: map['id']?.toString() ?? '1',
      clientName: _parseString(map['client_name'] ?? map['clientName'], 'عميل'),
      phone: _parseString(map['client_phone'] ?? map['phone'], '01000000000'),
      city: _parseString(map['client_city']),
      deviceType: _parseString(
        map['device_type'] ?? map['deviceType'],
        'جهاز صيانة',
      ),
      problem: _parseString(map['issue'] ?? map['problem'], 'فحص عام'),
      accessories: _parseString(map['accessories'], 'بدون ملحقات'),
      notes: _parseString(map['notes']),
      techReport: _parseString(map['techReport']),
      location: _parseString(
        map['storage_location'] ?? map['location'],
        'استاند - رف 1',
      ),
      status: _parseString(map['status'], 'قيد الفحص (بالمحل)'),
      maintenanceType: _parseString(
        map['maintenance_type'] ?? map['maintenanceType'],
        'صيانة داخلية',
      ),
      receiver: _parseString(map['received_by'] ?? map['receiver']),
      externalCost: _parseDouble(
        map['total_external_cost'] ?? map['externalCost'],
      ),
      cost: _parseDouble(map['cost']),
      date: parsedDate,
      entryDate: _parseString(map['entry_date']),
      sentOutDate: _parseString(map['sent_out_date']),
      returnedDate: _parseString(map['returned_date']),
      deliveredDate: _parseString(map['delivered_date']),
      journeyLog: parsedLog.isNotEmpty ? parsedLog : ['استلام الجهاز'],
      isOfflinePending: _parseBool(map['isOfflinePending']),
    );
  }
}
