import 'package:flutter/material.dart';
import 'models/app_options.dart';
import 'screens/dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AqsaMaintenanceProApp());
}

/// نقطة الدخول الرئيسية لتطبيق مركز صيانة شركة الأقصى.
class AqsaMaintenanceProApp extends StatelessWidget {
  const AqsaMaintenanceProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مركز صيانة شركة الاقصى',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: kPrimaryColor,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: 'Segoe UI',
        scaffoldBackgroundColor: kScaffoldBackgroundColor,
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: DesktopProDashboard(),
      ),
    );
  }
}
