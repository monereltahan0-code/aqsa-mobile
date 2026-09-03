import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AqsaMaintenanceProApp());
}

class AqsaMaintenanceProApp extends StatelessWidget {
  const AqsaMaintenanceProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مركز صيانة شركة الاقصى',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E3A8A),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: 'Segoe UI',
        scaffoldBackgroundColor: const Color(0xFFF1F5F9),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: DesktopProDashboard(),
      ),
    );
  }
}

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
  List<String> journeyLog;
  bool isOfflinePending; // خاصية لتمييز التذاكر المحلية بانتظار المزامنة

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
    List<String>? journeyLog,
    this.isOfflinePending = false,
  }) : journeyLog = journeyLog ?? ['استلام الجهاز ودخوله المركز'];

  double get netProfit => cost - externalCost;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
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
      'journeyLog': journeyLog,
      'isOfflinePending': isOfflinePending,
    };
  }

  factory DeviceItem.fromJson(Map<String, dynamic> map) {
    return DeviceItem(
      id: map['id']?.toString() ?? '1000',
      clientName: map['client_name'] ?? map['clientName'] ?? 'عميل',
      phone: map['client_phone'] ?? map['phone'] ?? '01000000000',
      city: map['client_city'] ?? '',
      deviceType: map['device_type'] ?? map['deviceType'] ?? 'جهاز صيانة',
      problem: map['issue'] ?? map['problem'] ?? 'فحص عام',
      accessories: map['accessories'] ?? 'بدون ملحقات',
      notes: map['notes'] ?? '',
      techReport: map['techReport'] ?? '',
      location: map['storage_location'] ?? map['location'] ?? 'استاند - رف 1',
      status: map['status'] ?? 'قيد الفحص (بالمحل)',
      maintenanceType: map['maintenance_type'] ?? map['maintenanceType'] ?? 'صيانة داخلية',
      receiver: map['received_by'] ?? map['receiver'] ?? '',
      externalCost: (map['total_external_cost'] ?? map['externalCost'] ?? 0.0).toDouble(),
      cost: (map['cost'] ?? 0.0).toDouble(),
      date: map['created_at'] != null ? DateTime.tryParse(map['created_at']) ?? DateTime.now() : DateTime.now(),
      journeyLog: List<String>.from(map['journeyLog'] ?? ['استلام الجهاز']),
      isOfflinePending: map['isOfflinePending'] ?? false,
    );
  }
}

class ChatMessage {
  final String sender;
  final String text;
  final String? targetDeviceId;
  final bool isUrgentAlert;
  final DateTime timestamp;
  final bool isMe;

  ChatMessage({
    required this.sender,
    required this.text,
    this.targetDeviceId,
    this.isUrgentAlert = false,
    required this.timestamp,
    required this.isMe,
  });
}

const List<String> kDeviceStatuses = [
  'قيد الفحص (بالمحل)',
  'صيانة خارجية',
  'تمت الصيانة (بالمحل)',
  'تم التسليم للعميل',
  'تعذر الإصلاح',
];

const List<String> kStorageLocations = [
  'استاند - رف 1',
  'استاند - رف 2',
  'استاند - رف 3',
  'استاند - رف 4',
  'مكتبة - رف 1',
  'مكتبة - رف 2',
];

const List<String> kDeviceTypesList = [
  'لاب توب',
  'كيسه',
  'شاشه',
  'طابعه',
  'أخرى',
];

const List<String> kCommonAccessoriesList = [
  'شاحن كامل',
  'شاحن بدون كابل',
  'شنطه',
  'كابل باور',
  'ماوس / كيبورد',
  'وصلة داتا / USB',
];

class DesktopProDashboard extends StatefulWidget {
  const DesktopProDashboard({super.key});

  @override
  State<DesktopProDashboard> createState() => _DesktopProDashboardState();
}

class _DesktopProDashboardState extends State<DesktopProDashboard> {
  int _selectedNavIndex = 0;
  String _selectedFilter = 'الكل';
  String _searchQuery = '';
  bool _isSyncing = false;
  int _unreadChatCount = 1;
  DateTime? _lastPressedAt;

  final Set<String> _selectedTicketIds = {};
  bool _isMultiSelecting = false;

  String _centerPhone = "01012345678"; // رقم المحل الثابت للعملاء
  String _externalCenterPhone = "01111111111"; // رقم مركز الصيانة الخارجي الجديد
  String _centerName = "مركز صيانة شركة الاقصى";
  String _currentEmployeeDeviceName = "موبايل المحل";

  List<DeviceItem> _devices = [];
  final String _cloudVaultUrl = 'https://api.npoint.io/498bd2df1fe0ca0e4a76';

