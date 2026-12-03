import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/app_options.dart';
import '../models/device_item.dart';
import '../models/journal_item.dart';
import 'local_storage_service.dart';

/// نتيجة سحب البيانات من السحابة بعد دمج التعديلات المحلية المعلقة.
class CloudPullResult {
  final List<DeviceItem> devices;
  final List<JournalItem> journalEntries;

  const CloudPullResult({
    required this.devices,
    required this.journalEntries,
  });
}

/// خدمة المزامنة السحابية مع Cloudflare Worker لجلب ورفع الأجهزة ودفتر اليومية.
class CloudSyncService {
  static const Map<String, String> _headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'User-Agent': 'AqsaMobileApp/1.0',
  };

  static const Duration _timeout = Duration(seconds: 30);

  Future<CloudPullResult> pullCloudData({
    required List<DeviceItem> currentDevices,
    required List<JournalItem> currentJournal,
  }) async {
    List<DeviceItem> updatedDevices = List.from(currentDevices);
    List<JournalItem> updatedJournal = List.from(currentJournal);

    final responseDevices = await http
        .get(Uri.parse(kCloudVaultUrl), headers: _headers)
        .timeout(_timeout);

    if (responseDevices.statusCode != 200) {
      throw Exception(
        'فشل جلب الأجهزة (HTTP ${responseDevices.statusCode})',
      );
    }

    final dynamic decodedDevices = json.decode(responseDevices.body);
    List cloudDevicesList = [];
    if (decodedDevices is List) {
      cloudDevicesList = decodedDevices;
    } else if (decodedDevices is Map) {
      cloudDevicesList =
          decodedDevices['devices'] ?? decodedDevices.values.toList();
    }

    final cloudDevices = cloudDevicesList
        .whereType<Map>()
        .map((e) => DeviceItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final Map<String, DeviceItem> mergedMap = {};

    for (final d in cloudDevices) {
      mergedMap[d.id] = d;
    }
    for (final d in currentDevices) {
      if (d.isOfflinePending) {
        mergedMap[d.id] = d;
      }
    }

    updatedDevices = mergedMap.values.toList();
    updatedDevices.removeWhere(
      (localDev) =>
          !cloudDevices.any((cloudDev) => cloudDev.id == localDev.id) &&
          !localDev.isOfflinePending,
    );
    LocalStorageService.sortDevices(updatedDevices);

    final responseJournal = await http
        .get(Uri.parse('$kCloudVaultUrl/journal'), headers: _headers)
        .timeout(_timeout);

    if (responseJournal.statusCode != 200) {
      throw Exception(
        'فشل جلب دفتر اليومية (HTTP ${responseJournal.statusCode})',
      );
    }

    final dynamic decodedJournal = json.decode(responseJournal.body);
    List cloudJournalList = [];
    if (decodedJournal is List) {
      cloudJournalList = decodedJournal;
    } else if (decodedJournal is Map) {
      cloudJournalList =
          decodedJournal['journal'] ?? decodedJournal.values.toList();
    }

    final cloudJournal = cloudJournalList
        .whereType<Map>()
        .map((e) => JournalItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final Map<String, JournalItem> mergedJournalMap = {};

    for (final j in cloudJournal) {
      mergedJournalMap[j.id] = j;
    }
    for (final j in currentJournal) {
      if (j.isOfflinePending) {
        mergedJournalMap[j.id] = j;
      }
    }

    updatedJournal = mergedJournalMap.values.toList();
    updatedJournal.removeWhere(
      (localJ) =>
          !cloudJournal.any((cloudJ) => cloudJ.id == localJ.id) &&
          !localJ.isOfflinePending,
    );
    LocalStorageService.sortJournalEntries(updatedJournal);

    return CloudPullResult(
      devices: updatedDevices,
      journalEntries: updatedJournal,
    );
  }

  Future<void> pushDevicesData(List<DeviceItem> devices) async {
    final devicesPayload = devices.map((e) {
      final map = e.toJson();
      map['isOfflinePending'] = false;
      return map;
    }).toList();
    final response = await http
        .post(
          Uri.parse(kCloudVaultUrl),
          headers: _headers,
          body: json.encode(devicesPayload),
        )
        .timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('فشل رفع الأجهزة (HTTP ${response.statusCode})');
    }
  }

  Future<void> pushJournalData(List<JournalItem> journalEntries) async {
    final journalPayload = journalEntries.map((e) {
      final map = e.toJson();
      map['isOfflinePending'] = false;
      return map;
    }).toList();
    final response = await http
        .post(
          Uri.parse('$kCloudVaultUrl/journal'),
          headers: _headers,
          body: json.encode(journalPayload),
        )
        .timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('فشل رفع دفتر اليومية (HTTP ${response.statusCode})');
    }
  }

  Future<List<DeviceItem>> deleteDevicesAndSync({
    required Set<String> deletedIds,
    required List<DeviceItem> currentDevices,
  }) async {
    final response = await http
        .get(Uri.parse(kCloudVaultUrl), headers: _headers)
        .timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception(
        'فشل سحب أحدث البيانات قبل الحذف (HTTP ${response.statusCode})',
      );
    }

    final dynamic decoded = json.decode(response.body);
    List cloudList = [];
    if (decoded is List) {
      cloudList = decoded;
    } else if (decoded is Map) {
      cloudList = decoded['devices'] ?? decoded.values.toList();
    }

    final Map<String, DeviceItem> mergedMap = {};
    for (final raw in cloudList.whereType<Map>()) {
      final item = DeviceItem.fromJson(Map<String, dynamic>.from(raw));
      if (!deletedIds.contains(item.id)) {
        mergedMap[item.id] = item;
      }
    }
    for (final d in currentDevices) {
      if (d.isOfflinePending && !deletedIds.contains(d.id)) {
        mergedMap[d.id] = d;
      }
    }

    final updated = mergedMap.values.toList();
    LocalStorageService.sortDevices(updated);
    await pushDevicesData(updated);
    for (final d in updated) {
      d.isOfflinePending = false;
    }
    return updated;
  }

  Future<List<JournalItem>> deleteJournalAndSync({
    required Set<String> deletedIds,
    required List<JournalItem> currentJournal,
  }) async {
    final response = await http
        .get(Uri.parse('$kCloudVaultUrl/journal'), headers: _headers)
        .timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception(
        'فشل سحب دفتر اليومية قبل الحذف (HTTP ${response.statusCode})',
      );
    }

    final dynamic decoded = json.decode(response.body);
    List cloudList = [];
    if (decoded is List) {
      cloudList = decoded;
    } else if (decoded is Map) {
      cloudList = decoded['journal'] ?? decoded.values.toList();
    }

    final Map<String, JournalItem> mergedMap = {};
    for (final raw in cloudList.whereType<Map>()) {
      final item = JournalItem.fromJson(Map<String, dynamic>.from(raw));
      if (!deletedIds.contains(item.id)) {
        mergedMap[item.id] = item;
      }
    }
    for (final j in currentJournal) {
      if (j.isOfflinePending && !deletedIds.contains(j.id)) {
        mergedMap[j.id] = j;
      }
    }

    final updated = mergedMap.values.toList();
    LocalStorageService.sortJournalEntries(updated);
    await pushJournalData(updated);
    for (final j in updated) {
      j.isOfflinePending = false;
    }
    return updated;
  }

  Future<void> pushCloudData({
    required List<DeviceItem> devices,
    required List<JournalItem> journalEntries,
  }) async {
    await pushDevicesData(devices);
    await pushJournalData(journalEntries);
  }

  /// إرسال نبضة اتصال خفيفة للخادم (/devices) مع تجاهل الأخطاء بصمت في وضع عدم الاتصال أو عدم تفعيل المسار.
  Future<void> sendHeartbeat({
    required String deviceId,
    required String deviceName,
  }) async {
    if (deviceId.trim().isEmpty) return;
    try {
      await http
          .post(
            Uri.parse('$kCloudVaultUrl/devices'),
            headers: _headers,
            body: json.encode({
              'device_id': deviceId,
              'device_name':
                  deviceName.trim().isEmpty ? 'موبايل الصيانة' : deviceName.trim(),
              'last_seen': DateTime.now().toUtc().toIso8601String(),
            }),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      // تجاهل الأخطاء بصمت (أوفلاين أو 404 قبل تفعيل المسار على Cloudflare Worker).
    }
  }
}
