import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/app_options.dart';

/// شاشة مسح كود التذكرة (QR) بالكاميرا أو البحث اليدوي السريع.
class LiveQRScannerView extends StatefulWidget {
  final Future<void> Function(String) onScan;
  final bool isActive;

  const LiveQRScannerView({
    super.key,
    required this.onScan,
    this.isActive = true,
  });

  @override
  State<LiveQRScannerView> createState() => _LiveQRScannerViewState();
}

class _LiveQRScannerViewState extends State<LiveQRScannerView>
    with WidgetsBindingObserver {
  final TextEditingController manualCtrl = TextEditingController();

  MobileScannerController? _controller;
  int _scannerInstanceKey = 0;

  PermissionStatus _cameraStatus = PermissionStatus.denied;
  bool _isCheckingPermission = true;
  bool _isProcessingScan = false;
  bool _isRestarting = false;
  String? _cameraErrorMessage;
  DateTime? _lastScanAt;
  String? _lastScannedCode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initPermissionAndMount();
  }

  @override
  void didUpdateWidget(covariant LiveQRScannerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
        _syncPermissionAndMount();
      } else {
        _unmountScannerController();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        if (widget.isActive) {
          _syncPermissionAndMount();
        }
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _unmountScannerController();
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    manualCtrl.dispose();
    final ctrl = _controller;
    _controller = null;
    super.dispose();
    if (ctrl != null) {
      Future<void>.delayed(const Duration(milliseconds: 50), () {
        ctrl.dispose();
      });
    }
  }

  MobileScannerController _createController() {
    return MobileScannerController(
      autoStart: true,
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
    );
  }

  Future<void> _initPermissionAndMount() async {
    if (!mounted) return;
    setState(() {
      _isCheckingPermission = true;
      _cameraErrorMessage = null;
    });

    PermissionStatus status = await Permission.camera.status;
    if (!status.isGranted && !status.isPermanentlyDenied) {
      status = await Permission.camera.request();
    }

    if (!mounted) return;
    setState(() {
      _cameraStatus = status;
      _isCheckingPermission = false;
    });

    if (status.isGranted && widget.isActive) {
      _mountScannerController();
    }
  }

  Future<void> _syncPermissionAndMount() async {
    final status = await Permission.camera.status;
    if (!mounted) return;
    setState(() {
      _cameraStatus = status;
      _isCheckingPermission = false;
    });
    if (status.isGranted && widget.isActive) {
      _mountScannerController();
    } else {
      _unmountScannerController();
    }
  }

  void _mountScannerController() {
    if (!mounted || !widget.isActive || !_cameraStatus.isGranted) return;
    if (_controller != null) return;
    setState(() {
      _cameraErrorMessage = null;
      _scannerInstanceKey++;
      _controller = _createController();
    });
  }

  void _unmountScannerController() {
    final old = _controller;
    if (old == null) return;
    if (mounted) {
      setState(() {
        _controller = null;
      });
    } else {
      _controller = null;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 50), () {
        old.dispose();
      });
    });
  }

  Future<void> _retryScanner() async {
    if (_isRestarting || !mounted) return;
    setState(() {
      _isRestarting = true;
      _cameraErrorMessage = null;
    });

    _unmountScannerController();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;

    setState(() {
      _isRestarting = false;
    });
    await _initPermissionAndMount();
  }

  String _arabicScannerError(MobileScannerException error) {
    switch (error.errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        return 'تم رفض إذن الكاميرا. يرجى السماح بالوصول للكاميرا من الإعدادات.';
      case MobileScannerErrorCode.unsupported:
        return 'هذا الجهاز لا يدعم تشغيل الكاميرا.';
      case MobileScannerErrorCode.controllerUninitialized:
        return 'لم يتم تهيئة وحدة الكاميرا بعد.';
      default:
        final details = error.errorDetails?.message;
        return details != null && details.isNotEmpty
            ? 'تعذر تشغيل الكاميرا: $details'
            : 'حدث خطأ أثناء تشغيل الكاميرا.';
    }
  }

  Future<void> _handleDetection(BarcodeCapture capture) async {
    if (_isProcessingScan || !widget.isActive || !mounted) return;

    String? detectedRaw;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw != null && raw.isNotEmpty) {
        detectedRaw = raw;
        break;
      }
    }
    if (detectedRaw == null) return;

    final now = DateTime.now();
    if (_lastScannedCode == detectedRaw &&
        _lastScanAt != null &&
        now.difference(_lastScanAt!) < const Duration(seconds: 2)) {
      return;
    }

    _lastScannedCode = detectedRaw;
    _lastScanAt = now;

    setState(() => _isProcessingScan = true);
    try {
      await widget.onScan(detectedRaw);
    } finally {
      if (mounted) {
        setState(() => _isProcessingScan = false);
      } else {
        _isProcessingScan = false;
      }
    }
  }

  Future<void> _handleManualSubmit() async {
    final text = manualCtrl.text.trim();
    if (text.isEmpty || _isProcessingScan) return;
    setState(() => _isProcessingScan = true);
    try {
      await widget.onScan(text);
    } finally {
      if (mounted) {
        setState(() => _isProcessingScan = false);
      } else {
        _isProcessingScan = false;
      }
    }
  }

  Widget _buildPermissionOrErrorOverlay({
    required IconData icon,
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onAction,
    String? secondaryLabel,
    VoidCallback? onSecondary,
  }) {
    return Container(
      color: const Color(0xFF0F172A),
      padding: const EdgeInsets.all(20),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 46, color: Colors.amberAccent),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: onAction,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(actionLabel),
              ),
              if (secondaryLabel != null && onSecondary != null)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                  ),
                  onPressed: onSecondary,
                  icon: const Icon(Icons.settings, size: 18),
                  label: Text(secondaryLabel),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCameraSurface() {
    if (_isCheckingPermission || _isRestarting) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: Colors.white),
            const SizedBox(height: 12),
            Text(
              _isRestarting
                  ? 'جاري إعادة تشغيل الكاميرا...'
                  : 'جاري التحقق من صلاحية الكاميرا...',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      );
    }

    if (!_cameraStatus.isGranted) {
      final isPermDenied = _cameraStatus.isPermanentlyDenied;
      return _buildPermissionOrErrorOverlay(
        icon: Icons.no_photography_outlined,
        title: 'صلاحية الكاميرا مطلوبة',
        subtitle: isPermDenied
            ? 'تم رفض إذن الكاميرا بشكل دائم. افتح إعدادات التطبيق لتفعيل الكاميرا.'
            : 'اسمح للتطبيق باستخدام الكاميرا لمسح أكواد QR الخاصة بالتذاكر.',
        actionLabel: isPermDenied ? 'إعادة التحقق' : 'السماح بالكاميرا',
        onAction: _initPermissionAndMount,
        secondaryLabel: isPermDenied ? 'فتح الإعدادات' : null,
        onSecondary: isPermDenied ? () => openAppSettings() : null,
      );
    }

    final controller = _controller;
    if (!widget.isActive || controller == null) {
      return const Center(
        child: Text(
          'الكاميرا متوقفة مؤقتاً',
          style: TextStyle(color: Colors.white70, fontSize: 13),
        ),
      );
    }

    if (_cameraErrorMessage != null) {
      return _buildPermissionOrErrorOverlay(
        icon: Icons.videocam_off_outlined,
        title: 'تعذر فتح الكاميرا',
        subtitle: _cameraErrorMessage!,
        actionLabel: 'إعادة المحاولة',
        onAction: _retryScanner,
      );
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        MobileScanner(
          key: ValueKey<int>(_scannerInstanceKey),
          controller: controller,
          onDetect: _handleDetection,
          placeholderBuilder: (context) => const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: Colors.white),
                SizedBox(height: 12),
                Text(
                  'جاري تشغيل الكاميرا...',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          errorBuilder: (context, error) {
            return _buildPermissionOrErrorOverlay(
              icon: Icons.error_outline,
              title: 'مشكلة في الكاميرا',
              subtitle: _arabicScannerError(error),
              actionLabel: 'إعادة المحاولة',
              onAction: _retryScanner,
            );
          },
        ),
        IgnorePointer(
          child: Container(
            width: 190,
            height: 190,
            decoration: BoxDecoration(
              border: Border.all(
                color: Colors.tealAccent.withValues(alpha: 0.85),
                width: 2.5,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        if (_isProcessingScan)
          Container(
            color: Colors.black54,
            alignment: Alignment.center,
            child: const Text(
              'تمت قراءة الكود...',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ),
        Positioned(
          bottom: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(24),
            ),
            child: ValueListenableBuilder<MobileScannerState>(
              valueListenable: controller,
              builder: (context, state, _) {
                final torchOn = state.torchState == TorchState.on;
                final torchUnavailable =
                    state.torchState == TorchState.unavailable ||
                        !state.isRunning;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'تشغيل / إطفاء الفلاش',
                      icon: Icon(
                        torchOn ? Icons.flash_on : Icons.flash_off,
                        color: torchUnavailable
                            ? Colors.white38
                            : (torchOn ? Colors.amberAccent : Colors.white),
                      ),
                      onPressed: torchUnavailable
                          ? null
                          : () => controller.toggleTorch(),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'تبديل الكاميرا',
                      icon: const Icon(
                        Icons.cameraswitch,
                        color: Colors.white,
                      ),
                      onPressed: state.isRunning
                          ? () => controller.switchCamera()
                          : null,
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'إعادة تشغيل الكاميرا',
                      icon: const Icon(
                        Icons.refresh,
                        color: Colors.white,
                      ),
                      onPressed: _retryScanner,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            height: 300,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(16),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _buildCameraSurface(),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'وجّه الكاميرا نحو رمز QR المطبوع على ملصق الجهاز',
            style: TextStyle(color: Colors.blueGrey, fontSize: 12),
          ),
          const SizedBox(height: 18),
          const Text(
            'أو اكتب كود التذكرة يدوياً للبحث الفوري:',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: manualCtrl,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _handleManualSubmit(),
                  decoration: const InputDecoration(
                    hintText: 'مثال: 1001',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 14),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                onPressed: _handleManualSubmit,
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
