import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/device_item.dart';

/// خدمة التواصل (واتساب، الاتصال الهاتفي)، وتصدير CSV، وتنبيهات الصوت.
class CommunicationService {
  static Future<void> launchWhatsApp(String phone, String message) async {
    final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
    if (cleanPhone.isEmpty || cleanPhone.length < 8) return;

    final formattedPhone =
        cleanPhone.startsWith('01') ? '2$cleanPhone' : cleanPhone;
    final encodedMessage = Uri.encodeComponent(message);

    final uriWeb =
        Uri.parse('https://wa.me/$formattedPhone?text=$encodedMessage');
    final uriIntent =
        Uri.parse('whatsapp://send?phone=$formattedPhone&text=$encodedMessage');

    try {
      if (await canLaunchUrl(uriIntent)) {
        await launchUrl(uriIntent, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(uriWeb, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  static Future<void> makePhoneCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
    final url = Uri.parse('tel:$cleanPhone');
    try {
      await launchUrl(url);
    } catch (_) {}
  }

  static void sendProfessionalCustomerTicket(
    DeviceItem d, {
    required String centerName,
    required String fallbackReceiver,
  }) {
    final receiverName = d.receiver.isNotEmpty ? d.receiver : fallbackReceiver;
    final message = '''
╔═══════════════════════╗
     🌟 *$centerName* 🌟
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
• الموظف المستلم: *$receiverName*
${d.notes.isNotEmpty ? '• ملاحظات: ${d.notes}' : ''}

📌 *متابعة الصيانة والتوقيت:*
• كود الإيصال: *#${d.id}*
• وقت الإستلام: ${d.formattedDateTime}
• حالة الجهاز: *${d.status}*
• مكان التخزين: ${d.location}

💰 *الحسابات المالية:*
• إجمالي مبلغ الصيانة: *${d.cost.toStringAsFixed(0)} ج.م*

━━━━━━━━━━━━━━━━━━━━━
شكراً لثقتكم الغالية في خدماتنا! 🛠️📞
''';

    launchWhatsApp(d.phone, message);
  }

  static void sendMultipleTicketsToCenter({
    required List<DeviceItem> selectedItems,
    required String externalCenterPhone,
    required String senderDeviceName,
  }) {
    if (selectedItems.isEmpty) return;

    String message = '''
🛠️ *قائمة أجهزة صيانة محولة لمركز الصيانة الخارجي (${selectedItems.length} أجهزة)*
المحول بواسطة: *$senderDeviceName*
━━━━━━━━━━━━━━━━━\n''';

    for (int i = 0; i < selectedItems.length; i++) {
      final d = selectedItems[i];
      message += '''
*${i + 1}) إيصال #${d.id}* (${d.formattedDateTime})
👤 العميل: ${d.clientName} (${d.phone})
💻 نوع الجهاز: ${d.deviceType}
⚠️ العطل: ${d.problem}
📍 الموقع: ${d.location} | الحالة: ${d.status}
💵 الحساب: ${d.cost.toStringAsFixed(0)} ج.م
─────────────────\n''';
    }

    launchWhatsApp(externalCenterPhone, message);
  }

  static Future<String> exportDevicesToCsv(List<DeviceItem> devices) async {
    String csvData =
        'ID,Client Name,Phone,City,Device Type,Problem,Status,Cost\n';
    for (final d in devices) {
      csvData +=
          '${d.id},${d.clientName},${d.phone},${d.city},${d.deviceType},${d.problem},${d.status},${d.cost}\n';
    }

    final directory = await Directory.systemTemp.createTemp();
    final path = '${directory.path}/Aqsa_Export.csv';
    final File file = File(path);
    await file.writeAsString(csvData);
    return path;
  }

  static void triggerSystemAlertSound(BuildContext context) {
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.vibrate();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('🔔 تم تشغيل نغمة التنبيه الصوتي بنجاح!'),
        duration: Duration(milliseconds: 1200),
      ),
    );
  }
}