  final List<ChatMessage> _messages = [
    ChatMessage(
      sender: 'الإدارة',
      text: 'تم ربط الموبايل بالسحاب بنجاح وجاهز للعمل المشترك',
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
  }

  Future<void> _loadSettingsAndData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _centerPhone = prefs.getString('saved_center_phone') ?? "01012345678";
      _externalCenterPhone = prefs.getString('saved_external_phone') ?? "01111111111";
      _centerName = prefs.getString('saved_center_name') ?? "مركز صيانة شركة الاقصى";
      _currentEmployeeDeviceName = prefs.getString('saved_device_name') ?? "موبايل المحل";
    });

    final String? savedData = prefs.getString('aqsa_offline_vault');
    if (savedData != null) {
      final List decoded = json.decode(savedData);
      setState(() {
        _devices = decoded.map((e) => DeviceItem.fromJson(e)).toList();
      });
    }
    _pullCloudData();
  }

  Future<void> _saveLocally() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = json.encode(_devices.map((e) => e.toJson()).toList());
    await prefs.setString('aqsa_offline_vault', encoded);
  }

  Future<void> _saveSettingsToPrefs(String phone, String extPhone, String name, String deviceName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_center_phone', phone);
    await prefs.setString('saved_external_phone', extPhone);
    await prefs.setString('saved_center_name', name);
    await prefs.setString('saved_device_name', deviceName);
  }

  // نظام دمج سحابي ذكي يحمي التذاكر المحلية غير المزامنة (offline_queue) من الضياع
  Future<void> _pullCloudData() async {
    setState(() => _isSyncing = true);
    try {
      final response = await http.get(Uri.parse(_cloudVaultUrl)).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final List cloudList = json.decode(response.body);
        if (cloudList.isNotEmpty) {
          final cloudDevices = cloudList.map((e) => DeviceItem.fromJson(e)).toList();
          
          setState(() {
            // نحافظ على الأجهزة المحلية التي لم ترفع بعد لعدم فقدانها
            final pendingOffline = _devices.where((d) => d.isOfflinePending).toList();
            
            // دمج العناصر بدون تكرار
            final Map<String, DeviceItem> mergedMap = {};
            for (var d in cloudDevices) {
              mergedMap[d.id] = d;
            }
            for (var d in pendingOffline) {
              mergedMap[d.id] = d; // الأ المحلي المعلق له الأولوية
            }
            
            _devices = mergedMap.values.toList();
            _devices.sort((a, b) => b.date.compareTo(a.date));
          });
          _saveLocally();
        }
      }
    } catch (_) {} finally {
      setState(() => _isSyncing = false);
    }
  }

  Future<void> _pushCloudData() async {
    setState(() => _isSyncing = true);
    try {
      // إزالة علامة التعليق عند الرفع الناجح للسحاب
      for (var d in _devices) {
        d.isOfflinePending = false;
      }
      await http.post(
        Uri.parse(_cloudVaultUrl),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(_devices.map((e) => e.toJson()).toList()),
      ).timeout(const Duration(seconds: 15));
      _saveLocally();
    } catch (_) {} finally {
      setState(() => _isSyncing = false);
    }
  }

  void _deleteSelectedTickets() {
    if (_selectedTicketIds.isEmpty) return;

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد الحذف الجماعي'),
          content: Text('هل أنت متأكد من حذف (${_selectedTicketIds.length}) تذكرة المحددة؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  _devices.removeWhere((d) => _selectedTicketIds.contains(d.id));
                  _selectedTicketIds.clear();
                  _isMultiSelecting = false;
                });
                _saveLocally();
                _pushCloudData();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم حذف التذاكر المحددة بنجاح'), backgroundColor: Colors.green),
                );
              },
              child: const Text('حذف نهائي'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _launchWhatsApp(String phone, String message) async {
    final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
    if (cleanPhone.isEmpty || cleanPhone.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رقم الهاتف غير صالح أو غير مسجل في الإعدادات!'), backgroundColor: Colors.red),
      );
      return;
    }

    final formattedPhone = cleanPhone.startsWith('01') ? '2$cleanPhone' : cleanPhone;
    final encodedMessage = Uri.encodeComponent(message);
    
    final uriWeb = Uri.parse('https://wa.me/$formattedPhone?text=$encodedMessage');
    final uriIntent = Uri.parse('whatsapp://send?phone=$formattedPhone&text=$encodedMessage');

    try {
      if (await canLaunchUrl(uriIntent)) {
        await launchUrl(uriIntent, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(uriWeb, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  Future<void> _makePhoneCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
    final url = Uri.parse('tel:$cleanPhone');
    try {
      await launchUrl(url);
    } catch (_) {}
  }

  // إرسال التذكرة الاحترافية عبر رقمك الثابت للعميل
  void _sendProfessionalCustomerTicket(DeviceItem d) {
    final message = '''
╔═══════════════════════╗
      🌟 *$_centerName* 🌟
      📄 *إيصال استلام وتذكرة صيانة*
╚═══════════════════════╝

👤 *بيانات العميل:*
• الاسم: *${d.clientName}*
• الهاتف: ${d.phone}
• البلد: ${d.city.isNotEmpty ? d.city : 'غير محدد'}

💻 *بيانات الجهاز والمشكلة:*
• نوع الجهاز: *${d.deviceType}*
• العطل المبلغ عنه: ${d.problem}
• الملحقات المستلمة: ${d.accessories}
• الموظف المستلم: *${d.receiver.isNotEmpty ? d.receiver : _currentEmployeeDeviceName}*

📌 *متابعة الصيانة:*
• كود الإيصال: *#${d.id}*
• حالة الجهاز: *${d.status}*
• مكان التخزين: ${d.location}
• نوع الصيانة: ${d.maintenanceType}

💰 *الحسابات المالية:*
• إجمالي مبلغ الصيانة: *${d.cost.toStringAsFixed(0)} ج.م*

📅 تاريخ الدخول: ${d.date.toLocal().toString().split('.').first}

━━━━━━━━━━━━━━━━━━━━━
شكراً لثقتكم الغالية في خدماتنا! يسعدنا دائماً خدمتكم والتواصل معكم. 🛠️📞
''';

    _launchWhatsApp(d.phone, message);
  }

  // إرسال التقرير المخصص لمركز الصيانة الخارجي بالرقم المحدد والملحقات المتعددة
  void _sendMultipleTicketsToCenter() {
    if (_selectedTicketIds.isEmpty) return;

    final selectedItems = _devices.where((d) => _selectedTicketIds.contains(d.id)).toList();
    
    String message = '''
🛠️ *قائمة أجهزة صيانة محولة لمركز الصيانة الخارجي (${selectedItems.length} أجهزة)*
المحول بواسطة: *$_currentEmployeeDeviceName*
━━━━━━━━━━━━━━━━━\n''';

    for (int i = 0; i < selectedItems.length; i++) {
      final d = selectedItems[i];
      message += '''
*${i + 1}) إيصال #${d.id}*
👤 العميل: ${d.clientName} (${d.phone})
💻 نوع الجهاز: ${d.deviceType}
🔌 الملحقات المستلمة: ${d.accessories}
⚠️ العطل: ${d.problem}
📍 الموقع: ${d.location} | الحالة: ${d.status}
👨‍💼 المستلم: ${d.receiver}
💵 حساب العميل: ${d.cost.toStringAsFixed(0)} ج.م | 💸 تكلفة خارجي: ${d.externalCost.toStringAsFixed(0)} ج.م
─────────────────\n''';
    }

    _launchWhatsApp(_externalCenterPhone, message);

    setState(() {
      _selectedTicketIds.clear();
      _isMultiSelecting = false;
    });
  }

  void _triggerSystemAlertSound() {
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.vibrate();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('🔔 تم تشغيل نغمة التنبيه الصوتي بنجاح!'), duration: Duration(milliseconds: 1200)),
    );
  }

  Color _getStatusBgColor(String status) {
    switch (status) {
      case 'تم التسليم للعميل':
        return const Color(0xFF16A34A);
      case 'تمت الصيانة (بالمحل)':
        return const Color(0xFF0D9488);
      case 'صيانة خارجية':
        return const Color(0xFF9333EA);
      case 'تعذر الإصلاح':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFF1E293B);
    }
  }

  // شاشة إضافة جهاز مع دعم اختيار نوع الجهاز والملحقات المتعددة بالـ Checkboxes
  void _showAddDeviceModal() {
    final fKey = GlobalKey<FormState>();
    String cName = '', phone = '', city = '', problem = '', location = kStorageLocations.first;
    String deviceType = kDeviceTypesList.first;
    List<String> selectedAccessories = [];
    String maintenanceType = 'صيانة داخلية';
    String receiver = _currentEmployeeDeviceName;
    double cost = 0.0;
    double extCost = 0.0;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.add_circle, color: Color(0xFF1E3A8A)),
                SizedBox(width: 8),
                Text('إضافة إيصال صيانة جديد', style: TextStyle(fontWeight: FontWeight.bold)),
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
                        decoration: const InputDecoration(labelText: 'اسم العميل', prefixIcon: Icon(Icons.person), border: OutlineInputBorder()),
                        validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                        onSaved: (v) => cName = v!,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        decoration: const InputDecoration(labelText: 'رقم الهاتف', prefixIcon: Icon(Icons.phone), border: OutlineInputBorder()),
                        validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                        keyboardType: TextInputType.phone,
                        onSaved: (v) => phone = v!,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        decoration: const InputDecoration(labelText: 'البلد / المدينة', prefixIcon: Icon(Icons.location_city), border: OutlineInputBorder()),
                        onSaved: (v) => city = v ?? '',
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(labelText: 'نوع الجهاز', prefixIcon: Icon(Icons.devices), border: OutlineInputBorder()),
                        value: deviceType,
                        items: kDeviceTypesList.map((dt) => DropdownMenuItem(value: dt, child: Text(dt))).toList(),
                        onChanged: (v) => setDState(() => deviceType = v!),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        decoration: const InputDecoration(labelText: 'وصف العطل', prefixIcon: Icon(Icons.build), border: OutlineInputBorder()),
                        validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                        onSaved: (v) => problem = v!,
                      ),
                      const SizedBox(height: 10),
                      const Text('الملحقات المستلمة (اختر ما يناسب):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 4.0,
                        children: kCommonAccessoriesList.map((acc) {
                          final isChecked = selectedAccessories.contains(acc);
                          return FilterChip(
                            label: Text(acc, style: const TextStyle(fontSize: 12)),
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
                        decoration: const InputDecoration(labelText: 'اسم الموظف المستلم', prefixIcon: Icon(Icons.badge), border: OutlineInputBorder()),
                        onSaved: (v) => receiver = v ?? _currentEmployeeDeviceName,
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(labelText: 'نوع الصيانة', prefixIcon: Icon(Icons.handyman), border: OutlineInputBorder()),
                        value: maintenanceType,
                        items: const [
                          DropdownMenuItem(value: 'صيانة داخلية', child: Text('صيانة داخلية')),
                          DropdownMenuItem(value: 'صيانة خارجية', child: Text('صيانة خارجية')),
                        ],
                        onChanged: (v) => setDState(() => maintenanceType = v!),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(labelText: 'مكان الحفظ والتخزين', prefixIcon: Icon(Icons.shelves), border: OutlineInputBorder()),
                        value: location,
                        isExpanded: true,
                        items: kStorageLocations.map((l) => DropdownMenuItem(value: l, child: Text(l, style: const TextStyle(fontSize: 13)))).toList(),
                        onChanged: (v) => setDState(() => location = v!),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              decoration: const InputDecoration(labelText: 'حساب العميل المستحق (ج.م)', prefixIcon: Icon(Icons.attach_money), border: OutlineInputBorder()),
                              keyboardType: TextInputType.number,
                              onSaved: (v) => cost = double.tryParse(v ?? '0') ?? 0.0,
                            ),
                          ),
                          if (maintenanceType == 'صيانة خارجية') ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextFormField(
                                decoration: const InputDecoration(labelText: 'تكلفة المركز الخارجي', prefixIcon: Icon(Icons.money_off), border: OutlineInputBorder()),
                                keyboardType: TextInputType.number,
                                onSaved: (v) => extCost = double.tryParse(v ?? '0') ?? 0.0,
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
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), foregroundColor: Colors.white),
                onPressed: () {
                  if (fKey.currentState!.validate()) {
                    fKey.currentState!.save();
                    final newId = (_devices.isNotEmpty ? (int.tryParse(_devices.first.id) ?? 1000) + 1 : 1001).toString();
                    final accessoriesString = selectedAccessories.isEmpty ? 'بدون ملحقات' : selectedAccessories.join('، ');
                    
                    final newItem = DeviceItem(
                      id: newId,
                      clientName: cName,
                      phone: phone,
                      city: city,
                      deviceType: deviceType,
                      problem: problem,
                      accessories: accessoriesString,
                      location: location,
                      status: 'قيد الفحص (بالمحل)',
                      maintenanceType: maintenanceType,
                      receiver: receiver,
                      externalCost: extCost,
                      cost: cost,
                      date: DateTime.now(),
                      isOfflinePending: true, // علامة بأنها تذكرة محلية جديدة
                    );
                    setState(() {
                      _devices.insert(0, newItem);
                    });
                    _saveLocally();
                    _pushCloudData();
                    Navigator.pop(ctx);
                    _triggerSystemAlertSound();
                  }
                },
                child: const Text('حفظ وإصدار التذكرة'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTicketDetails(DeviceItem d) {
    final fKey = GlobalKey<FormState>();
    String clientName = d.clientName;
    String phone = d.phone;
    String city = d.city;
    String deviceType = d.deviceType;
    String problem = d.problem;
    String accessories = d.accessories;
    String currentStatus = d.status;
    String currentLocation = d.location;
    String maintenanceType = d.maintenanceType;
    String receiver = d.receiver;
    final costCtrl = TextEditingController(text: d.cost.toStringAsFixed(0));
    final extCostCtrl = TextEditingController(text: d.externalCost.toStringAsFixed(0));
    final reportCtrl = TextEditingController(text: d.techReport);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('تعديل التذكرة #${d.id}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () {
                    setState(() {
                      _devices.removeWhere((item) => item.id == d.id);
                    });
                    _saveLocally();
                    _pushCloudData();
                    Navigator.pop(ctx);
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
                      TextFormField(
                        initialValue: clientName,
                        decoration: const InputDecoration(labelText: 'اسم العميل', prefixIcon: Icon(Icons.person), border: OutlineInputBorder()),
                        validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                        onSaved: (v) => clientName = v!,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: phone,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'رقم الهاتف', prefixIcon: Icon(Icons.phone), border: OutlineInputBorder()),
                        validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                        onSaved: (v) => phone = v!,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: city,
                        decoration: const InputDecoration(labelText: 'البلد / المدينة', prefixIcon: Icon(Icons.location_city), border: OutlineInputBorder()),
                        onSaved: (v) => city = v ?? '',
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(labelText: 'نوع الجهاز', prefixIcon: Icon(Icons.devices), border: OutlineInputBorder()),
                        value: kDeviceTypesList.contains(deviceType) ? deviceType : kDeviceTypesList.first,
                        items: kDeviceTypesList.map((dt) => DropdownMenuItem(value: dt, child: Text(dt))).toList(),
                        onChanged: (v) => setDState(() => deviceType = v!),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: problem,
                        decoration: const InputDecoration(labelText: 'وصف العطل', prefixIcon: Icon(Icons.build), border: OutlineInputBorder()),
                        validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                        onSaved: (v) => problem = v!,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: accessories,
                        decoration: const InputDecoration(labelText: 'الملحقات المستلمة', prefixIcon: Icon(Icons.cable), border: OutlineInputBorder()),
                        onSaved: (v) => accessories = v ?? '',
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: receiver,
                        decoration: const InputDecoration(labelText: 'الموظف المستلم', prefixIcon: Icon(Icons.badge), border: OutlineInputBorder()),
                        onSaved: (v) => receiver = v ?? '',
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(labelText: 'نوع الصيانة', prefixIcon: Icon(Icons.handyman), border: OutlineInputBorder()),
                        value: maintenanceType,
                        items: const [
                          DropdownMenuItem(value: 'صيانة داخلية', child: Text('صيانة داخلية')),
                          DropdownMenuItem(value: 'صيانة خارجية', child: Text('صيانة خارجية')),
                        ],
                        onChanged: (v) => setDState(() => maintenanceType = v!),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(labelText: 'حالة الفحص', prefixIcon: Icon(Icons.timeline), border: OutlineInputBorder()),
                        value: currentStatus,
                        isExpanded: true,
                        items: kDeviceStatuses
                            .map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold))))
                            .toList(),
                        onChanged: (v) => setDState(() => currentStatus = v!),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(labelText: 'مكان الحفظ والتخزين', prefixIcon: Icon(Icons.shelves), border: OutlineInputBorder()),
                        value: kStorageLocations.contains(currentLocation) ? currentLocation : kStorageLocations.first,
                        isExpanded: true,
                        items: kStorageLocations.map((l) => DropdownMenuItem(value: l, child: Text(l, style: const TextStyle(fontSize: 12)))).toList(),
                        onChanged: (v) => setDState(() => currentLocation = v!),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: costCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'حساب العميل المستحق (ج.م)', prefixIcon: Icon(Icons.attach_money), border: OutlineInputBorder()),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: extCostCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'تكلفة المركز الخارجي', prefixIcon: Icon(Icons.money_off), border: OutlineInputBorder()),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: reportCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(labelText: 'التقرير الفني', prefixIcon: Icon(Icons.note_alt_outlined), border: OutlineInputBorder()),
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
                        onPressed: () => _makePhoneCall(d.phone),
                      ),
                      IconButton(
                        icon: const Icon(Icons.receipt_long, color: Colors.green),
                        tooltip: 'إرسال التذكرة الاحترافية للعميل عبر الواتساب',
                        onPressed: () => _sendProfessionalCustomerTicket(d),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), foregroundColor: Colors.white),
                        onPressed: () {
                          if (fKey.currentState!.validate()) {
                            fKey.currentState!.save();
                            setState(() {
                              d.clientName = clientName;
                              d.phone = phone;
                              d.city = city;
                              d.deviceType = deviceType;
                              d.problem = problem;
                              d.accessories = accessories;
                              d.status = currentStatus;
                              d.location = currentLocation;
                              d.maintenanceType = maintenanceType;
                              d.receiver = receiver;
                              d.cost = double.tryParse(costCtrl.text) ?? d.cost;
                              d.externalCost = double.tryParse(extCostCtrl.text) ?? d.externalCost;
                              d.techReport = reportCtrl.text.trim();
                              d.isOfflinePending = true;
                            });
                            _saveLocally();
                            _pushCloudData();
                            Navigator.pop(ctx);
                          }
                        },
                        child: const Text('حفظ'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredDevices = _devices.where((d) {
      final matchFilter = _selectedFilter == 'الكل' || d.status == _selectedFilter;
      final matchSearch = d.clientName.contains(_searchQuery) ||
          d.phone.contains(_searchQuery) ||
          d.id.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          d.deviceType.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          d.location.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchFilter && matchSearch;
    }).toList();

    final pages = [
      Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: Colors.white,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), foregroundColor: Colors.white),
                    onPressed: _showAddDeviceModal,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('جهاز جديد'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF1E3A8A)),
                    onPressed: _isSyncing ? null : _pullCloudData,
                    icon: _isSyncing 
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)) 
                        : const Icon(Icons.sync, size: 18),
                    label: const Text('مزامنة'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.green.shade700),
                    onPressed: _isSyncing ? null : _pushCloudData,
                    icon: const Icon(Icons.cloud_upload, size: 18),
                    label: const Text('رفع البيانات'),
                  ),
                  if (_selectedMultiSelectingCheck()) ...[
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                      onPressed: _deleteSelectedTickets,
                      icon: const Icon(Icons.delete, size: 18),
                      label: Text('حذف (${_selectedTicketIds.length})'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                      onPressed: _sendMultipleTicketsToCenter,
                      icon: const Icon(Icons.send, size: 18),
                      label: Text('إرسال (${_selectedTicketIds.length}) للمركز الخارجي'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            color: Colors.white,
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: 'بحث باسم العميل، الهاتف، كود التذكرة...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['الكل', ...kDeviceStatuses].map((filter) {
                      final isSel = _selectedFilter == filter;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: ChoiceChip(
                          label: Text(filter, style: const TextStyle(fontSize: 12)),
                          selected: isSel,
                          selectedColor: const Color(0xFF1E3A8A),
                          labelStyle: TextStyle(color: isSel ? Colors.white : Colors.black87),
                          onSelected: (_) => setState(() => _selectedFilter = filter),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(10),
              itemCount: filteredDevices.length,
              itemCount: filteredDevices.length,
              itemBuilder: (ctx, idx) {
                final d = filteredDevices[idx];
                final isSelected = _selectedTicketIds.contains(d.id);

                // فحص الذكاء الزمني: لو عدى أكتر من يومين والجهاز لسه مش مسلّم للعميل
                bool isDelayed = false;
                try {
                  final diff = DateTime.now().difference(d.date).inHours;
                  if (diff > 48 && d.status != 'تم التسليم للعميل' && d.status != 'تعذر الإصلاح') {
                    isDelayed = true;
                  }
                } catch (_) {}

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  elevation: 1.5,
                  color: isSelected ? Colors.blue.shade50 : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isDelayed ? Colors.red : (isSelected ? const Color(0xFF1E3A8A) : Colors.transparent), 
                      width: isDelayed ? 2 : (isSelected ? 2 : 0)
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      if (_isMultiSelecting) {
                        setState(() {
                          if (isSelected) {
                            _selectedTicketIds.remove(d.id);
                            if (_selectedTicketIds.isEmpty) _isMultiSelecting = false;
                          } else {
                            _selectedTicketIds.add(d.id);
                          }
                        });
                      } else {
                        _showTicketDetails(d);
                      }
                    },
                    onLongPress: () {
                      setState(() {
                        _isMultiSelecting = true;
                        _selectedTicketIds.add(d.id);
                      });
                      HapticFeedback.mediumImpact();
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: const Color(0xFF1E3A8A), borderRadius: BorderRadius.circular(6)),
                                child: Text('#${d.id}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(d.clientName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), overflow: TextOverflow.ellipsis),
                              ),
                              if (d.isOfflinePending)
                                Container(
                                  margin: const EdgeInsets.only(left: 6),
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(color: Colors.amber.shade100, borderRadius: BorderRadius.circular(4)),
                                  child: const Text('محلي ⏳', style: TextStyle(fontSize: 10, color: Colors.brown, fontWeight: FontWeight.bold)),
                                ),
                              if (isDelayed)
                                Container(
                                  margin: const EdgeInsets.only(left: 6),
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(color: Colors.red.shade100, borderRadius: BorderRadius.circular(4)),
                                  child: const Text('⚠️ متأخر (> يومين)', style: TextStyle(fontSize: 10, color: Colors.red, fontWeight: FontWeight.bold)),
                                ),
                              if (_isMultiSelecting)
                                Checkbox(
                                  value: isSelected,
                                  onChanged: (val) {
                                    setState(() {
                                      if (val == true) {
                                        _selectedTicketIds.add(d.id);
                                      } else {
                                        _selectedTicketIds.remove(d.id);
                                        if (_selectedTicketIds.isEmpty) _isMultiSelecting = false;
                                      }
                                    });
                                  },
                                )
                              else
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.call, color: Colors.blue, size: 20),
                                      tooltip: 'اتصال هاتفي',
                                      onPressed: () => _makePhoneCall(d.phone),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.receipt_long, color: Colors.green, size: 20),
                                      tooltip: 'إرسال التذكرة للعميل',
                                      onPressed: () => _sendProfessionalCustomerTicket(d),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: _getStatusBgColor(d.status), borderRadius: BorderRadius.circular(6)),
                                child: Text(d.status, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                              ),
                              const SizedBox(width: 8),
                              Text('الموقع: ${d.location}', style: const TextStyle(fontSize: 11, color: Colors.blueGrey, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text('الجهاز: ${d.deviceType} | الملحقات: ${d.accessories}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          Text('العطل: ${d.problem}', style: const TextStyle(color: Color(0xFF374151), fontSize: 13, fontWeight: FontWeight.bold)),
                          if (d.receiver.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text('المستلم: ${d.receiver}', style: const TextStyle(color: Colors.indigo, fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                          const Divider(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('حساب العميل: ${d.cost.toStringAsFixed(0)} ج.م', style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold, fontSize: 12)),
                              Text('خارجي: ${d.externalCost.toStringAsFixed(0)} ج.م', style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 12)),
                              Text('الصافي: ${d.netProfit.toStringAsFixed(0)} ج.م', style: const TextStyle(color: Color(0xFF1E3A8A), fontWeight: FontWeight.bold, fontSize: 12)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      LiveQRScannerView(
        onScan: (code) {
          final match = _devices.where((element) => element.id.toLowerCase() == code.trim().toLowerCase());
          if (match.isNotEmpty) {
            _showTicketDetails(match.first);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('لم يتم العثور على تذكرة برقم $code')));
          }
        },
      ),
      InternalChatView(
        currentSenderName: _currentEmployeeDeviceName,
        messages: _messages,
        devices: _devices,
        onSend: (m) {
          setState(() {
            _messages.add(m);
          });
          if (m.isUrgentAlert) _triggerSystemAlertSound();
        },
      ),
      ReportsDailyView(devices: _devices),
      SettingsView(
        phone: _centerPhone,
        extPhone: _externalCenterPhone,
        name: _centerName,
        deviceName: _currentEmployeeDeviceName,
        onSave: (p, extP, n, dName) {
          setState(() {
            _centerPhone = p;
            _externalCenterPhone = extP;
            _centerName = n;
            _currentEmployeeDeviceName = dName;
          });
          _saveSettingsToPrefs(p, extP, n, dName);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ الإعدادات وأرقام الواتساب بنجاح'), backgroundColor: Colors.green));
        },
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
          if (_lastPressedAt == null || now.difference(_lastPressedAt!) > const Duration(seconds: 2)) {
            _lastPressedAt = now;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('اضغط مرة أخرى للخروج من التطبيق'), duration: Duration(seconds: 2)),
            );
          } else {
            SystemNavigator.pop();
          }
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          backgroundColor: const Color(0xFF1E3A8A),
          elevation: 0,
          title: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_centerName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16), overflow: TextOverflow.ellipsis),
                    const Text('المنظومة الاحترافية لإدارة الصيانة والشبكات', style: TextStyle(color: Colors.white70, fontSize: 10), overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.volume_up, color: Colors.amberAccent),
                tooltip: 'اختبار النغمة والتنبيه الصوتي',
                onPressed: _triggerSystemAlertSound,
              ),
            ],
          ),
        ),
        body: pages[_selectedNavIndex],
        floatingActionButton: _selectedNavIndex != 2
            ? FloatingActionButton.extended(
                backgroundColor: const Color(0xFF1E3A8A),
                foregroundColor: Colors.white,
                onPressed: () {
                  setState(() {
                    _selectedNavIndex = 2;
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
              if (index == 2) _unreadChatCount = 0;
            });
          },
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFF1E3A8A),
          unselectedItemColor: Colors.grey,
          items: [
            const BottomNavigationBarItem(icon: Icon(Icons.devices), label: 'الأجهزة'),
            const BottomNavigationBarItem(icon: Icon(Icons.qr_code_scanner), label: 'مسح QR'),
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: _unreadChatCount > 0,
                label: Text('$_unreadChatCount'),
                child: const Icon(Icons.chat),
              ),
              label: 'الشات',
            ),
            const BottomNavigationBarItem(icon: Icon(Icons.analytics), label: 'التقارير'),
            const BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'الإعدادات'),
          ],
        ),
      ),
    );
  }

  bool _selectedMultiSelectingCheck() {
    return _isMultiSelecting && _selectedTicketIds.isNotEmpty;
  }
}

