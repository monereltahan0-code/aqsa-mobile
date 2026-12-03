import 'package:flutter/material.dart';

/// الثوابت والخيارات الخاصة بحالات الأجهزة وأماكن التخزين وإعدادات الألوان.
const Color kPrimaryColor = Color(0xFF1E3A8A);
const Color kScaffoldBackgroundColor = Color(0xFFF1F5F9);
const String kCloudVaultUrl = 'https://bitter-term-7238.monereltahan0.workers.dev';

const List<String> kDeviceStatuses = [
  'قيد الفحص (بالمحل)',
  'صيانة خارجية',
  'تمت الصيانة (بالمحل)',
  'تم التسليم للعميل',
  'تعذر الإصلاح',
];

const List<String> kPurchaseStatuses = [
  'تحت الاختبار',
  'تم الشراء',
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

/// يعيد قائمة الماركات / الفئات الفرعية المتاحة لكل نوع جهاز رئيسي.
List<String> getDeviceSubTypes(String mainType) {
  if (mainType == 'لاب توب') return const ['HP', 'DELL', 'ASUS', 'OTHER'];
  if (mainType == 'شاشه') return const ['HP', 'DELL', 'FUJITSU', 'أخرى'];
  if (mainType == 'كيسه') return const ['DELL', 'HP'];
  return const [];
}

/// يعيد لون الشارة المناسب لحالة الجهاز أو الشراء.
Color getDeviceStatusBgColor(String status) {
  switch (status) {
    case 'تم التسليم للعميل':
    case 'تم الشراء':
      return const Color(0xFF16A34A);
    case 'تمت الصيانة (بالمحل)':
    case 'تحت الاختبار':
      return const Color(0xFF0D9488);
    case 'صيانة خارجية':
      return const Color(0xFF9333EA);
    case 'تعذر الإصلاح':
      return const Color(0xFFDC2626);
    default:
      return const Color(0xFF1E293B);
  }
}
