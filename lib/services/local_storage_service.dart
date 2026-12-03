import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';
import '../models/device_item.dart';
import '../models/journal_item.dart';

/// خدمة التخزين المحلي عبر SharedPreferences مع الحفاظ الكامل على مفاتيح وهيكلة JSON الحالية.
class LocalStorageService {
  static const String _keyCenterPhone = 'saved_center_phone';
  static const String _keyExternalPhone = 'saved_external_phone';
  static const String _keyCenterName = 'saved_center_name';
  static const String _keyDeviceName = 'saved_device_name';
  static const String _keyHeartbeatDeviceName = 'saved_heartbeat_device_name';
  static const String _keyHeartbeatDeviceId = 'saved_heartbeat_device_id';
  static const String _keyDevicesVault = 'aqsa_offline_vault';
  static const String _keyJournalVault = 'aqsa_journal_vault';

  Future<String> getOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_keyHeartbeatDeviceId);
    if (existing != null && existing.trim().isNotEmpty) {
      return existing;
    }
    final generated =
        'mob_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(9000) + 1000}';
    await prefs.setString(_keyHeartbeatDeviceId, generated);
    return generated;
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return AppSettings(
      centerPhone: prefs.getString(_keyCenterPhone) ?? '01012345678',
      externalCenterPhone: prefs.getString(_keyExternalPhone) ?? '01111111111',
      centerName: prefs.getString(_keyCenterName) ?? 'مركز صيانة شركة الاقصى',
      currentEmployeeDeviceName:
          prefs.getString(_keyDeviceName) ?? 'موبايل المحل',
      deviceName:
          prefs.getString(_keyHeartbeatDeviceName) ?? 'موبايل الصيانة',
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCenterPhone, settings.centerPhone);
    await prefs.setString(_keyExternalPhone, settings.externalCenterPhone);
    await prefs.setString(_keyCenterName, settings.centerName);
    await prefs.setString(_keyDeviceName, settings.currentEmployeeDeviceName);
    await prefs.setString(_keyHeartbeatDeviceName, settings.deviceName);
  }

  Future<List<DeviceItem>> loadDevices() async {
    final prefs = await SharedPreferences.getInstance();
    final String? savedData = prefs.getString(_keyDevicesVault);
    if (savedData == null) return [];

    try {
      final List decoded = json.decode(savedData);
      final devices = decoded.map((e) => DeviceItem.fromJson(e)).toList();
      sortDevices(devices);
      return devices;
    } catch (_) {
      return [];
    }
  }

  Future<List<JournalItem>> loadJournalEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final String? savedJournal = prefs.getString(_keyJournalVault);
    if (savedJournal == null) return [];

    try {
      final List decodedJ = json.decode(savedJournal);
      final entries = decodedJ.map((e) => JournalItem.fromJson(e)).toList();
      sortJournalEntries(entries);
      return entries;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveDevices(List<DeviceItem> devices) async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = json.encode(devices.map((e) => e.toJson()).toList());
    await prefs.setString(_keyDevicesVault, encoded);
  }

  Future<void> saveJournalEntries(List<JournalItem> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final String encodedJournal =
        json.encode(entries.map((e) => e.toJson()).toList());
    await prefs.setString(_keyJournalVault, encodedJournal);
  }

  Future<void> saveAll(
    List<DeviceItem> devices,
    List<JournalItem> journalEntries,
  ) async {
    await saveDevices(devices);
    await saveJournalEntries(journalEntries);
  }

  static void sortDevices(List<DeviceItem> devices) {
    devices.sort((a, b) {
      final int idA = int.tryParse(a.id) ?? 0;
      final int idB = int.tryParse(b.id) ?? 0;
      if (idA != idB) {
        return idB.compareTo(idA);
      }
      return b.date.compareTo(a.date);
    });
  }

  static void sortJournalEntries(List<JournalItem> entries) {
    entries.sort((a, b) => b.date.compareTo(a.date));
  }
}
