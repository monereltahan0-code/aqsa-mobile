import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/app_options.dart';
import '../models/app_settings.dart';
import '../models/chat_message.dart';
import '../models/device_item.dart';
import '../models/journal_item.dart';
import '../services/cloud_sync_service.dart';
import '../services/communication_service.dart';
import '../services/local_storage_service.dart';
import '../services/update_service.dart';
import '../widgets/add_device_dialog.dart';
import '../widgets/global_cloud_toolbar.dart';
import '../widgets/ticket_details_dialog.dart';
import '../widgets/update_dialog.dart';
import 'devices_tab_view.dart';
import 'internal_chat_view.dart';
import 'journal_view.dart';
import 'live_qr_scanner_view.dart';
import 'reports_daily_view.dart';
import 'settings_view.dart';

/// الشاشة الرئيسية للوحة التحكم التي تربط جميع التبويبات وخدمات التخزين والمزامنة.
class DesktopProDashboard extends StatefulWidget {
  const DesktopProDashboard({super.key});

  @override
  State<DesktopProDashboard> createState() => _DesktopProDashboardState();
}

class _DesktopProDashboardState extends State<DesktopProDashboard> {
  final LocalStorageService _storageService = LocalStorageService();
  final CloudSyncService _cloudSyncService = CloudSyncService();
  final UpdateService _updateService = UpdateService();
  bool _hasCheckedStartupUpdate = false;

  int _selectedNavIndex = 0;
  String _selectedFilter = 'الكل';
  String _searchQuery = '';
  bool _isSyncing = false;
  int _unreadChatCount = 1;
  DateTime? _lastPressedAt;

  final Set<String> _selectedTicketIds = {};
  bool _isMultiSelecting = false;

  AppSettings _settings = const AppSettings();
  String _deviceId = '';
  Timer? _heartbeatTimer;
  List<DeviceItem> _devices = [];
  List<JournalItem> _journalEntries = [];

  final List<ChatMessage> _messages = [
    ChatMessage(
      sender: 'الإدارة',
      text: 'تم تحديث تصميم فواتير اليومية وإضافة اسم الموظف والتعديل الشامل',
      targetDeviceId: null,
      isUrgentAlert: true,
      timestamp: DateTime.now(),
      isMe: false,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadSettingsAndData();
    _heartbeatTimer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => _sendHeartbeat(),
    );
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    super.dispose();
  }

  Future<void> _sendHeartbeat() async {
    if (_deviceId.isEmpty) return;
    await _cloudSyncService.sendHeartbeat(
      deviceId: _deviceId,
      deviceName: _settings.deviceName,
    );
  }

  Future<void> _loadSettingsAndData() async {
    final loadedSettings = await _storageService.loadSettings();
    final loadedDevices = await _storageService.loadDevices();
    final loadedJournal = await _storageService.loadJournalEntries();
    final loadedDeviceId = await _storageService.getOrCreateDeviceId();
    if (!mounted) return;
    setState(() {
      _settings = loadedSettings;
      _devices = loadedDevices;
      _journalEntries = loadedJournal;
      _deviceId = loadedDeviceId;
    });
    _sendHeartbeat();
    _checkForUpdatesSilently();
  }

  Future<void> _checkForUpdatesSilently() async {
    if (_hasCheckedStartupUpdate) return;
    _hasCheckedStartupUpdate = true;
    try {
      final result = await _updateService.checkForUpdates();
      if (!mounted || !result.hasUpdate) return;
      await showAppUpdateDialog(
        context: context,
        checkResult: result,
        updateService: _updateService,
      );
    } catch (_) {
      // فحص صامت عند بدء التشغيل: تجاهل الأخطاء عند عدم توفر الإنترنت.
    }
  }

  Future<void> _saveLocally() async {
    await _storageService.saveAll(_devices, _journalEntries);
  }

  Future<void> _saveJournalLocally() async {
    await _storageService.saveJournalEntries(_journalEntries);
  }

