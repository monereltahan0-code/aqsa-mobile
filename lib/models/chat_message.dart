/// نموذج رسالة الشات الداخلي والتنبيهات الفورية بين فريق العمل.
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
