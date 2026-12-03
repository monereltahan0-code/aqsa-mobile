import 'package:flutter/material.dart';
import '../models/app_options.dart';
import '../services/connection_diagnostic_service.dart';
import '../services/update_service.dart';
import '../widgets/update_dialog.dart';

/// شاشة إعدادات النظام وأرقام الواتساب وفحص الاتصال بالخادم السحابي.
class SettingsView extends StatefulWidget {
  final String phone;
  final String extPhone;
  final String name;
  final String deviceName;
  final String heartbeatDeviceName;
  final Function(String, String, String, String, String) onSave;

  const SettingsView({
    super.key,
    required this.phone,
    required this.extPhone,
    required this.name,
    required this.deviceName,
    this.heartbeatDeviceName = 'موبايل الصيانة',
    required this.onSave,
  });

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late TextEditingController pCtrl;
  late TextEditingController extPCtrl;
  late TextEditingController nCtrl;
  late TextEditingController dCtrl;
  late TextEditingController hbCtrl;
  bool _isTestingConnection = false;
  bool _isCheckingUpdate = false;
  String _currentVersion = '...';
  final _diagnosticService = ConnectionDiagnosticService();
  final _updateService = UpdateService();

  @override
  void initState() {
    super.initState();
    pCtrl = TextEditingController(text: widget.phone);
    extPCtrl = TextEditingController(text: widget.extPhone);
    nCtrl = TextEditingController(text: widget.name);
    dCtrl = TextEditingController(text: widget.deviceName);
    hbCtrl = TextEditingController(text: widget.heartbeatDeviceName);
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    try {
      final ver = await _updateService.getCurrentAppVersion();
      if (mounted) {
        setState(() => _currentVersion = ver);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _currentVersion = '1.0.0');
      }
    }
  }

  Future<void> _checkForUpdatesManually() async {
    setState(() => _isCheckingUpdate = true);
    try {
      final result = await _updateService.checkForUpdates();
      if (!mounted) return;
      setState(() => _isCheckingUpdate = false);

      if (result.hasUpdate) {
        await showAppUpdateDialog(
          context: context,
          checkResult: result,
          updateService: _updateService,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('التطبيق محدّث لأحدث إصدار'),
            backgroundColor: Colors.teal,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isCheckingUpdate = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ تعذر التحقق من التحديثات، تأكد من الاتصال بالإنترنت'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  @override
  void didUpdateWidget(covariant SettingsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.phone != widget.phone) pCtrl.text = widget.phone;
    if (oldWidget.extPhone != widget.extPhone) extPCtrl.text = widget.extPhone;
    if (oldWidget.name != widget.name) nCtrl.text = widget.name;
    if (oldWidget.deviceName != widget.deviceName) {
      dCtrl.text = widget.deviceName;
    }
    if (oldWidget.heartbeatDeviceName != widget.heartbeatDeviceName) {
      hbCtrl.text = widget.heartbeatDeviceName;
    }
  }

  @override
  void dispose() {
    pCtrl.dispose();
    extPCtrl.dispose();
    nCtrl.dispose();
    dCtrl.dispose();
    hbCtrl.dispose();
    super.dispose();
  }

  Future<void> _runConnectionDiagnostic() async {
    setState(() => _isTestingConnection = true);
    final result = await _diagnosticService.runDiagnostic();
    if (!mounted) return;
    setState(() => _isTestingConnection = false);

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                result.allPassed ? Icons.cloud_done : Icons.cloud_off,
                color: result.allPassed ? Colors.green : Colors.orange,
              ),
              const SizedBox(width: 8),
              const Text(
                'تقرير تشخيص الاتصال',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: SelectableText(
              result.toArabicReport(),
              style: const TextStyle(fontSize: 13, height: 1.5),
            ),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'إعدادات النظام وأرقام التواصل',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: kPrimaryColor,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: hbCtrl,
                    decoration: const InputDecoration(
                      labelText: 'اسم الجهاز في لوحة المراقبة (Heartbeat)',
                      prefixIcon: Icon(Icons.smartphone),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: dCtrl,
                    decoration: const InputDecoration(
                      labelText: 'اسم الموظف / الجهاز الحالي',
                      prefixIcon: Icon(Icons.badge),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nCtrl,
                    decoration: const InputDecoration(
                      labelText: 'اسم مركز الصيانة الرئيسي',
                      prefixIcon: Icon(Icons.business),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: pCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'رقم هاتف / واتساب المحل الثابت (للعملاء)',
                      prefixIcon: Icon(Icons.phone),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: extPCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'رقم مركز الصيانة الخارجي (للتحويل)',
                      prefixIcon: Icon(Icons.phone_forwarded),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () => widget.onSave(
                      pCtrl.text.trim(),
                      extPCtrl.text.trim(),
                      nCtrl.text.trim(),
                      dCtrl.text.trim(),
                      hbCtrl.text.trim().isEmpty
                          ? 'موبايل الصيانة'
                          : hbCtrl.text.trim(),
                    ),
                    icon: const Icon(Icons.save),
                    label: const Text('حفظ الإعدادات والأرقام'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kPrimaryColor,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onPressed:
                        _isTestingConnection ? null : _runConnectionDiagnostic,
                    icon: _isTestingConnection
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.network_check),
                    label: Text(
                      _isTestingConnection
                          ? 'جاري فحص الاتصال...'
                          : 'اختبار الاتصال بالسحابة',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'تحديثات التطبيق',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: kPrimaryColor,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.info_outline, color: kPrimaryColor),
                          SizedBox(width: 8),
                          Text(
                            'الإصدار الحالي للتطبيق',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: kPrimaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'v$_currentVersion',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: kPrimaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onPressed:
                        _isCheckingUpdate ? null : _checkForUpdatesManually,
                    icon: _isCheckingUpdate
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.system_update),
                    label: Text(
                      _isCheckingUpdate
                          ? 'جاري التحقق من التحديثات...'
                          : 'التحقق من التحديثات',
                    ),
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