  Future<void> _saveSettingsToPrefs(
    String phone,
    String extPhone,
    String name,
    String employeeDeviceName,
    String heartbeatDeviceName,
  ) async {
    final updated = AppSettings(
      centerPhone: phone,
      externalCenterPhone: extPhone,
      centerName: name,
      currentEmployeeDeviceName: employeeDeviceName,
      deviceName: heartbeatDeviceName,
    );
    await _storageService.saveSettings(updated);
  }

  Future<void> _pullCloudData() async {
    setState(() => _isSyncing = true);
    _sendHeartbeat();
    try {
      final result = await _cloudSyncService.pullCloudData(
        currentDevices: _devices,
        currentJournal: _journalEntries,
      );

      if (!mounted) return;
      setState(() {
        _devices = result.devices;
        _journalEntries = result.journalEntries;
      });

      await _saveLocally();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('🔄 تم تحديث وجلب أحدث التغييرات ودفتر اليومية بنجاح'),
            backgroundColor: Colors.teal,
            duration: Duration(milliseconds: 900),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('⚠️ تعذر الاتصال بالسيرفر، تم استخدام الذاكرة المحلية'),
            backgroundColor: Colors.orange,
            duration: Duration(milliseconds: 900),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<void> _pushCloudData() async {
    setState(() => _isSyncing = true);
    _sendHeartbeat();
    try {
      await _cloudSyncService.pushCloudData(
        devices: _devices,
        journalEntries: _journalEntries,
      );

      if (!mounted) return;
      setState(() {
        for (final d in _devices) {
          d.isOfflinePending = false;
        }
        for (final j in _journalEntries) {
          j.isOfflinePending = false;
        }
      });
      await _saveLocally();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ تم رفع المزامنة للسحاب بنجاح'),
            backgroundColor: Colors.green,
            duration: Duration(milliseconds: 900),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ خطأ في الاتصال أثناء الرفع'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<bool> _pushDevicesOnly({
    String successMessage = '✅ تم رفع المزامنة للسحاب بنجاح',
  }) async {
    setState(() => _isSyncing = true);
    _sendHeartbeat();
    try {
      await _cloudSyncService.pushDevicesData(_devices);

      if (!mounted) return false;
      setState(() {
        for (final d in _devices) {
          d.isOfflinePending = false;
        }
      });
      await _storageService.saveDevices(_devices);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMessage),
            backgroundColor: Colors.green,
            duration: const Duration(milliseconds: 900),
          ),
        );
      }
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ تعذر الرفع للسحاب، تم الحفظ محلياً كقيد الانتظار'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<bool> _pushJournalOnly({
    String successMessage = '✅ تم رفع دفتر اليومية للسحاب بنجاح',
  }) async {
    setState(() => _isSyncing = true);
    try {
      await _cloudSyncService.pushJournalData(_journalEntries);

      if (!mounted) return false;
      setState(() {
        for (final j in _journalEntries) {
          j.isOfflinePending = false;
        }
      });
      await _saveJournalLocally();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMessage),
            backgroundColor: Colors.green,
            duration: const Duration(milliseconds: 900),
          ),
        );
      }
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ تعذر رفع دفتر اليومية للسحاب، تم الحفظ محلياً'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<void> _deleteDevicesSynced(Set<String> deletedIds) async {
    setState(() => _isSyncing = true);
    try {
      final updatedDevices = await _cloudSyncService.deleteDevicesAndSync(
        deletedIds: deletedIds,
        currentDevices: _devices,
      );
      if (!mounted) return;
      setState(() {
        _devices = updatedDevices;
      });
      await _storageService.saveDevices(_devices);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حذف التذاكر ومزامنة الحذف على جميع الأجهزة'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ تم الحذف محلياً، تعذر مزامنة الحذف مع السحاب'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<void> _deleteJournalSynced(String id) async {
    setState(() => _isSyncing = true);
    try {
      final updatedJournal = await _cloudSyncService.deleteJournalAndSync(
        deletedIds: {id},
        currentJournal: _journalEntries,
      );
      if (!mounted) return;
      setState(() {
        _journalEntries = updatedJournal;
      });
      await _saveJournalLocally();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حذف قيد اليومية ومزامنة الحذف سحابياً'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ تعذر مزامنة حذف اليومية مع السحاب'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<void> _exportDevicesToCSV() async {
    try {
      final path = await CommunicationService.exportDevicesToCsv(_devices);

      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              title: const Text('تم تجهيز ملف التصدير'),
              content:
                  Text('تم إنشاء ملف التصدير بنجاح وجاهز للاستخدام:\n\n$path'),
              actions: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('حسناً'),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ خطأ أثناء التصدير: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _deleteSelectedTickets() {
    if (_selectedTicketIds.isEmpty) return;

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد الحذف المتزامن'),
          content: Text(
            'هل أنت متأكد من حذف (${_selectedTicketIds.length}) تذكرة نهائياً ومزامنة الحذف على كافة أجهزة الموبايل؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final deletedIds = Set<String>.from(_selectedTicketIds);
                Navigator.pop(ctx);
                setState(() {
                  _devices.removeWhere((d) => deletedIds.contains(d.id));
                  _selectedTicketIds.clear();
                  _isMultiSelecting = false;
                });
                await _storageService.saveDevices(_devices);
                await _deleteDevicesSynced(deletedIds);
              },
              child: const Text('حذف نهائي ومتزامن'),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleSelectAll(List<DeviceItem> filteredList) {
    setState(() {
      if (_selectedTicketIds.length == filteredList.length) {
        _selectedTicketIds.clear();
        _isMultiSelecting = false;
      } else {
        _selectedTicketIds.clear();
        for (final d in filteredList) {
          _selectedTicketIds.add(d.id);
        }
        _isMultiSelecting = true;
      }
    });
  }

  void _sendProfessionalCustomerTicket(DeviceItem d) {
    CommunicationService.sendProfessionalCustomerTicket(
      d,
      centerName: _settings.centerName,
      fallbackReceiver: _settings.currentEmployeeDeviceName,
    );
  }

  void _sendMultipleTicketsToCenter() {
    if (_selectedTicketIds.isEmpty) return;

    final selectedItems =
        _devices.where((d) => _selectedTicketIds.contains(d.id)).toList();

    CommunicationService.sendMultipleTicketsToCenter(
      selectedItems: selectedItems,
      externalCenterPhone: _settings.externalCenterPhone,
      senderDeviceName: _settings.currentEmployeeDeviceName,
    );

    setState(() {
      _selectedTicketIds.clear();
      _isMultiSelecting = false;
    });
  }

  void _showAddDeviceModal() {
    showAddDeviceDialog(
      context: context,
      currentEmployeeDeviceName: _settings.currentEmployeeDeviceName,
      existingDevices: _devices,
      onSave: (newItem) async {
        setState(() {
          _devices.insert(0, newItem);
          LocalStorageService.sortDevices(_devices);
        });
        await _storageService.saveDevices(_devices);
        if (!mounted) return;
        CommunicationService.triggerSystemAlertSound(context);
        await _pushDevicesOnly();
      },
    );
  }

  Future<void> _showTicketDetails(DeviceItem d) async {
    await showTicketDetailsDialog(
      context: context,
      device: d,
      onDelete: () async {
        setState(() {
          _devices.removeWhere((item) => item.id == d.id);
        });
        await _storageService.saveDevices(_devices);
        await _deleteDevicesSynced({d.id});
      },
      onCall: () => CommunicationService.makePhoneCall(d.phone),
      onSendWhatsApp: () => _sendProfessionalCustomerTicket(d),
      onSave: () async {
        setState(() {});
        await _storageService.saveDevices(_devices);
        await _pushDevicesOnly();
      },
    );
  }

  String _normalizeQrDigits(String input) {
    const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
    const western = '0123456789';
    var out = input;
    for (int i = 0; i < arabicIndic.length; i++) {
      out = out.replaceAll(arabicIndic[i], western[i]);
    }
    return out;
  }

  String _extractTicketIdFromQr(String rawCode) {
    final normalized = _normalizeQrDigits(rawCode).trim();
    if (normalized.isEmpty) return '';

    if (normalized.startsWith('{')) {
      try {
        final decoded = json.decode(normalized);
        if (decoded is Map) {
          final candidate = decoded['ticket'] ?? decoded['id'];
          if (candidate != null && candidate.toString().trim().isNotEmpty) {
            return candidate.toString().trim();
          }
        }
      } catch (_) {}
    }

    final withoutHash = normalized.replaceFirst(RegExp(r'^#+'), '').trim();
    if (RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(withoutHash)) {
      return withoutHash;
    }

    final ticketTagMatch =
        RegExp(r'TICKET[:#\s-]*(\d+)', caseSensitive: false).firstMatch(normalized);
    if (ticketTagMatch != null) {
      return ticketTagMatch.group(1)!;
    }

    final digitsMatch = RegExp(r'\d+').firstMatch(normalized);
    if (digitsMatch != null) {
      return digitsMatch.group(0)!;
    }

    return withoutHash;
  }

  Future<void> _handleQrCodeScanned(String rawCode) async {
    final extracted = _extractTicketIdFromQr(rawCode);
    final match = _devices.where(
      (element) =>
          element.id.trim().toLowerCase() == extracted.toLowerCase() ||
          element.id.trim().toLowerCase() == rawCode.trim().toLowerCase(),
    );

    if (match.isNotEmpty) {
      await _showTicketDetails(match.first);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'لم يتم العثور على تذكرة برقم ${extracted.isEmpty ? rawCode : extracted}',
          ),
          backgroundColor: Colors.orange.shade800,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredDevices = _devices.where((d) {
      final matchFilter =
          _selectedFilter == 'الكل' || d.status == _selectedFilter;
      final matchSearch = d.clientName.contains(_searchQuery) ||
          d.phone.contains(_searchQuery) ||
          d.id.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          d.deviceType.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          d.location.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchFilter && matchSearch;
    }).toList();

    final toolbar = GlobalCloudToolbar(
      isSyncing: _isSyncing,
      onPull: _pullCloudData,
      onPush: _pushCloudData,
      onRefresh: _pullCloudData,
      onExportCsv: _exportDevicesToCSV,
    );

    final pages = [
      Column(
        children: [
          toolbar,
          Expanded(
            child: DevicesTabView(
              filteredDevices: filteredDevices,
              selectedFilter: _selectedFilter,
              selectedTicketIds: _selectedTicketIds,
              isMultiSelecting: _isMultiSelecting,
              onSearchChanged: (v) => setState(() => _searchQuery = v),
              onFilterChanged: (filter) =>
                  setState(() => _selectedFilter = filter),
              onAddDevice: _showAddDeviceModal,
              onToggleSelectAll: () => _toggleSelectAll(filteredDevices),
              onDeleteSelected: _deleteSelectedTickets,
              onSendSelectedToCenter: _sendMultipleTicketsToCenter,
              onOpenTicketDetails: _showTicketDetails,
              onToggleTicketSelection: (id) {
                setState(() {
                  if (_selectedTicketIds.contains(id)) {
                    _selectedTicketIds.remove(id);
                    if (_selectedTicketIds.isEmpty) {
                      _isMultiSelecting = false;
                    }
                  } else {
                    _selectedTicketIds.add(id);
                  }
                });
              },
              onStartMultiSelect: (id) {
                setState(() {
                  _isMultiSelecting = true;
                  _selectedTicketIds.add(id);
                });
              },
              onCallClient: (d) => CommunicationService.makePhoneCall(d.phone),
              onSendWhatsAppTicket: _sendProfessionalCustomerTicket,
            ),
          ),
        ],
      ),
      Column(
        children: [
          toolbar,
          Expanded(
            child: LiveQRScannerView(
              isActive: _selectedNavIndex == 1,
              onScan: _handleQrCodeScanned,
            ),
          ),
        ],
      ),
      Column(
        children: [
          toolbar,
          Expanded(
            child: JournalView(
              journalEntries: _journalEntries,
              currentEmployeeDeviceName: _settings.currentEmployeeDeviceName,
              onAdd: (item) async {
                setState(() {
                  _journalEntries.insert(0, item);
                });
                await _saveJournalLocally();
                await _pushJournalOnly();
              },
              onUpdate: (updatedItem) async {
                setState(() {
                  final index = _journalEntries
                      .indexWhere((e) => e.id == updatedItem.id);
                  if (index != -1) {
                    _journalEntries[index] = updatedItem;
                  }
                });
                await _saveJournalLocally();
                await _pushJournalOnly();
              },
              onDelete: (id) async {
                setState(() {
                  _journalEntries.removeWhere((e) => e.id == id);
                });
                await _saveJournalLocally();
                await _deleteJournalSynced(id);
              },
            ),
          ),
        ],
      ),
      Column(
        children: [
          toolbar,
          Expanded(
            child: InternalChatView(
              currentSenderName: _settings.currentEmployeeDeviceName,
              messages: _messages,
              devices: _devices,
              onSend: (m) {
                setState(() {
                  _messages.add(m);
                });
                if (m.isUrgentAlert) {
                  CommunicationService.triggerSystemAlertSound(context);
                }
              },
            ),
          ),
        ],
      ),
      Column(
        children: [
          toolbar,
          Expanded(child: ReportsDailyView(devices: _devices)),
        ],
      ),
      Column(
        children: [
          toolbar,
          Expanded(
            child: SettingsView(
              phone: _settings.centerPhone,
              extPhone: _settings.externalCenterPhone,
              name: _settings.centerName,
              deviceName: _settings.currentEmployeeDeviceName,
              heartbeatDeviceName: _settings.deviceName,
              onSave: (p, extP, n, dName, hbName) {
                setState(() {
                  _settings = AppSettings(
                    centerPhone: p,
                    externalCenterPhone: extP,
                    centerName: n,
                    currentEmployeeDeviceName: dName,
                    deviceName: hbName,
                  );
                });
                _saveSettingsToPrefs(p, extP, n, dName, hbName);
                _sendHeartbeat();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('تم حفظ الإعدادات وأرقام الواتساب بنجاح'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_selectedNavIndex != 0) {
          setState(() {
            _selectedNavIndex = 0;
          });
        } else {
          final now = DateTime.now();
          if (_lastPressedAt == null ||
              now.difference(_lastPressedAt!) > const Duration(seconds: 2)) {
            _lastPressedAt = now;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('اضغط مرة أخرى للخروج من التطبيق'),
                duration: Duration(seconds: 2),
              ),
            );
          } else {
            SystemNavigator.pop();
          }
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          backgroundColor: kPrimaryColor,
          elevation: 0,
          title: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _settings.centerName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Text(
                      'المنظومة الاحترافية لإدارة الصيانة والشبكات',
                      style: TextStyle(color: Colors.white70, fontSize: 10),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.volume_up, color: Colors.amberAccent),
                tooltip: 'اختبار النغمة والتنبيه الصوتي',
                onPressed: () =>
                    CommunicationService.triggerSystemAlertSound(context),
              ),
            ],
          ),
        ),
        body: pages[_selectedNavIndex],
        floatingActionButton: _selectedNavIndex != 3
            ? FloatingActionButton.extended(
                backgroundColor: kPrimaryColor,
                foregroundColor: Colors.white,
                onPressed: () {
                  setState(() {
                    _selectedNavIndex = 3;
                    _unreadChatCount = 0;
                  });
                },
                icon: Badge(
                  isLabelVisible: _unreadChatCount > 0,
                  label: Text('$_unreadChatCount'),
                  child: const Icon(Icons.chat),
                ),
                label: const Text('الدردشة'),
              )
            : null,
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedNavIndex,
          onTap: (index) {
            setState(() {
              _selectedNavIndex = index;
              if (index == 3) _unreadChatCount = 0;
            });
          },
          type: BottomNavigationBarType.fixed,
          selectedItemColor: kPrimaryColor,
          unselectedItemColor: Colors.grey,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.devices), label: 'الأجهزة'),
            BottomNavigationBarItem(
              icon: Icon(Icons.qr_code_scanner),
              label: 'مسح QR',
            ),
            BottomNavigationBarItem(icon: Icon(Icons.book), label: 'اليومية'),
            BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'الشات'),
            BottomNavigationBarItem(
              icon: Icon(Icons.analytics),
              label: 'التقارير',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings),
              label: 'الإعدادات',
            ),
          ],
        ),
      ),
    );
  }
}
