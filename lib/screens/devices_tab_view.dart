import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/app_options.dart';
import '../models/device_item.dart';
import '../widgets/device_card.dart';

/// تبويب عرض وبحث وفلترة أجهزة وتذاكر الصيانة والشراء.
class DevicesTabView extends StatelessWidget {
  final List<DeviceItem> filteredDevices;
  final String selectedFilter;
  final Set<String> selectedTicketIds;
  final bool isMultiSelecting;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onFilterChanged;
  final VoidCallback onAddDevice;
  final VoidCallback onToggleSelectAll;
  final VoidCallback onDeleteSelected;
  final VoidCallback onSendSelectedToCenter;
  final ValueChanged<DeviceItem> onOpenTicketDetails;
  final ValueChanged<String> onToggleTicketSelection;
  final ValueChanged<String> onStartMultiSelect;
  final ValueChanged<DeviceItem> onCallClient;
  final ValueChanged<DeviceItem> onSendWhatsAppTicket;

  const DevicesTabView({
    super.key,
    required this.filteredDevices,
    required this.selectedFilter,
    required this.selectedTicketIds,
    required this.isMultiSelecting,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onAddDevice,
    required this.onToggleSelectAll,
    required this.onDeleteSelected,
    required this.onSendSelectedToCenter,
    required this.onOpenTicketDetails,
    required this.onToggleTicketSelection,
    required this.onStartMultiSelect,
    required this.onCallClient,
    required this.onSendWhatsAppTicket,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasMultiSelection =
        isMultiSelecting && selectedTicketIds.isNotEmpty;
    final bool allSelected = filteredDevices.isNotEmpty &&
        selectedTicketIds.length == filteredDevices.length;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          color: Colors.white,
          child: Row(
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: onAddDevice,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('جهاز جديد'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: kPrimaryColor,
                  side: const BorderSide(color: kPrimaryColor),
                ),
                onPressed: onToggleSelectAll,
                icon: Icon(
                  allSelected ? Icons.deselect : Icons.select_all,
                  size: 18,
                ),
                label: Text(allSelected ? 'إلغاء الكل' : 'تحديد الكل'),
              ),
              if (hasMultiSelection) ...[
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: onDeleteSelected,
                  icon: const Icon(Icons.delete, size: 18),
                  label: Text('حذف (${selectedTicketIds.length})'),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: onSendSelectedToCenter,
                  icon: const Icon(Icons.send, size: 18),
                  label: Text('إرسال (${selectedTicketIds.length})'),
                ),
              ],
            ],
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
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
                onChanged: onSearchChanged,
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    'الكل',
                    ...kDeviceStatuses,
                    ...kPurchaseStatuses,
                  ].map((filter) {
                    final isSel = selectedFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                        label: Text(
                          filter,
                          style: const TextStyle(fontSize: 12),
                        ),
                        selected: isSel,
                        selectedColor: kPrimaryColor,
                        labelStyle: TextStyle(
                          color: isSel ? Colors.white : Colors.black87,
                        ),
                        onSelected: (_) => onFilterChanged(filter),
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
            itemBuilder: (ctx, idx) {
              final d = filteredDevices[idx];
              final isSelected = selectedTicketIds.contains(d.id);

              return DeviceCard(
                device: d,
                isSelected: isSelected,
                isMultiSelecting: isMultiSelecting,
                onTap: () {
                  if (isMultiSelecting) {
                    onToggleTicketSelection(d.id);
                  } else {
                    onOpenTicketDetails(d);
                  }
                },
                onLongPress: () {
                  onStartMultiSelect(d.id);
                  HapticFeedback.mediumImpact();
                },
                onSelectionChanged: (_) => onToggleTicketSelection(d.id),
                onCall: () => onCallClient(d),
                onSendWhatsApp: () => onSendWhatsAppTicket(d),
              );
            },
          ),
        ),
      ],
    );
  }
}
