/// نموذج إعدادات المركز وأرقام الواتساب واسم الموظف/الجهاز الحالي.
class AppSettings {
  final String centerPhone;
  final String externalCenterPhone;
  final String centerName;
  final String currentEmployeeDeviceName;
  final String deviceName;

  const AppSettings({
    this.centerPhone = '01012345678',
    this.externalCenterPhone = '01111111111',
    this.centerName = 'مركز صيانة شركة الاقصى',
    this.currentEmployeeDeviceName = 'موبايل المحل',
    this.deviceName = 'موبايل الصيانة',
  });

  AppSettings copyWith({
    String? centerPhone,
    String? externalCenterPhone,
    String? centerName,
    String? currentEmployeeDeviceName,
    String? deviceName,
  }) {
    return AppSettings(
      centerPhone: centerPhone ?? this.centerPhone,
      externalCenterPhone: externalCenterPhone ?? this.externalCenterPhone,
      centerName: centerName ?? this.centerName,
      currentEmployeeDeviceName:
          currentEmployeeDeviceName ?? this.currentEmployeeDeviceName,
      deviceName: deviceName ?? this.deviceName,
    );
  }
}
