import 'package:flutter/material.dart';
import '../models/app_options.dart';
import '../models/chat_message.dart';
import '../models/device_item.dart';

/// شاشة الشات الداخلي بين فريق العمل والتنبيهات السريعة.
class InternalChatView extends StatefulWidget {
  final String currentSenderName;
  final List<ChatMessage> messages;
  final List<DeviceItem> devices;
  final Function(ChatMessage) onSend;

  const InternalChatView({
    super.key,
    required this.currentSenderName,
    required this.messages,
    required this.devices,
    required this.onSend,
  });

  @override
  State<InternalChatView> createState() => _InternalChatViewState();
}

class _InternalChatViewState extends State<InternalChatView> {
  final ctrl = TextEditingController();
  String? targetId;
  bool isUrgent = false;

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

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
                alignment:
                    m.isMe ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.8,
                  ),
                  decoration: BoxDecoration(
                    color: m.isUrgentAlert
                        ? (m.isMe ? Colors.red.shade900 : Colors.red.shade50)
                        : (m.isMe ? kPrimaryColor : Colors.white),
                    borderRadius: BorderRadius.circular(12),
                    border: m.isUrgentAlert
                        ? Border.all(color: Colors.red, width: 1.5)
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            m.sender,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              color: m.isMe ? Colors.white70 : Colors.blueGrey,
                            ),
                          ),
                          if (m.isUrgentAlert) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.volume_up,
                              size: 14,
                              color: Colors.amberAccent,
                            ),
                            const Text(
                              ' [تنبيه]',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.amberAccent,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (m.text.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          m.text,
                          style: TextStyle(
                            color: m.isMe ? Colors.white : Colors.black87,
                            fontSize: 13,
                          ),
                        ),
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
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: kPrimaryColor),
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
