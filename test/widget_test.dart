import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:el_aqsa_company_app/main.dart';

void main() {
  testWidgets('AqsaMaintenanceProApp smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const AqsaMaintenanceProApp());
    await tester.pumpAndSettle();

    expect(find.text('مركز صيانة شركة الاقصى'), findsOneWidget);
    expect(find.text('الأجهزة'), findsOneWidget);
    expect(find.text('اليومية'), findsOneWidget);
    expect(find.text('التقارير'), findsOneWidget);
    expect(find.text('الإعدادات'), findsOneWidget);
  });
}
