import 'package:flutter/material.dart';
import '../models/app_options.dart';
import '../models/journal_item.dart';
import '../widgets/journal_details_dialog.dart';

/// شاشة دفتر اليومية لإضافة وعرض وتعديل فواتير وقيود المبيعات/الصيانة.
class JournalView extends StatefulWidget {
  final List<JournalItem> journalEntries;
  final String currentEmployeeDeviceName;
  final Function(JournalItem) onAdd;
  final Function(JournalItem) onUpdate;
  final Function(String) onDelete;

  const JournalView({
    super.key,
    required this.journalEntries,
    required this.currentEmployeeDeviceName,
    required this.onAdd,
    required this.onUpdate,
    required this.onDelete,
  });

  @override
  State<JournalView> createState() => _JournalViewState();
}

class _JournalViewState extends State<JournalView> {
  final clientCtrl = TextEditingController();
  final paidCtrl = TextEditingController(text: '0');
  final notesCtrl = TextEditingController();

  List<InvoiceProduct> currentProducts = [];
  final prodNameCtrl = TextEditingController();
  final prodPriceCtrl = TextEditingController();
  final prodQtyCtrl = TextEditingController(text: '1');

  double get calculatedTotal {
    return currentProducts.fold(0.0, (sum, p) => sum + p.total);
  }

  @override
  void dispose() {
    clientCtrl.dispose();
    paidCtrl.dispose();
    notesCtrl.dispose();
    prodNameCtrl.dispose();
    prodPriceCtrl.dispose();
    prodQtyCtrl.dispose();
    super.dispose();
  }

  void _addProduct() {
    if (prodNameCtrl.text.trim().isEmpty || prodPriceCtrl.text.trim().isEmpty) {
      return;
    }
    final double price = double.tryParse(prodPriceCtrl.text) ?? 0.0;
    final int qty = int.tryParse(prodQtyCtrl.text) ?? 1;

    setState(() {
      currentProducts.add(
        InvoiceProduct(
          productName: prodNameCtrl.text.trim(),
          price: price,
          quantity: qty,
        ),
      );
      prodNameCtrl.clear();
      prodPriceCtrl.clear();
      prodQtyCtrl.text = '1';
    });
  }

  void _openJournalDetails(JournalItem j) {
    showJournalDetailsDialog(
      context: context,
      journal: j,
      currentEmployeeDeviceName: widget.currentEmployeeDeviceName,
      onUpdate: widget.onUpdate,
      onDelete: widget.onDelete,
    );
  }

  @override
  Widget build(BuildContext context) {
    final double total = calculatedTotal;
    final double paid = double.tryParse(paidCtrl.text) ?? 0.0;
    double remaining = total - paid;
    if (remaining < 0) remaining = 0;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'إضافة فاتورة / قيد جديد لدفتر اليومية',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: kPrimaryColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: clientCtrl,
                    decoration: const InputDecoration(
                      labelText: 'اسم العميل',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'إضافة المنتجات بالفاتورة:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: prodNameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'اسم المنتج أو الخدمة',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: prodPriceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'السعر',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 1,
                        child: TextField(
                          controller: prodQtyCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'الكمية',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.add_circle,
                          color: kPrimaryColor,
                          size: 32,
                        ),
                        onPressed: _addProduct,
                      ),
                    ],
                  ),
                  if (currentProducts.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListView.builder(
                        itemCount: currentProducts.length,
                        itemBuilder: (ctx, idx) {
                          final p = currentProducts[idx];
                          return ListTile(
                            dense: true,
                            title: Text(
                              '${p.productName} (الكمية: ${p.quantity})',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${p.total.toStringAsFixed(0)} ج.م',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                    size: 18,
                                  ),
                                  onPressed: () => setState(
                                    () => currentProducts.removeAt(idx),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: paidCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'المبلغ المدفوع (ج.م)',
                            prefixIcon: Icon(Icons.payment),
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ملاحظات الفاتورة',
                      prefixIcon: Icon(Icons.note),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'الإجمالي: ${total.toStringAsFixed(0)} ج.م',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: kPrimaryColor,
                          ),
                        ),
                        Text(
                          'المدفوع: ${paid.toStringAsFixed(0)} ج.م',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        Text(
                          'المتبقي: ${remaining.toStringAsFixed(0)} ج.م',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () {
                        if (clientCtrl.text.trim().isEmpty ||
                            currentProducts.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'يرجى إدخال اسم العميل ومنتجات الفاتورة على الأقل!',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        String payStatus = 'مدفوع';
                        if (paid >= total) {
                          payStatus = 'مدفوع';
                        } else if (paid > 0) {
                          payStatus = 'جزئي';
                        } else {
                          payStatus = 'غير مدفوع';
                        }

                        final newItem = JournalItem(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          products: List.from(currentProducts),
                          totalPrice: total,
                          paidAmount: paid,
                          remainingAmount: remaining,
                          clientName: clientCtrl.text.trim(),
                          paymentStatus: payStatus,
                          notes: notesCtrl.text.trim(),
                          employeeName: widget.currentEmployeeDeviceName,
                          date: DateTime.now(),
                          isOfflinePending: true,
                        );
                        widget.onAdd(newItem);
                        clientCtrl.clear();
                        paidCtrl.text = '0';
                        notesCtrl.clear();
                        setState(() {
                          currentProducts.clear();
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('✅ تمت إضافة الفاتورة وحفظها بنجاح'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      },
                      icon: const Icon(Icons.save),
                      label: const Text('حفظ وإصدار الفاتورة'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: widget.journalEntries.isEmpty
                ? const Center(
                    child: Text(
                      'لا توجد فواتير أو قيود مسجلة',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: widget.journalEntries.length,
                    itemBuilder: (ctx, idx) {
                      final j = widget.journalEntries[idx];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        elevation: 1.5,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: InkWell(
                          onTap: () => _openJournalDetails(j),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            'عميل: ${j.clientName}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                              color: kPrimaryColor,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.blueGrey.shade50,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              '👤 ${j.employeeName.isNotEmpty ? j.employeeName : 'موبايل المحل'}',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: Colors.blueGrey,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'المنتجات: ${j.products.map((p) => '${p.productName} x${p.quantity}').join(', ')}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      if (j.notes.isNotEmpty)
                                        Text(
                                          'ملاحظات: ${j.notes}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Colors.brown,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'إجمالي: ${j.totalPrice.toStringAsFixed(0)} | مدفوع: ${j.paidAmount.toStringAsFixed(0)} | المتبقي: ${j.remainingAmount.toStringAsFixed(0)} (${j.formattedDateTime})',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.teal,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (j.isOfflinePending)
                                      Container(
                                        margin: const EdgeInsets.only(left: 6),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.amber.shade100,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: const Text(
                                          'محلي ⏳',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.brown,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: j.paymentStatus == 'مدفوع'
                                            ? Colors.green.shade100
                                            : (j.paymentStatus == 'جزئي'
                                                ? Colors.orange.shade100
                                                : Colors.red.shade100),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        j.paymentStatus,
                                        style: TextStyle(
                                          color: j.paymentStatus == 'مدفوع'
                                              ? Colors.green.shade800
                                              : (j.paymentStatus == 'جزئي'
                                                  ? Colors.orange.shade800
                                                  : Colors.red.shade800),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.red,
                                        size: 20,
                                      ),
                                      onPressed: () => widget.onDelete(j.id),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