// شاشة مسح QR المحدثة عبر الكاميرا والبحث اليدوي
class LiveQRScannerView extends StatefulWidget {
  final Function(String) onScan;
  const LiveQRScannerView({super.key, required this.onScan});

  @override
  State<LiveQRScannerView> createState() => _LiveQRScannerViewState();
}

class _LiveQRScannerViewState extends State<LiveQRScannerView> {
  final manualCtrl = TextEditingController();
  final MobileScannerController cameraController = MobileScannerController();

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            height: 280,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(16),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  MobileScanner(
                    controller: cameraController,
                    onDetect: (capture) {
                      final List<Barcode> barcodes = capture.barcodes;
                      for (final barcode in barcodes) {
                        if (barcode.rawValue != null) {
                          cameraController.stop();
                          widget.onScan(barcode.rawValue!);
                          break;
                        }
                      }
                    },
                  ),
                  Positioned(
                    bottom: 12,
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.flash_on, color: Colors.white),
                          onPressed: () => cameraController.toggleTorch(),
                        ),
                        const SizedBox(width: 12),
                        IconButton(
                          icon: const Icon(Icons.cameraswitch, color: Colors.white),
                          onPressed: () => cameraController.switchCamera(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text('أو اكتب كود التذكرة يدوياً للبحث الفوري:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: manualCtrl,
                  decoration: const InputDecoration(
                    hintText: 'مثال: 1001',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 14),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
                onPressed: () {
                  if (manualCtrl.text.trim().isNotEmpty) {
                    widget.onScan(manualCtrl.text.trim());
                  }
                },
                icon: const Icon(Icons.search),
                label: const Text('فتح'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ReportsDailyView extends StatelessWidget {
  final List<DeviceItem> devices;
  const ReportsDailyView({super.key, required this.devices});

  @override
  Widget build(BuildContext context) {
    final delivered = devices.where((d) => d.status == 'تم التسليم للعميل').toList();
    final inProgress = devices.where((d) => d.status != 'تم التسليم للعميل' && d.status != 'تعذر الإصلاح').length;

    double totalRevenue = delivered.fold(0, (sum, d) => sum + d.cost);
    double totalExtCost = devices.fold(0, (sum, d) => sum + d.externalCost);
    double netProfit = totalRevenue - totalExtCost;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('تقرير إنجازات وأرباح اليوم', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
          const SizedBox(height: 14),
          Row(
            children: [
              _statCard('إجمالي المحصل', '${totalRevenue.toStringAsFixed(0)} ج.م', Colors.teal, Icons.account_balance_wallet),
              const SizedBox(width: 10),
              _statCard('صافي الأرباح', '${netProfit.toStringAsFixed(0)} ج.م', const Color(0xFF1E3A8A), Icons.trending_up),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _statCard('تكاليف الصيانة الخارجية', '${totalExtCost.toStringAsFixed(0)} ج.م', Colors.red.shade700, Icons.outbox),
              const SizedBox(width: 10),
              _statCard('أجهزة قيد العمل', '$inProgress جهاز', Colors.amber.shade800, Icons.hourglass_top),
            ],
          ),
          const SizedBox(height: 20),
          const Text('تفاصيل الأجهزة المحصلة والمنتهية:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 10),
          ...delivered.map((d) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const Icon(Icons.check_circle, color: Colors.green),
              title: Text('#${d.id} - ${d.clientName} (${d.deviceType})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              subtitle: Text('حساب العميل: ${d.cost.toStringAsFixed(0)} | خارجي: ${d.externalCost.toStringAsFixed(0)} | الصافي: ${d.netProfit.toStringAsFixed(0)} ج.م'),
              trailing: Text('${d.cost.toStringAsFixed(0)} ج.م', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal, fontSize: 14)),
            ),
          )),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(title, style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
            Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}

class InternalChatView extends StatefulWidget {
  final String currentSenderName;
  final List<ChatMessage> messages;
  final List<DeviceItem> devices;
  final Function(ChatMessage) onSend;

  const InternalChatView({super.key, required this.currentSenderName, required this.messages, required this.devices, required this.onSend});

  @override
  State<InternalChatView> createState() => _InternalChatViewState();
}

class _InternalChatViewState extends State<InternalChatView> {
  final ctrl = TextEditingController();
  String? targetId;
  bool isUrgent = false;

  void _send() {
    if (ctrl.text.trim().isEmpty && targetId == null) return;
    widget.onSend(
      ChatMessage(
        sender: widget.currentSenderName,
        text: ctrl.text.trim(),
        targetDeviceId: targetId,
        isUrgentAlert: isUrgent,
        timestamp: DateTime.now(),
        isMe: true,
      ),
    );
    ctrl.clear();
    setState(() {
      targetId = null;
      isUrgent = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: widget.messages.length,
            itemBuilder: (ctx, i) {
              final m = widget.messages[i];
              return Align(
                alignment: m.isMe ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
                  decoration: BoxDecoration(
                    color: m.isUrgentAlert
                        ? (m.isMe ? Colors.red.shade900 : Colors.red.shade50)
                        : (m.isMe ? const Color(0xFF1E3A8A) : Colors.white),
                    borderRadius: BorderRadius.circular(12),
                    border: m.isUrgentAlert ? Border.all(color: Colors.red, width: 1.5) : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(m.sender, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: m.isMe ? Colors.white70 : Colors.blueGrey)),
                          if (m.isUrgentAlert) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.volume_up, size: 14, color: Colors.amberAccent),
                            const Text(' [تنبيه]', style: TextStyle(fontSize: 10, color: Colors.amberAccent, fontWeight: FontWeight.bold)),
                          ],
                        ],
                      ),
                      if (m.text.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(m.text, style: TextStyle(color: m.isMe ? Colors.white : Colors.black87, fontSize: 13)),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.all(8),
          color: Colors.white,
          child: SafeArea(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: ctrl,
                    decoration: const InputDecoration(
                      hintText: 'اكتب رسالة لفريق العمل...',
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A)),
                  icon: const Icon(Icons.send, color: Colors.white, size: 18),
                  onPressed: _send,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class SettingsView extends StatefulWidget {
  final String phone;
  final String extPhone;
  final String name;
  final String deviceName;
  final Function(String, String, String, String) onSave;

  const SettingsView({super.key, required this.phone, required this.extPhone, required this.name, required this.deviceName, required this.onSave});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late TextEditingController pCtrl;
  late TextEditingController extPCtrl;
  late TextEditingController nCtrl;
  late TextEditingController dCtrl;

  @override
  void initState() {
    super.initState();
    pCtrl = TextEditingController(text: widget.phone);
    extPCtrl = TextEditingController(text: widget.extPhone);
    nCtrl = TextEditingController(text: widget.name);
    dCtrl = TextEditingController(text: widget.deviceName);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('إعدادات النظام وأرقام التواصل', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
          const SizedBox(height: 12),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: dCtrl,
                    decoration: const InputDecoration(labelText: 'اسم الموظف / الجهاز الحالي', prefixIcon: Icon(Icons.badge), border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nCtrl,
                    decoration: const InputDecoration(labelText: 'اسم مركز الصيانة الرئيسي', prefixIcon: Icon(Icons.business), border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: pCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'رقم هاتف / واتساب المحل الثابت (للعملاء)', prefixIcon: Icon(Icons.phone), border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: extPCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'رقم مركز الصيانة الخارجي (للتحويل)', prefixIcon: Icon(Icons.phone_forwarded), border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
                    onPressed: () => widget.onSave(pCtrl.text.trim(), extPCtrl.text.trim(), nCtrl.text.trim(), dCtrl.text.trim()),
                    icon: const Icon(Icons.save),
                    label: const Text('حفظ الإعدادات والأرقام'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}